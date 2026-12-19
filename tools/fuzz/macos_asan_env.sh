# Copyright 2026 Lucas Mirelmann
# shellcheck shell=bash
# Shared macOS setup for hermetic Clang ASan (dynamic compiler-rt).

setup_asan_test_runtime() {
  # Deep AST teardown and Asan instrumentation can overflow the default stack.
  ulimit -s unlimited 2>/dev/null || ulimit -s 1048576 2>/dev/null || true
  setup_macos_asan_dyld
}

setup_macos_asan_dyld() {
  if [[ "$(uname -s)" != Darwin ]]; then
    return 0
  fi

  local runfiles="${RUNFILES_DIR:-${TEST_SRCDIR:-}}"
  local dylib=""
  local bazel_out=""
  local candidate=""
  local dir=""

  if [[ -n "${runfiles}" ]]; then
    dylib="$(find "${runfiles}" -name libclang_rt.asan_osx_dynamic.dylib 2>/dev/null | head -1)"
  fi

  if [[ -z "${dylib}" ]]; then
    for dir in "${BUILD_WORKSPACE_DIRECTORY:+${BUILD_WORKSPACE_DIRECTORY}/bazel-out}" \
               "${TEST_SRCDIR:-}" \
               "${RUNFILES_DIR:-}" \
               "$(pwd)"; do
      [[ -z "${dir}" || ! -d "${dir}" ]] && continue
      candidate="${dir}"
      while [[ "${candidate}" != "/" ]]; do
        if [[ "$(basename "${candidate}")" == "bazel-out" && -d "${candidate}" ]]; then
          bazel_out="${candidate}"
          break 2
        fi
        candidate="$(dirname "${candidate}")"
      done
    done

    if [[ -n "${bazel_out}" ]]; then
      if [[ ! -e "./bazel-out" ]]; then
        ln -s "${bazel_out}" "./bazel-out"
      fi
      dylib="$(find "${bazel_out}" -name libclang_rt.asan_osx_dynamic.dylib \
        -path '*/toolchain/*_cc_toolchain_resource_directory/*' 2>/dev/null | head -1)"
    fi
  fi

  if [[ -n "${dylib}" ]]; then
    export DYLD_LIBRARY_PATH="${dylib%/*}${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"
  fi
}