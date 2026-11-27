"""Compact indexes of the project, so agents look things up instead of opening many files.

  python scripts/dev/project_index.py docs [filter]   one line per design doc: size, title, first line of its status
  python scripts/dev/project_index.py code [filter]   one line per GDScript file: lines, class_name, extends, first comment
  python scripts/dev/project_index.py loops [--by-file]  direct household loops (master roadmap: each sprint review counts them)
  add --json for machine-readable output; the filter is a case-insensitive substring of the path or title.

Household loops are counted as `for <name> in <...>households` lines in scripts/. The roadmap's
baseline of 117 was counted by a method nobody recorded; this method gives 123 at develop on
2026-11-07 (f7bc549), so compare this script's numbers with each other, not with 117.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOOP = re.compile(r"^\s*for [a-z_]+(?:\s*:\s*[A-Za-z_]+)? in [^:]*households\b")


def docs_index(needle):
    rows = []
    for path in sorted(ROOT.glob("docs/**/*.md")):
        rel = path.relative_to(ROOT).as_posix()
        if rel.startswith("docs/archive/") or rel.startswith("docs/agent-runs/"):
            continue
        lines = path.read_text(encoding="utf-8-sig", errors="replace").splitlines()
        title = next((l.lstrip("# ").strip() for l in lines if l.startswith("# ")), path.stem)
        first = ""
        seen_title = False
        for line in lines:
            if line.startswith("# "):
                seen_title = True
                continue
            if seen_title and line.strip() and not line.startswith("#"):
                first = re.sub(r"[*`]", "", line.strip())
                break
        if needle and needle not in rel.lower() and needle not in title.lower():
            continue
        rows.append({"path": rel, "kb": round(path.stat().st_size / 1024, 1), "title": title, "status": first[:150]})
    return rows


def code_index(needle):
    rows = []
    for path in sorted(ROOT.glob("scripts/**/*.gd")) + sorted(ROOT.glob("tests/**/*.gd")):
        rel = path.relative_to(ROOT).as_posix()
        if needle and needle not in rel.lower():
            continue
        lines = path.read_text(encoding="utf-8-sig", errors="replace").splitlines()
        cls = next((l.split()[1] for l in lines if l.startswith("class_name ") and len(l.split()) > 1), "")
        ext = next((l.split()[1] for l in lines if l.startswith("extends ") and len(l.split()) > 1), "")
        comment = next((l.lstrip("#").strip() for l in lines[:25] if l.startswith("#") and len(l.lstrip("#").strip()) > 3), "")
        rows.append({"path": rel, "lines": len(lines), "class_name": cls, "extends": ext, "about": comment[:110]})
    return rows


def loop_index():
    per_file = {}
    for path in sorted(ROOT.glob("scripts/**/*.gd")):
        count = sum(1 for line in path.read_text(encoding="utf-8-sig", errors="replace").splitlines() if LOOP.match(line))
        if count:
            per_file[path.relative_to(ROOT).as_posix()] = count
    return {"total": sum(per_file.values()), "files": per_file}


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    flags = [a for a in sys.argv[1:] if a.startswith("--")]
    if not args or args[0] not in ("docs", "code", "loops"):
        print(__doc__)
        return 1
    mode, needle = args[0], (args[1].lower() if len(args) > 1 else "")
    if mode == "loops":
        result = loop_index()
        if "--json" in flags:
            print(json.dumps(result, indent=1))
        else:
            print(f"direct household loops in scripts/: {result['total']} in {len(result['files'])} files")
            if "--by-file" in flags:
                for path, count in sorted(result["files"].items(), key=lambda kv: -kv[1]):
                    print(f"  {count:3d}  {path}")
        return 0
    rows = docs_index(needle) if mode == "docs" else code_index(needle)
    if "--json" in flags:
        print(json.dumps(rows, indent=1))
        return 0
    for r in rows:
        if mode == "docs":
            print(f"{r['kb']:5.1f}k {r['path']} | {r['title']} | {r['status']}")
        else:
            name = r["class_name"] or "-"
            print(f"{r['lines']:5d} {r['path']} | {name} < {r['extends'] or '-'} | {r['about']}")
    print(f"({len(rows)} {mode} entries)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
