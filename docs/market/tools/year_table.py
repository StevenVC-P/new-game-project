"""Year-by-year table of the market's matched runs, one row per town, arm and year (C1b smoke).

    python docs/market/tools/year_table.py test-logs/c1b_smoke2 [--arms BASE,M2W,M2C] > table.md

Reads each run's [GROW] YEAR lines (tests/sim/growth_pressure_check.gd --yearly), files named
<ARM>_<town>_s<k>.log as docs/market/tools/batch.ps1 writes them, and prints a markdown table: people,
tools held (the community's), and in the year tools made, used by workshops and spent on upkeep;
toolmakers, the last tools price, what workshops bought of the community (C1b's community_inputs_paid),
and carvers and sculptors at work.
"""
import json
import re
import sys
from pathlib import Path

LINE = re.compile(r"^\[GROW\] YEAR (\{.*\})\s*$")


def years_of(path):
    rows = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        for raw in handle:
            match = LINE.match(raw.strip())
            if match:
                rows.append(json.loads(match.group(1)))
    return rows


def main():
    folder = Path(sys.argv[1])
    arms = ["BASE", "M2W", "M2C"]
    if "--arms" in sys.argv:
        arms = sys.argv[sys.argv.index("--arms") + 1].split(",")
    towns = []
    for log in sorted(folder.glob("*.log")):
        arm, _, town = log.stem.partition("_")
        if arm in arms and town not in towns:
            towns.append(town)
    print("| Town | Arm | Year | People | Tools (community) | Tools made | Toolmakers | Tools price | Tools used / upkeep (year) | Bought from community (tools, wood) | Carvers+sculptors |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for town in towns:
        for arm in arms:
            path = folder / f"{arm}_{town}.log"
            if not path.exists():
                continue
            before = {}
            for year in years_of(path):
                trace = year.get("market_trace") or {}
                totals = trace.get("tools_flows") or {}
                # The flows are the town's totals to date: the year's are the difference.
                flows = {cause: int(totals.get(cause, 0)) - int(before.get(cause, 0)) for cause in ("made", "used", "upkeep")}
                before = totals
                made = flows["made"]
                tools = year.get("tools") or {}
                occupations = trace.get("occupations") or {}
                bought = trace.get("bought_inputs") or {}
                price = (year.get("market_prices") or {}).get("tools", "-")
                print("| %s | %s | %d | %d | %d (%d) | %d | %d | %s | %d / %d | %d, %d | %d |" % (
                    town, arm, int(year.get("day", 0)) // 360 + 1, int(year.get("people", 0)),
                    int(tools.get("stock", 0)), int(tools.get("community", 0)), made, int(year.get("toolmakers", 0)), price,
                    -int(flows.get("used", 0)), -int(flows.get("upkeep", 0)),
                    int(bought.get("tools", 0)), int(bought.get("wood", 0)),
                    int(occupations.get("carver", 0)) + int(occupations.get("sculptor", 0))))


if __name__ == "__main__":
    main()
