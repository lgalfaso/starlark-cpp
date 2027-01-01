# Copyright 2026 Lucas Mirelmann

"""Assemble the static web playground under dist/."""

def _copy(ctx, src, out):
    ctx.actions.run_shell(
        mnemonic = "WebDistCopy",
        outputs = [out],
        inputs = [src],
        command = "cp \"$1\" \"$2\"",
        arguments = [src.path, out.path],
    )

def _pick_basename(files, basename):
    matches = [f for f in files if f.basename == basename]
    if len(matches) != 1:
        fail(
            "expected exactly one {!r} in wasm_pkg, got: {}".format(
                basename,
                [f.basename for f in files],
            ),
        )
    return matches[0]

def _web_playground_dist_impl(ctx):
    outs = []
    static = [
        (ctx.file.index_html, "dist/index.html"),
        (ctx.file.playground_js, "dist/playground.js"),
        (ctx.file.playground_css, "dist/playground.css"),
    ]
    for src, path in static:
        out = ctx.actions.declare_file(path)
        _copy(ctx, src, out)
        outs.append(out)

    wasm_files = ctx.attr.wasm_pkg[DefaultInfo].files.to_list()
    wasm_js = _pick_basename(wasm_files, "starlark_wasm.js")
    wasm_bin = _pick_basename(wasm_files, "starlark_wasm.wasm")
    for src, path in [
        (wasm_js, "dist/starlark_wasm.js"),
        (wasm_bin, "dist/starlark_wasm.wasm"),
    ]:
        out = ctx.actions.declare_file(path)
        _copy(ctx, src, out)
        outs.append(out)

    return [DefaultInfo(files = depset(outs))]

web_playground_dist = rule(
    implementation = _web_playground_dist_impl,
    attrs = {
        "index_html": attr.label(
            allow_single_file = True,
            mandatory = True,
        ),
        "playground_js": attr.label(
            allow_single_file = True,
            mandatory = True,
        ),
        "playground_css": attr.label(
            allow_single_file = True,
            mandatory = True,
        ),
        "wasm_pkg": attr.label(
            mandatory = True,
        ),
    },
)