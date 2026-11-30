---
description: Simplify code without changing behavior
---
Refactor $ARGUMENTS for readability. Behavior must stay identical: no changes to UI, API, or data.

First read every file there and everything that imports them. Then remove dead and duplicated code, simplify anything more complex than it needs to be, and merge components that do the same job. Run the tests and typecheck after each file, and commit when the pass is done.

At the end, list what you merged, and anything you considered but left alone, with the reason.
