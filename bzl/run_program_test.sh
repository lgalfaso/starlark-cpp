#!/usr/bin/env bash
# Copyright 2026 Lucas Mirelmann

set -euo pipefail

if [[ -n "${TEST_SRCDIR:-}" ]]; then
  cd "${TEST_SRCDIR}/${TEST_WORKSPACE}"
fi

_runfiles_dir="${RUNFILES_DIR:-${TEST_SRCDIR:-}}"
_env_script=""
if [[ -n "${_runfiles_dir}" ]]; then
  _env_script="$(find "${_runfiles_dir}" -path '*/tools/fuzz/macos_asan_env.sh' 2>/dev/null | head -1)"
fi
if [[ -n "${_env_script}" ]]; then
  # shellcheck source=/dev/null
  source "${_env_script}"
  setup_asan_test_runtime
fi

program="$1"
shift
exec "./${program}" "$@"