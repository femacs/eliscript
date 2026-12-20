# Eliscript Native VM Backend

Eliscript can target the unified Rust polyglot VM directly using pure `.el` / `.eli` sources (no generated `.mjs` or committed `.elc` artifacts).

## Components

- `compiler/eliscript-native-runtime.el`: Runtime bridge detecting `poly-*` VM primitives (`poly-eval-eli-ir`, `poly-pvec-*`, `poly-phamt-*`, `poly-engine-mode`, `poly-stats`) with pure-Elisp fallbacks for portable test hosts.
- `compiler/eliscript-native-emitter.el`: Exhaustive emitter converting `eliscript-ir-node-kinds` into canonical S-expression bundles consumed by `crates/lisp-vm/src/poly/eli_compile.rs`.
- `bootstrap/compiler/native-emitter.eli`: Self-hosted Eliscript native emitter covering all 59 IR node kinds for Stage 0 through Stage 3 SHA-256 fixed-point bootstrap verification (zero Node/Bun or `.mjs`).
- `tools/native-vm-bootstrap.el`: Four-stage deterministic bootstrap driver comparing Stage 2 and Stage 3 SHA-256 digests in an external output directory.

## CLI Usage

```sh
elisp --batch -Q -L compiler --script compiler/eliscript-cli.el -- --target native input.eli
```

The default JavaScript/ESM output path remains unchanged when `--target native` is omitted.
