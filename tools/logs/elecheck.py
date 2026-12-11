#!/usr/bin/env python3
"""Elemental Shaman check from a combat log (HekiliTauri).

Usage: PLAYER=Name-realm python3 elecheck.py <log or fight file> [HH:MM-HH:MM ...]
Reports per time window: idle time, Stormkeeper charges and Icefury stacks that expired unused, Lava Surge procs
that expired, Flame Shock uptime on the main target, Maelstrom cap, Earth Shock Maelstrom.
"""
import csv, datetime, os, sys
from collections import Counter, defaultdict

LB, CL, LVB, FS_, ES, EB, IF_, SK, FLS = 188196, 188443, 51505, 196840, 8042, 117014, 210714, 205495, 188389
SURGE = 77762
CASTS_GCD = {LB, CL, LVB, FS_, ES, EB, IF_, SK, FLS, 61882, 114074, 210643, 192222, 198067, 192249}


def ts(stamp):
    return datetime.datetime.strptime("2026/" + stamp, "%Y/%m/%d %H:%M:%S.%f").timestamp()


def main():
    log = sys.argv[1]
    who = os.environ["PLAYER"]
    windows = []
    for w in sys.argv[2:]:
        a, b = w.split("-")
        windows.append((a, b))
    ev = []
    for raw in open(log, encoding="utf-8", errors="replace"):
        if who not in raw or "  " not in raw:
            continue
        stamp, rest = raw.rstrip("\n").split("  ", 1)
        hm = stamp.split(" ")[1][:5]
        if windows and not any(a <= hm <= b for a, b in windows):
            continue
        f = next(csv.reader([rest]))
        ev.append((ts(stamp), stamp, f))
    if not ev:
        sys.exit("no events")

    def is_src(f): return len(f) > 2 and f[2].strip('"') == who
    def is_dst(f): return len(f) > 6 and f[6].strip('"') == who

    starts, succ = {}, []
    buffs = {SK: {"stack": 0, "wasted": 0, "applied": 0, "used": 0}, IF_: {"stack": 0, "wasted": 0, "applied": 0, "used": 0}}
    surge = {"up": False, "procs": 0, "wasted": 0}
    ms_cap = 0; es_ms = []
    lastcast = defaultdict(float)
    fs_on = {}; fs_time = 0.0
    tgt_cnt = Counter()
    for t, stamp, f in ev:
        e = f[0]
        try:
            sid = int(f[9])
        except (ValueError, IndexError):
            continue
        if e == "SPELL_CAST_START" and is_src(f):
            starts[sid] = t
        elif e == "SPELL_CAST_SUCCESS" and is_src(f):
            st = starts.pop(sid, None)
            ms = int(f[19]) if len(f) > 22 and f[18] == "11" else None
            mx = int(f[20]) if ms is not None else None
            succ.append((t, sid, st, ms))
            lastcast[sid] = t
            if f[5] != "nil" and sid in (LB, LVB, FS_, ES, EB):
                tgt_cnt[f[5]] += 1
            if ms is not None and ms >= mx - 5:
                ms_cap += 1
            if sid == ES and ms is not None:
                es_ms.append(ms + int(f[21]))
            if sid == LVB and surge["up"] and st is None:
                surge["up"] = False
            # consume Stormkeeper (instant LB/CL) and Icefury (Frost Shock); Tauri logs no REMOVED_DOSE
            if sid in (LB, CL) and buffs[SK]["stack"] > 0 and st is None:
                buffs[SK]["stack"] -= 1
            if sid == FS_ and buffs[IF_]["stack"] > 0:
                buffs[IF_]["stack"] -= 1
        elif e in ("SPELL_AURA_APPLIED", "SPELL_AURA_REFRESH") and is_dst(f) and is_src(f):
            if sid in buffs:
                b = buffs[sid]
                if b["stack"] > 0 and e == "SPELL_AURA_REFRESH":
                    b["wasted"] += 0  # refresh keeps stacks
                b["stack"] = 3 if sid == SK else 4
                b["applied"] += 1
                b["t"] = t
            if sid == SURGE:
                if surge["up"]:
                    surge["wasted"] += 1
                surge["up"] = True; surge["procs"] += 1
        elif e == "SPELL_AURA_REMOVED" and is_dst(f):
            if sid in buffs:
                b = buffs[sid]
                b["wasted"] += max(0, b["stack"])
                b.setdefault("events", []).append((b["t"], t, b["stack"]))
                b["stack"] = 0
            if sid == SURGE:
                if surge["up"] and abs(lastcast[LVB] - t) > 0.3:
                    surge["wasted"] += 1
                surge["up"] = False
        # Flame Shock uptime on targets
        if sid == FLS and is_src(f) and e in ("SPELL_AURA_APPLIED", "SPELL_AURA_REFRESH", "SPELL_AURA_REMOVED"):
            d = f[5]
            if e == "SPELL_AURA_REMOVED":
                if d in fs_on:
                    fs_time_d = t - fs_on.pop(d)
                    fs_on.setdefault("_sum_" + d, 0)
                    fs_on["_sum_" + d] += fs_time_d
            elif d not in fs_on:
                fs_on[d] = t
    for (t, sid, st, ms) in succ:
        if sid in buffs:
            pass
    for sid, b in buffs.items():
        b["used"] = sum(1 for (t, s, st, ms) in succ if (s in (LB, CL) and sid == SK) or (s == FS_ and sid == IF_))

    gs = [s for s in succ if s[1] in CASTS_GCD]
    t0, t1 = gs[0][0] - (2 if gs[0][2] is None else gs[0][0] - gs[0][2]), gs[-1][0]
    inst = sorted(b[0] - a[0] for a, b in zip(gs, gs[1:]) if a[2] is None and b[2] is None and b[0] - a[0] > 0.7)
    gcd = max(0.75, min(1.5, inst[len(inst) // 10])) if inst else 1.5
    busy = []
    for t, sid, st, ms in gs:
        busy.append((st if st else t, max(t, (st if st else t) + gcd)))
    busy.sort()
    idle = 0; gaps = []
    end = busy[0][1]
    for a, b in busy[1:]:
        if a > end:
            g = a - end
            if 0.3 < g < 6:
                idle += g; gaps.append(g)
        end = max(end, b)
    dur = t1 - busy[0][0]
    main_tgt = tgt_cnt.most_common(1)[0][0] if tgt_cnt else None
    up = fs_on.get("_sum_" + str(main_tgt), 0) + (t1 - fs_on[main_tgt] if main_tgt in fs_on else 0)
    print(f"{who}: {dur:.0f}s, {len(gs)} casts, GCD ~{gcd:.2f}s, idle {idle:.1f}s ({100*idle/dur:.1f}%), gaps >0.3s: {len(gaps)}")
    print("casts:", dict(Counter({LB:'LB',CL:'CL',LVB:'LvB',FS_:'FrostShock',ES:'EarthShock',EB:'EB',IF_:'Icefury',SK:'Stormkeeper',FLS:'FlameShock'}.get(s[1], str(s[1])) for s in gs).most_common()))
    for sid, name in ((SK, "Stormkeeper"), (IF_, "Icefury")):
        b = buffs[sid]
        print(f"{name}: applied {b['applied']}x, charges expired unused: {b['wasted']}"
              + "".join(f"  [{datetime.datetime.fromtimestamp(a).strftime('%H:%M:%S')} {left} left]" for a, r, left in b.get("events", []) if left))
    print(f"Lava Surge: {surge['procs']} procs, expired/overwritten: {surge['wasted']}")
    print(f"Flame Shock uptime on main target: {100*up/dur:.0f}%")
    print(f"casts at Maelstrom cap: {ms_cap}; Earth Shock at Maelstrom (before cost): {sorted(es_ms)}")


if __name__ == "__main__":
    main()
