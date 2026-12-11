#!/usr/bin/env python3
"""Beast Mastery rotation check from combat logs (HekiliTauri 0.3.5).

Usage: python3 bmcheck.py <fight files from split.py ...>   (or a whole WoWCombatLog.txt with PLAYER=Name-realm)
Needs advanced combat logging (focus after every cast). Per fight it reports:
  - active time and idle gaps (time without a GCD beyond the GCD itself), classified by focus and Kill Command
  - Kill Command delays (KC ready, focus >= 30, something else cast)
  - focus cap (casts at >= max-5 focus)
"""
import csv, datetime, os, statistics, sys
from collections import Counter

GCD_SPELLS = {34026: "KC", 193455: "Cobra", 217200: "DireFrenzy", 120679: "DireBeast", 2643: "Multi", 131894: "AMoC",
              207068: "Titans", 53209: "Chimaera", 120360: "Barrage", 201430: "Stampede", 147362: None}
KC, COBRA = 34026, 193455
AOTW, BW = 193530, 19574


def parse(path, player=None):
    rows, header = [], ""
    for i, raw in enumerate(open(path, encoding="utf-8", errors="replace")):
        if raw.startswith("#"):
            header = raw.strip()
            continue
        if "  " not in raw:
            continue
        stamp, rest = raw.rstrip("\n").split("  ", 1)
        if not rest.startswith(("SPELL_CAST_SUCCESS", "SPELL_AURA_APPLIED", "SPELL_AURA_REMOVED", "UNIT_DIED")):
            continue
        f = next(csv.reader([rest]))
        t = datetime.datetime.strptime("2026/" + stamp, "%Y/%m/%d %H:%M:%S.%f").timestamp()
        rows.append((t, f))
    return header, rows


def analyse(path):
    header, rows = parse(path)
    who = os.environ.get("PLAYER")
    if not who and "char=" in header:
        who = header.split("char=")[1].split(",")[0]
    casts, buffs = [], {AOTW: [], BW: []}
    for t, f in rows:
        if len(f) < 11 or not f[2].startswith('"') and not f[2]:
            pass
        name = f[2].split("-")[0].strip('"') if len(f) > 2 else ""
        if name != who:
            continue
        try:
            sid = int(f[9])
        except (ValueError, IndexError):
            continue
        if f[0] == "SPELL_CAST_SUCCESS":
            focus = maxf = None
            if len(f) >= 23 and f[18] == "2":
                focus, maxf = int(f[19]), int(f[20])
            casts.append((t, sid, focus, maxf))
        elif f[0] in ("SPELL_AURA_APPLIED", "SPELL_AURA_REMOVED") and sid in buffs and f[5] == f[1]:
            buffs[sid].append((t, f[0].endswith("APPLIED")))
    g = [c for c in casts if c[1] in GCD_SPELLS]
    if len(g) < 10:
        return None
    sp = [b[0] - a[0] for a, b in zip(g, g[1:])]
    gcd = max(0.75, min(1.5, sorted(sp)[max(0, len(sp) // 20)]))
    kcs = [c[0] for c in g if c[1] == KC]
    kcsp = [b - a for a, b in zip(kcs, kcs[1:])]
    # KC cooldown 7.5 s scaled by haste; haste from the GCD (1.5 s / haste), unless the log shows faster KCs
    kccd = 7.5 * gcd / 1.5  # Killer Cobra resets are handled below

    def active(buff, t):
        on = False
        for bt, ap in buffs[buff]:
            if bt > t:
                break
            on = ap
        return on

    dur = g[-1][0] - g[0][0]
    # Killer Cobra talented? (header talents, 7th digit = 2) or KC faster than its cooldown right after a Cobra Shot
    killer_cobra = "talents=" in header and header.split("talents=")[1][6:7] == "2"
    idle = Counter()
    idle_t = Counter()
    examples = []
    lastkc = None
    kc_delay = 0
    cap = 0
    for i, (t, sid, focus, maxf) in enumerate(g):
        if sid == KC:
            lastkc = t
        elif sid == COBRA and active(BW, t) and killer_cobra:
            lastkc = t - kccd  # Killer Cobra: Cobra Shot during Bestial Wrath resets Kill Command
        if focus is not None and maxf and focus >= maxf - 5:
            cap += 1
        if i + 1 < len(g):
            nt, nsid = g[i + 1][0], g[i + 1][1]
            gap = nt - t - gcd
            kc_ready_at = (lastkc + kccd) if lastkc else t
            # Kill Command delay: KC ready during the next GCD, focus >= 30, but something else came next
            if nsid != KC and focus is not None and focus >= 30 and kc_ready_at <= t + gcd and nsid in (COBRA, 2643):
                kc_delay += 1
            if 0.5 < gap < 6:
                aw = active(AOTW, t)
                if focus is None:
                    cls = "unknown"
                elif kc_ready_at <= t + gcd + 0.3 and focus >= 30:
                    cls = "KC ready, not used"
                elif focus >= 70 or (aw and focus >= 40):
                    cls = "focus for Cobra, waited"
                else:
                    cls = "pooling for KC (low focus)"
                idle[cls] += 1
                idle_t[cls] += gap
                if cls == "focus for Cobra, waited" and len(examples) < 3:
                    examples.append(f"{datetime.datetime.fromtimestamp(t).strftime('%H:%M:%S')} focus {focus}"
                                    f"{' AotW' if aw else ''}, KC in {max(0, kc_ready_at - t):.1f}s, idle {gap:.1f}s")
    tot_idle = sum(idle_t.values())
    return dict(file=os.path.basename(path), who=who, dur=dur, gcd=gcd, kccd=kccd, casts=len(g),
                active=100 * (1 - tot_idle / dur) if dur else 0, idle=idle, idle_t=idle_t, kc_delay=kc_delay,
                cap=cap, examples=examples, n=Counter(GCD_SPELLS.get(c[1]) for c in g))


def main():
    res = [r for r in (analyse(p) for p in sys.argv[1:]) if r]
    tot = Counter(); tott = Counter(); D = 0; KD = 0; CAP = 0; N = 0
    for r in res:
        D += r["dur"]; KD += r["kc_delay"]; CAP += r["cap"]; N += r["casts"]
        tot.update(r["idle"]); tott.update(r["idle_t"])
    print(f"{len(res)} fights, {D/60:.1f} min, {N} GCD casts, GCD ~{statistics.median(r['gcd'] for r in res):.2f}s, "
          f"KC cd ~{statistics.median(r['kccd'] for r in res):.1f}s")
    print(f"idle total {sum(tott.values()):.0f}s ({100*sum(tott.values())/D:.1f}% of fight time):")
    for k, v in tott.most_common():
        print(f"  {k:30s} {tot[k]:4d}x  {v:6.1f}s")
    print(f"KC delayed by Cobra/Multi-Shot: {KD}x   casts at focus cap: {CAP}x")
    print("\nworst fights (active %):")
    for r in sorted(res, key=lambda r: r["active"])[:8]:
        print(f"  {r['file'][:70]:70s} {r['dur']:5.0f}s active {r['active']:5.1f}%  cobra-wait {r['idle_t']['focus for Cobra, waited']:4.1f}s  KC-delay {r['kc_delay']}")
        for e in r["examples"]:
            print("     ", e)


if __name__ == "__main__":
    main()
