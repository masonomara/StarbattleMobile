---
description: Audit the codebase for security issues
---
Audit this codebase for security issues: missing auth checks on writes, data visible across roles, secrets in code or logs, unvalidated input at system boundaries, and unsafe dependencies. $ARGUMENTS

Write each finding as a numbered item with file:line, severity (high, medium, low), and a proposed fix, in a new review doc in docs/ with topic "security". Don't fix anything.
