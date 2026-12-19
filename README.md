# Starlark

A high-performance [Starlark](https://github.com/bazelbuild/starlark/blob/master/spec.md) implementation in C++, built with Bazel. Starlark is a small, deterministic Python-like language used by Bazel and other build systems.

**[Try the web playground →](https://lgalfaso.github.io/starlark-cpp/)** — edit multi-module Starlark in the browser and run it with the bytecode interpreter compiled to WebAssembly (no install required).

This project provides two execution backends that share the same frontend (parser, compiler, and runtime object model):

- **Interpreter** — a bytecode virtual machine for correctness, fast iteration, and reference behavior.
- **Native engine** — compiles bytecode to LLVM IR, JITs it with LLVM ORC, and executes native code with an on-disk dylib cache.

## Architecture

```mermaid
flowchart LR
  Source[".star source"] --> Parser["grammar/"]
  Parser --> Compiler["compiler/"]
  Compiler --> Bytecode["bytecode (protobuf)"]
  Bytecode --> Interpreter["interpreter/"]
  Bytecode --> IRGen["native/ir/"]
  IRGen --> JIT["native/engine/ (LLVM ORC)"]
  JIT --> NativeExec["native/exec/"]
  Interpreter --> Runtime["runtime/ + vm/"]
  NativeExec --> Runtime
```

Both backends use the same `runtime/` object model and `vm/` module-loading infrastructure. The native path adds LLVM IR generation, JIT compilation, and a runtime shim for operations that cannot be inlined.

## Requirements

- [Bazel](https://bazel.build/) (it is recommended that people use [Bazelisk](https://github.com/bazelbuild/bazelisk))
- Substantial time, disk, and RAM. Builds use the hermetic [LLVM toolchain](https://github.com/hermeticbuild/hermetic-llvm) from Bzlmod. The first build downloads the macOS SDK and compiles LLVM
- Application code is built with `-std=c++2b`, no exceptions, and no RTTI (LLVM JIT dependencies are compiled separately with exceptions and RTTI)
- Bazel selects the host automatically on macOS and Linux (hermetic LLVM toolchains; CPU matches the host Bazel runs on). Plain `bazel build` / `bazel test` need no `--platforms`. Use `//platforms:*` for cross-compiles; `//web:dist` uses Emscripten separately. Shared flags live in `.bazelrc` (and `rules_fuzzer.bazelrc` for fuzz configs)

## Building

```bash
# Build the command-line runners
bazel build //interpreter:interpreter_main //native/runner:native_main
```

## Web playground (interpreter / WASM)

The hosted playground lives at **[lgalfaso.github.io/starlark-cpp](https://lgalfaso.github.io/starlark-cpp/)** (GitHub Pages, built from `//web:dist` on `main`).

To build and serve locally, compile the same static site with Emscripten ([emsdk](https://github.com/emscripten-core/emsdk) 7.0.0 in `MODULE.bazel`). The native LLVM JIT backend is not included in the WASM build.

```bash
bazel build //web:dist
```

Artifacts land under `bazel-bin/web/dist/`. Serve that directory over HTTP (WASM does not work from `file://`):

```bash
cd bazel-bin/web/dist && python3 -m http.server 8765
```

Then open `http://127.0.0.1:8765/` in a browser. The playground uses Monaco (Python syntax highlighting) with a flat module list on the left; pick an **entry** module and use `load("other_module", …)` with matching module names. Use **Run** to see `print` output or diagnostics in the errors pane.

## Running programs

The CLI runners accept a single Starlark source file. Pass an absolute path (or a path relative to your current working directory):

```bash
# Bytecode interpreter
bazel run //interpreter:interpreter_main -- $(pwd)/bench/fibonacci.star

# LLVM JIT native engine
bazel run //native/runner:native_main -- $(pwd)/bench/fibonacci.star
```

The native runner supports optional environment variables:

| Variable | Effect |
|----------|--------|
| `STARLARK_NATIVE_CACHE` | Directory for on-disk JIT dylib cache |
| `STARLARK_NATIVE_WARM_CACHE` | Populate the cache on JIT misses (implies writing dylibs) |

## Testing

The test suite is organized around Bazel targets. Spec and error tests use dedicated test runners that inject assertion helpers (`assert_eq`, `assert_true`, etc.); use `bazel test`, not the bare CLIs, for those files.

```bash
# Run a single spec test (interpreter and native)
bazel test //spec/tests:spec_interpreter_test_function.star
bazel test //spec/tests:spec_native_test_function.star

# Run all native spec tests (excludes a few very large files)
bazel test //spec:native_spec_tests

# Run all error-message tests (interpreter + native)
bazel test //errors/test:all

# Or only the native error suite
bazel test //errors/test:all_native_errors_tests

# Run unit tests for a package
bazel test //runtime:all
bazel test //grammar:all
```

Fuzz tests are available for the lexer, parser, interpreter, native runner, and interpreter-vs-native differential checking. They use the hermetic toolchain and the `asan-libfuzzer` config (see `rules_fuzzer.bazelrc`, which enables hermetic compiler-rt and a macOS `run_under` helper binary):

```bash
bazel test --config=asan-libfuzzer //grammar:lexer_fuzz_test
bazel test --config=asan-libfuzzer //interpreter:interpreter_fuzz_test
bazel test --config=asan-libfuzzer //native/runner:native_fuzz_test
bazel test --config=asan-libfuzzer //differential:fuzz_test
bazel run --config=asan-libfuzzer -c opt //native/runner:native_fuzz_test_run
```

See `differential/README.md` for long-running differential fuzz (`fuzz_test_run`) and `differential_check`.

Address-sanitizer builds use `--config=asan` (enables hermetic compiler-rt via `@llvm//config:asan`, LeakSanitizer via `detect_leaks=1`, and on macOS a `run_under` helper for the ASan dylib). Example: `bazel test --config=asan //...`.

## Benchmarks

Compare interpreter vs native (cold and steady-state) execution:

```bash
bazel run //bench:benchmark -- --benchmark_min_time=1s
```

For optimized builds, add `-c opt`. See `native/runner/PERF_REGRESSIONS.md` for performance experiment notes.

## Project layout

| Directory | Purpose |
|-----------|---------|
| `grammar/` | Lexer, parser, and AST construction |
| `compiler/` | Bytecode generation and static analysis |
| `differential/` | Interpreter vs native comparison and differential fuzzing |
| `interpreter/` | Bytecode virtual machine |
| `native/` | LLVM IR generation, JIT engine, and native execution runtime |
| `runtime/` | Starlark types, builtins, and object model |
| `vm/` | Frames, module loading, and program limits |
| `proto/` | Protobuf schemas for AST and bytecode |
| `spec/` | Language conformance tests |
| `errors/` | Error message and diagnostic tests |
| `unicode/` | Unicode data tables and UTF-8 handling |
| `bigint/` | Arbitrary-precision integer arithmetic |
| `bench/` | Google Benchmark harness |
| `web/` | WASM interpreter playground (static HTML + Emscripten build) |
| `bzl/` | Bazel macros (`program_test`, etc.) |

## Language options

Grammar and runtime behavior can be tuned via `grammar_options` and `runtime_options` (see `grammar/options.hpp` and `runtime/options.hpp`). These control dialect features such as load-statement ordering, top-level control flow, recursion limits, and maximum collection sizes.

## License

BSD 2-Clause License. See [LICENSE](LICENSE) for the full text.

Copyright 2024–2026 Lucas Mirelmann
