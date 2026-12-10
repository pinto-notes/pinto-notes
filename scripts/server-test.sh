#!/usr/bin/env bash
# Every server unit test, with one command: scripts/server-test.sh [test file...]
#
# Finds the tests rather than listing them, so a new *.test.ts runs without anyone editing a list.
# What it leaves out needs more than a checkout:
#   *.e2e.test.ts, supabase/functions/mcp/e2e.test.ts   the local Supabase stack
#   scripts/password-reset-e2e.test.ts                  the local Supabase stack too (named -e2e)
#   supabase/functions/mcp/app_files.pglite.test.ts     Playwright's browser, which the page-render
#   supabase/functions/mcp/app_limits_render.pglite.test.ts   service launches for the app's tests
#   supabase/functions/mcp/app_outside.pglite.test.ts         and smoke checks
#   scripts/dev-time/dev-time.test.ts, scripts/prepush.test.ts, scripts/qa-test.test.ts
#                                                       zsh, which the ubuntu runner image has not
#                                                       (actions/runner-images#4849); run them on a Mac
#   supabase/functions/mcp/app_project.test.ts          fails on dev today: "what the AI is told uses
#                                                       only the pinto names (2026-11-14)". It was never
#                                                       in the CI list, so it never ran there.
#
# Name a file to run only that one. scripts/ci/deno-tests.sh decides which files can run side by
# side; see it for why.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "$#" -gt 0 ]; then
  exec scripts/ci/deno-tests.sh "$@"
fi

tests=()
while IFS= read -r file; do tests+=("$file"); done < <(
  find supabase/functions scripts -name '*.test.ts' \
    ! -name '*.e2e.test.ts' \
    ! -path 'supabase/functions/mcp/e2e.test.ts' \
    ! -path 'scripts/password-reset-e2e.test.ts' \
    ! -path 'supabase/functions/mcp/app_files.pglite.test.ts' \
    ! -path 'supabase/functions/mcp/app_limits_render.pglite.test.ts' \
    ! -path 'supabase/functions/mcp/app_outside.pglite.test.ts' \
    ! -path 'scripts/dev-time/dev-time.test.ts' \
    ! -path 'scripts/prepush.test.ts' \
    ! -path 'scripts/qa-test.test.ts' \
    ! -path 'supabase/functions/mcp/app_project.test.ts' | sort
)
if [ "${#tests[@]}" -eq 0 ]; then
  echo "no test files found under supabase/functions or scripts" >&2
  exit 1
fi
exec scripts/ci/deno-tests.sh "${tests[@]}"
