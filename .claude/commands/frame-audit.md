---
description: Audit and tighten a goal you wrote for a new project
---
I wrote docs/01-goal.md for a new project. There's no code yet. Audit it before we research or plan.

Compare it against docs/templates/goal-template.md and judge each section by one test: could you write an implementation plan from it without guessing? Flag:
- core sections that are missing or thin
- success checks that aren't observable ("works well", "feels fast")
- flows that don't end in a concrete change to data or UI
- roles, rules, or constraints that contradict each other
- writes a flow implies that Key Mutations doesn't list
- scope that Non-Goals doesn't fence

Then edit 01-goal.md: tighten the wording, fill a gap only where the answer follows from what I wrote, and mark each addition (added). Put every decision you need from me under Open Questions, each with what it blocks. Don't add features I didn't describe, and don't start research or planning.

End with a short summary: the three gaps that would hurt the plan most.

$ARGUMENTS
