---
description: Hunt the causes of a bug from its symptom
---
Symptom: $ARGUMENTS

Find out why. Trace the flow responsible end to end, including every code path that can produce this behavior, retries, and concurrent paths. Look for every cause, not just the first.

You're done when every path that can produce the symptom has been traced. Write a new research doc in docs/ with a short name for the bug as its topic. List each confirmed bug as a numbered item with file:line, the sequence of events that triggers it, and a proposed fix. Then list suspected issues you couldn't confirm, marked unconfirmed. Don't change code.
