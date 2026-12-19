#!/usr/bin/env bash
# rules_fuzzing builds fuzz binaries with --dynamic_mode=off. On macOS, ASan is a
# dylib resolved via an rpath relative to the workspace bazel-out tree. Fuzz
# launchers often run with cwd under *.runfiles/_main, so link bazel-out there.
set -euo pipefail

_runfiles_dir="${RUNFILES_DIR:-${TEST_SRCDIR:-}}"
_env_script=""
if [[ -n "${_runfiles_dir}" ]]; then
  _env_script="$(find "${_runfiles_dir}" -path '*/tools/fuzz/macos_asan_env.sh' 2>/dev/null | head -1)"
fi
if [[ -z "${_env_script}" ]]; then
  _env_script="$(cd "$(dirname "$0")" && pwd)/macos_asan_env.sh"
fi
# shellcheck source=/dev/null
source "${_env_script}"
setup_asan_test_runtime

exec "$@"