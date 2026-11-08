# Pooled tables for the community-asks comparison (docs/PLAYER_AUTHORITY_INVESTIGATION.md): reads the
# divergence check's TOWN lines from run_divergence.ps1 batch folders and prints, per label and
# player, at the last year: towns ok (success), median and total people, households, food made,
# hunger deaths, wealth Gini, and the paired change in people against the same label's no-player
# towns (towns better / worse by more than 5 people).
#   python tests/sim/summarize_authority.py <div folder> G1-direct G1-gathering [--year=6]
import json
import statistics
import sys
from pathlib import Path

def load(folder: Path, year: int) -> dict:
    towns = {}
    for log in folder.glob("*.log"):
        for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
            if "[DIV] TOWN" not in line:
                continue
            head, _, body = line.partition("| {")
            parts = [p.strip() for p in head.split("|")]
            if f"year {year}" not in parts:
                continue
            environment = parts[0].split()[-1]
            policy = parts[2]
            start = parts[3]
            towns[(policy, environment, start)] = json.loads("{" + body)
    return towns

def made_food(town: dict) -> float:
    return float(town.get("flows", {}).get("food", {}).get("made", 0))

def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    year = 6
    for a in sys.argv[1:]:
        if a.startswith("--year="):
            year = int(a.split("=")[1])
    root = Path(args[0])
    for label in args[1:]:
        towns = load(root / label, year)
        policies = sorted({k[0] for k in towns}, key=lambda p: (p != "none", p))
        print(f"\n### {label}, year {year}\n")
        print("| Player | Towns ok | Median people | Total people | Households | Food made | Hunger deaths | Wealth Gini | Paired vs none (better/worse) | Asks raised / answered | Relief days |")
        print("|---|---|---|---|---|---|---|---|---|---|---|")
        for policy in policies:
            rows = {k[1:]: v for k, v in towns.items() if k[0] == policy}
            if not rows:
                continue
            people = [r["people"] for r in rows.values()]
            ok = sum(1 for r in rows.values() if r.get("success"))
            ginis = [r.get("agency", {}).get("wealth_gini", 0.0) for r in rows.values()]
            better = worse = 0
            change = []
            for key, r in rows.items():
                base = towns.get(("none",) + key)
                if base is None:
                    continue
                d = r["people"] - base["people"]
                change.append(d)
                better += d > 5
                worse += d < -5
            asks = sum(r.get("agency", {}).get("asks_raised", 0) for r in rows.values())
            answered = sum(r.get("agency", {}).get("asks_answered", 0) for r in rows.values())
            relief = sum(r.get("agency", {}).get("relief_days", 0) for r in rows.values())
            paired = f"{statistics.mean(change):+.1f} ({better}/{worse})" if change and policy != "none" else "—"
            print(f"| {policy} | {ok} of {len(rows)} | {statistics.median(people):.0f} | {sum(people)} | {sum(r['households'] for r in rows.values())} | {sum(made_food(r) for r in rows.values()):,.0f} | {sum(r.get('deaths_hunger', 0) for r in rows.values())} | {statistics.mean(ginis):.2f} | {paired} | {asks} / {answered} | {relief} |")

if __name__ == "__main__":
    main()
