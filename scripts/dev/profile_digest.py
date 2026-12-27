"""Digest of Godot's own script profiler: which functions a run spent its time in.

Make the output with scripts/dev/profile.ps1, or by hand (a script that ends by itself):
    godot --headless -d --profiling --path . -s <script> -- <args>  > out.txt 2>&1

    python scripts/dev/profile_digest.py out.txt [--by=self|total] [--top=30] [--match=text]
"""
import re
import sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
opts = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
by = opts.get("by", "self")
top = int(opts.get("top", "30"))
match = opts.get("match", "")
seen = {}
name = None
for line in open(args[0], encoding="utf-8-sig", errors="replace"):
    head = re.match(r"\d+:res://(.*?)::(\d+)::(.*)$", line.rstrip())
    if head:
        name = (head.group(3), head.group(1).split("/")[-1], head.group(2))
        continue
    cost = re.match(r"\s+total: ([\d.e-]+)/.*self: ([\d.e-]+)/.*tcalls: (\d+)", line)
    if cost and name:
        was = seen.get(name, (0.0, 0.0, 0))
        now = (float(cost.group(1)), float(cost.group(2)), int(cost.group(3)))
        # A frame is one row a function; more than one frame adds up.
        seen[name] = tuple(a + b for a, b in zip(was, now))
        name = None
rows = [(v, k) for k, v in seen.items() if match in k[0] or match in k[1]]
rows.sort(key=lambda r: -r[0][1 if by == "self" else 0])
print("%8s %8s %9s  %s" % ("total s", "self s", "calls", "function"))
for (total, own, calls), (func, file, at) in rows[:top]:
    print("%8.2f %8.2f %9d  %s (%s:%s)" % (total, own, calls, func, file, at))
