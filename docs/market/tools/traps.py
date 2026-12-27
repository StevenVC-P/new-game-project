"""Prices the market held with no trade: a good whose year-end price stayed the same for `--years` or
more years in a row while none of it traded (C1c and C1d's traps, docs/market/MARKET_MEASURE.md).

    python docs/market/tools/traps.py test-logs/c1b_smoke4 [--years 2] [--arms M2W,M2C]

Reads each run's [GROW] YEAR lines (tests/sim/growth_pressure_check.gd --yearly). market_prices is the
last price at each year's end; market_traded is the town's units traded to date, so a year's trade is
the difference. Prints one line per run and good: the price, how many years it stood with no trade,
and the year it reached. A capped market's untouched worth (BASE) shows as well; --arms leaves it out.
"""
import json
import re
import sys
from pathlib import Path

LINE = re.compile(r"^\[GROW\] YEAR (\{.*\})\s*$")


def years_of(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        return [json.loads(m.group(1)) for m in (LINE.match(raw.strip()) for raw in handle) if m]


def traps(years, least):
    goods = set()
    for year in years:
        goods |= set((year.get("market_prices") or {}).keys())
    found = []
    for good in sorted(goods):
        run, last, before, longest = 0, None, 0, (0, None, None)
        for year in years:
            price = (year.get("market_prices") or {}).get(good)
            total = int((year.get("market_traded") or {}).get(good, 0))
            traded, before = total - before, total
            run = run + 1 if price is not None and price == last and traded == 0 else 0
            last = price
            if run > 0 and run >= longest[0]:
                longest = (run, price, int(year.get("day", 0)) // 360 + 1)
        if longest[0] >= least:
            found.append((good, longest[1], longest[0], longest[2]))
    return found


def main():
    folder = Path(sys.argv[1])
    least = int(sys.argv[sys.argv.index("--years") + 1]) if "--years" in sys.argv else 2
    arms = sys.argv[sys.argv.index("--arms") + 1].split(",") if "--arms" in sys.argv else None
    for log in sorted(folder.glob("*.log")):
        if arms is not None and log.stem.partition("_")[0] not in arms:
            continue
        for good, price, run, year in traps(years_of(log), least):
            print("%s %s: %s stood with no trade for %d years, to year %d" % (log.stem, good, price, run, year))


if __name__ == "__main__":
    main()
