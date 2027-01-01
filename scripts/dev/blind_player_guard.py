"""PreToolUse hook of the blind-player agent (.claude/agents/blind-player.md): it may send commands to the game with
play.py and read the pictures that come back, and nothing else. What it answers must come off the screen, so the code, the
docs, the saves and the judge's folder are all out of reach.

    python scripts/dev/blind_player_guard.py --test
"""
import json
import re
import sys

# One command for play.py, with nothing joined to it.
PLAY = re.compile(r"""^\s*(python|python3|py)\s+["']?([^\s"']*[\\/])?scripts[\\/]dev[\\/]play\.py["']?(\s[^;|&<>`$\r\n]*)?$""")
PICTURE = re.compile(r"(^|[\\/])\d{4}\.png$")
# How an agent hands its report to whoever sent it. Refused at first, which lost the first report (2027-01-01).
REPORTS = "SubagentHandback"
JUDGE = re.compile(r"-judge\b", re.IGNORECASE)


def why_not(tool: str, given: dict) -> str:
    """ "" when it may."""
    if tool == "Bash":
        command = str(given.get("command", ""))
        if PLAY.match(command) and not JUDGE.search(command):
            return ""
        return "You have only the screen: run one play.py command at a time, with nothing joined to it."
    if tool == "Read":
        path = str(given.get("file_path", ""))
        if PICTURE.search(path) and not JUDGE.search(path):
            return ""
        return "You have only the screen: read the numbered pictures play.py gives you, and no other file."
    if tool == REPORTS:
        return ""
    return "You have only the screen: play.py and its pictures."


def test() -> int:
    play = "python scripts/dev/play.py C:/s/one "
    cases = [
        ("Bash", {"command": play + "click 800 450"}, True),
        ("Bash", {"command": play.strip()}, True),
        ("Bash", {"command": play + "answer 12 @ the top bar"}, True),
        ("Bash", {"command": "python D:/games/ngg/scripts/dev/play.py C:/s/one wait 5"}, True),
        ("Bash", {"command": play + "wait 5; ls"}, False),
        ("Bash", {"command": play + "wait 5 && ls"}, False),
        ("Bash", {"command": play + "wait 5\nls"}, False),
        ("Bash", {"command": play + "type $(ls)"}, False),
        ("Bash", {"command": "python scripts/dev/play.py C:/s/one-judge"}, False),
        ("Bash", {"command": "python scripts/dev/screen_report.py C:/s/one"}, False),
        ("Bash", {"command": "ls docs"}, False),
        ("Read", {"file_path": "C:\\s\\one\\0012.png"}, True),
        ("Read", {"file_path": "C:/s/one-judge/0012.png"}, False),
        ("Read", {"file_path": "C:/s/one-judge/questions.jsonl"}, False),
        ("Read", {"file_path": "D:/games/ngg/docs/HANDOFF.md"}, False),
        ("Grep", {"pattern": "people"}, False),
        ("SubagentHandback", {"message": "I led a town"}, True),
    ]
    failed = [(tool, given) for tool, given, may in cases if (why_not(tool, given) == "") != may]
    for case in failed:
        print("FAILED", case)
    print(f"blind player guard: {len(cases) - len(failed)} of {len(cases)} cases pass")
    return 1 if failed else 0


def main() -> int:
    if "--test" in sys.argv:
        return test()
    try:
        call = json.load(sys.stdin)
        reason = why_not(str(call.get("tool_name", "")), call.get("tool_input") or {})
    except Exception as error:  # A guard that breaks must refuse, and only exit code 2 does.
        reason = f"the blind player's guard failed: {error}"
    if reason:
        print(reason, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
