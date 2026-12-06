---
description: Start coordinated multi-agent work for the current objective
agent: coordinator
subtask: false
---

Objective:

$ARGUMENTS

If the objective above is empty, ask one precise question that identifies the required outcome and scope, then stop.

Otherwise, execute the coordinator startup protocol now:

1. Read `AGENTS.md` in full, plus any nested `AGENTS.md` that governs the paths in scope.
2. Read `.agents/ownership.yaml`, `.agents/ledger.yaml`, and `.agents/README.md`. Create the `.agents/` scaffolds if they are missing.
3. Record the current branch and working-tree state.
4. Restate the objective, constraints, explicit out-of-scope items, acceptance criteria, and definition of done.
5. Create or update ledger tasks with one owner each, dependencies, acceptance criteria, and verification methods.
6. Dispatch bounded tasks to the appropriate specialists with explicit leases. Parallelize only independent read-only work or mutating work with disjoint leases.
7. Integrate, review, and validate before marking any task done.
8. Report the ledger state, verified evidence, open risks, and the next safe action.
