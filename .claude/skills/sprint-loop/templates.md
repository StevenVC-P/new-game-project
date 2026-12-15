# Sprint templates

## Assignment (the prompt to an agent)

Give links, not pasted docs. Agents read the files themselves, and reading only what they need is cheaper than everything pasted in.

```
ASSIGNMENT <id> - <title>
Role: <agent>
Goal: <one sentence: what is true when this is done>
Why: <the opportunity and its value, one or two lines>
Context: <brief path; doc sections; code entry points as file:line>
Scope: in - <...>; out - <...>
Owns (may edit): <paths or globs>. Everything else: ask the director, or record it under "Outside my claim".
Branch / worktree: <sprint/<name>/<task> at <path>> | isolated worktree from HEAD | read-only
Acceptance: <tests to add or pass; gate; measures; switch and its default>
Constraints: <settled decisions to respect; high-risk notes; "default behaviour unchanged">
Budget: <e.g. two gate runs; stop and report if blocked>
Return: the RESULT format in your agent file
```

## Board entries

Backlog row (BOARD → Backlog):
`| <id> | <title> | <value: H/M/L - why> | <cost: S/M/L> | <risk> | <depends on> | <status: idea/next/active/done/parked/rejected> |`

Active work row (BOARD → Active work), one per running assignment:
`| <id> | <agent> | <branch> | <worktree> | <owned paths> | <started> |`

Decision (BOARD → Decisions):
`- <date> <id>: <what was decided> - <why>; reversible by <switch or commit>`

Finding (BOARD → Findings), with evidence:
`- <id>: <finding>, (<numbers>; <results doc or log path>)`

Waiting on the owner:
`- <id>: <question>. Options: (a) ... (b) .... Recommended: <x>, because <...>. Evidence: <path>. Meanwhile: <what the sprint does instead>`

## Commit message

```
<area>: <what changed, in a few words>

<why: the opportunity or finding it answers, and the evidence (gate N of M; run labels)>
<switch: how to turn it off; what the default is>

Co-Authored-By: <as the session's attribution reminder says>
```

## Sprint report (BOARD → Sprint report, at close)

For the owner, who reads reports and doesn't read code:
1. **What changed in the game**, in player terms, one line each, with the branch and commit.
2. **Evidence:** tests, matched runs (towns ok, people, costs), the decision rhythm.
3. **Costs and risks**, stated plainly.
4. **Decisions I made**, and how to reverse each.
5. **Waiting on you**, numbered, each with a recommendation.
6. **To try:** what to playtest, and how (the branch, a save, the command line).
