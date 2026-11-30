#!/bin/sh
# Stop hook: run typecheck + lint once when Claude finishes; on failure, block the stop and send errors back.
cd "$CLAUDE_PROJECT_DIR" || exit 0

# Already continuing because of this hook: let Claude stop, so it can't loop forever.
[ "$(jq -r '.stop_hook_active')" = "true" ] && exit 0

tc=$(npm run -s typecheck 2>&1); tc_rc=$?
lint=$(npm run -s lint 2>&1); lint_rc=$?

[ $tc_rc -eq 0 ] && [ $lint_rc -eq 0 ] && exit 0

{
  echo "Typecheck/lint failed. Fix these errors before handing back."
  [ $tc_rc -ne 0 ] && printf '\n## npm run typecheck\n%s\n' "$(echo "$tc" | tail -60)"
  [ $lint_rc -ne 0 ] && printf '\n## npm run lint\n%s\n' "$(echo "$lint" | tail -60)"
} | jq -Rs '{decision: "block", reason: .}'
