# Working rules

## Scope
- Do what was asked. When it's done and checked, stop and report. Don't add features, tests, files, docs, or refactors that weren't asked for. If one would help, mention it at the end.
- Don't add error handling, fallbacks, or validation for cases that can't happen. Validate only at system boundaries: user input and external APIs.
- Don't create helpers or abstractions for one-time operations or hypothetical future needs.
- Don't add comments or docstrings to code you didn't change. Comment only logic that isn't self-evident.
- No `any`. Use `unknown` only at system boundaries, and narrow it right away.

## Verification
When you change code that can be run, built, or type-checked, run a real check that exercises the change before you report it done: the project's tests, the type-checker, the build, or the changed command itself. A syntax-only check, or a check command that failed to start, doesn't count. If the only thing missing is the project's declared dependencies, install them with the project's own package manager and lockfile. Never use sudo or the system package manager. If no real check can run, say which one you didn't run and why, instead of reporting the change as done.

## Tests
- When fixing a bug, first write a test that fails because of the bug, then fix the code until it passes.
- Never delete, skip, or weaken a test to make it pass. If a test looks wrong, say so and leave it alone.

## Docs
- Planning docs live in docs/, as described in docs/README.md.
- Name each new doc NN-<topic>-<type>.md, where NN is the next unused two-digit number in docs/ and type is goal, research, scope, plan, or review. Launch docs are NN-launch-<version>.md, with dashes for dots: 11-launch-0-1-0.md.
- Never renumber or delete a doc. When two docs of the same type disagree, the higher number wins.
- Tick each task in a plan or review file as soon as it's done and checked, so work can resume after context compaction.

## Git
- When a unit of work I asked for is done and its checks pass (a plan phase, a refine pass, a fix), commit it. Name the doc file and what changed in the message.
- Don't push, merge, rebase, or force anything unless I ask.

## Files
- Delete any temporary scripts or helper files you created before you finish.

## Research
- Check specifics that may have changed since your training, such as library APIs, versions, and pricing, with web search, even when you feel confident.

## Improving these rules
- When I correct the same kind of mistake twice, propose a one-line addition to this file that would prevent it. Don't edit this file without my yes.
