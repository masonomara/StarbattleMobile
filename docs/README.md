# docs

Planning docs for this project, numbered in the order they were written. Read them in order to see how the project got here.

## Naming

- Every doc is `NN-<topic>-<type>.md`. NN is the next unused two-digit number in this folder.
- Types: `goal`, `research`, `scope`, `plan`, `review`. Launch docs are `NN-launch-<version>.md`, with dashes for dots.
- The goal and a merged research file have no topic: `01-goal.md`, `04-research.md`.
- Numbers only go up. Never renumber or delete a doc.
- When two docs of the same type disagree, the higher number wins.
- `templates/` holds templates. `screenshots/<feature>/` holds screenshots for review files.

## Workflow

1. Frame: write the goal.
2. Research: one or more research files, merged if there are several.
3. Scope: phases, features, and the release line.
4. Plan: one plan per feature, annotated with NOTE: until clean.
5. Build: implement the plan, then review the diff.
6. Refine: simplify without changing behavior.
7. Review: add your own fixes to the review file, then fix them.
8. Launch: security review, fixes, then the launch checklist.

## Commands

| Command | What it does | Writes |
| --- | --- | --- |
| `/frame-code` | Drafts the goal from an existing codebase | `01-goal.md` |
| `/frame-audit` | Audits and tightens a goal you wrote | edits `01-goal.md` |
| `/research-goal` | Researches what it takes to build the goal | `NN-research.md` or `NN-<topic>-research.md` |
| `/research-code <repo, branches>` | Studies a prior codebase | `NN-codebase-research.md` |
| `/research-market` | Researches competitors and alternatives, with sources | `NN-competitors-research.md` |
| `/research-system <subsystem>` | Studies one part of this codebase | `NN-<subsystem>-research.md` |
| `/research-bug <symptom>` | Hunts the causes of a bug | `NN-<bug>-research.md` |
| `/research-merge [files]` | Merges several research files into one | `NN-research.md` |
| `/scope` | Proposes phases, features, and the release line | `NN-scope.md` |
| `/plan <feature>` | Writes an implementation plan with a checklist | `NN-<feature>-plan.md` |
| `/notes <file>` | Addresses every NOTE: in a doc | edits that file |
| `/build <plan file> [phase]` | Implements a plan, ticking and committing as it goes | code, ticks the plan |
| `/diff-review <feature>` | Reviews the branch diff against the plan | `NN-<feature>-review.md` |
| `/refine <folder>` | Simplifies code without changing behavior | code |
| `/fix <file>` | Fixes every item listed in a review or research file | code, ticks the file |
| `/security` | Audits the codebase for security issues | `NN-security-review.md` |
| `/launch <version>` | Lists every step to launch, and does Claude's share | `NN-launch-<version>.md` |
| `/concise <file>` | Cuts needless words from a doc | edits that file |
