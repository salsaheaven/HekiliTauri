#!/usr/bin/env python3
"""Cut a WoWCombatLog.txt into one file per fight (HekiliTauri 0.3.4).

WoW writes every fight of every character into the same WoWCombatLog.txt. HekiliTauri keeps a fight journal in its
SavedVariables (time, character, spec, talents, item level, zone, target of every logged fight). With it, this script
writes one file per fight, named after date, character, spec and target, plus an index.csv.

Usage:
  python3 split.py WoWCombatLog.txt [WTF/Account/<ACCOUNT>/SavedVariables/HekiliTauri.lua] [output folder]

Without the SavedVariables file, fights are cut at ENCOUNTER_START/ENCOUNTER_END and at pauses of more than
20 seconds without damage; the file names then list the players involved.
Every output file starts with one '# HekiliTauri ...' header line (parse.py/timeline.py skip the first line).
"""
import csv, datetime, os, re, sys

GAP = 20.0      # seconds without damage that end a fight (without journal)
PAD = 3.0       # seconds added before/after a journal entry
DMG = ("SPELL_DAMAGE", "SPELL_PERIODIC_DAMAGE", "RANGE_DAMAGE", "SWING_DAMAGE", "SPELL_CAST_SUCCESS")


def ts_of(line, year):
    stamp = line.split("  ", 1)[0]
    return datetime.datetime.strptime(f"{year}/{stamp}", "%Y/%m/%d %H:%M:%S.%f").timestamp()


def safe(s):
    return re.sub(r"[^A-Za-z0-9äöüÄÖÜß_-]+", "-", str(s or "unknown")).strip("-")[:40] or "unknown"


def load_journal(path):
    """Read HekiliTauriDB.global.fightJournal from the SavedVariables file (needs lupa, like the other tools)."""
    import lupa.lua51 as L
    lua = L.LuaRuntime(unpack_returned_tuples=True)
    lua.execute(open(path, encoding="utf-8", errors="replace").read())
    db = lua.globals().HekiliTauriDB
    j = db and db["global"] and db["global"]["fightJournal"]
    out = []
    if j:
        for i in range(1, len(j) + 1):
            e = j[i]
            out.append({k: e[k] for k in ("start", "stop", "logTime", "logTimeEnd", "char", "realm", "class", "spec",
                                           "specID", "talents", "ilvl", "zone", "difficulty", "target", "dummy")})
    return out


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    log = sys.argv[1]
    sv = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2].endswith(".lua") else None
    outdir = sys.argv[3] if sv and len(sys.argv) > 3 else (sys.argv[2] if not sv and len(sys.argv) > 2 else "fights")
    os.makedirs(outdir, exist_ok=True)

    journal = load_journal(sv) if sv else []
    year = int(journal[-1]["start"][:4]) if journal and journal[-1].get("start") else datetime.date.today().year

    lines = []
    for raw in open(log, encoding="utf-8", errors="replace"):
        raw = raw.rstrip("\n")
        if "  " not in raw:
            continue
        try:
            lines.append((ts_of(raw, year), raw))
        except ValueError:
            continue
    if not lines:
        sys.exit("No combat log lines found.")

    fights = []  # (start, end, name, header)
    if journal:
        for e in journal:
            if not e.get("logTime"):
                continue
            y = int((e.get("start") or str(year))[:4])
            t0 = datetime.datetime.strptime(f"{y}/{e['logTime']}", "%Y/%m/%d %H:%M:%S").timestamp() - PAD
            end = e.get("logTimeEnd") or e["logTime"]
            t1 = datetime.datetime.strptime(f"{y}/{end}", "%Y/%m/%d %H:%M:%S").timestamp() + PAD + (1 if e.get("logTimeEnd") else 600)
            date = (e.get("start") or "").replace(":", "").replace(" ", "_")
            name = f"{date}_{safe(e.get('char'))}_{safe(e.get('spec'))}_{safe(e.get('target'))}"
            header = ("# HekiliTauri fight: " + ", ".join(f"{k}={e.get(k)}" for k in
                      ("start", "stop", "char", "realm", "class", "spec", "specID", "talents", "ilvl", "zone",
                       "difficulty", "target", "dummy") if e.get(k) is not None))
            fights.append((t0, t1, name, header, e))
    else:
        start = last = None
        players, boss = set(), False
        for t, raw in lines:
            ev = raw.split("  ", 1)[1].split(",", 1)[0]
            if ev == "ENCOUNTER_END" and start is not None:
                fights.append((start, t, None, players, None))
                start, players, boss = None, set(), False
                continue
            if ev == "ENCOUNTER_START" or (start is not None and not boss and t - last > GAP):
                if start is not None:
                    fights.append((start, last, None, players, None))
                start, players, boss = None, set(), False
                if ev == "ENCOUNTER_START":
                    start = last = t
                    boss = True
            if ev in DMG:
                f = next(csv.reader([raw.split("  ", 1)[1]]))
                if f[1].startswith("Player-"):
                    players.add(f[2].split("-")[0])
                if start is None:
                    start = t
                last = t
        if start is not None:
            fights.append((start, last, None, players, None))
        named = []
        for i, (t0, t1, _, players, _) in enumerate(fights, 1):
            d = datetime.datetime.fromtimestamp(t0).strftime("%Y-%m-%d_%H%M%S")
            named.append((t0 - 1, t1 + 1, f"{d}_fight{i:03d}_{safe('+'.join(sorted(players))[:40])}",
                          f"# HekiliTauri fight {i} (no journal): players={','.join(sorted(players))}", None))
        fights = named

    rows = []
    for t0, t1, name, header, e in fights:
        part = [raw for t, raw in lines if t0 <= t <= t1]
        if not part:
            continue
        path = os.path.join(outdir, name + ".txt")
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(header + "\n" + "\n".join(part) + "\n")
        rows.append((os.path.basename(path), len(part), round(t1 - t0), header))
        print(f"{os.path.basename(path)}: {len(part)} lines")

    with open(os.path.join(outdir, "index.csv"), "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow(["file", "lines", "seconds", "info"])
        w.writerows(rows)
    print(f"{len(rows)} fights -> {outdir}/ (index.csv)")


if __name__ == "__main__":
    main()
