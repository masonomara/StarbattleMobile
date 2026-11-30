---
description: Fix every item listed in a review or research doc
---
Fix the items listed in $ARGUMENTS. Screenshots for visual items are in docs/screenshots/.

First turn the list into a checklist: under each item, add the files it touches and the check that proves it (a test, the typecheck, or the affected screen). Then fix them in order. For each bug, write a failing test first. After each item, run its check, tick it, and commit. If an item conflicts with 01-goal.md or with another item, add a question under it and carry on with the rest.
