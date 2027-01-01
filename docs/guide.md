# Using Bandage

[Settings](#settings) · [Lint fixes](#lint-fixes) · [Libraries](#libraries) · [Trace](#trace) · [Other checks](#other-checks) · [CI](#ci)

## Settings

Run `bandage init` for a commented `bandage.toml`. You can start small. This example
turns a warning into an error, disables one rule and lowers the complexity limit from 35 to 25.

```toml
[rules]
silent-catch = "error"
bool-param-flag = "off"

[complexity]
max = 25
```

Run `bandage explain` to list the rules and their defaults. Pick `error`, `warn`, `advice`
or `off` for each rule. Blood names like `unused_local` and `unwired_export` work too.
Bandage reports those as `unused-local` and `test-only-definition`.

Already have a `blood-lint.json` at the project root? Bandage reads `allow`, `affine`,
`lexicon`, `cache_keys` and `blood_repo` for `lint`, `watch`, `audit` and full scans.
Explicit settings in `bandage.toml` win.

```toml
[lint]
lexicon = true
affine = ["app.Socket"]
```

The [lint rules](../src/rules.blood) include 42 general checks and 22 project policies.
The policies are off until you ask for them:

- `lexicon` checks names against the conventions of Blood's own APIs.
- `cache_keys` turns on the eight cache-key checks under `compiler/` and `pkg/core/`.
- `blood_repo` is for the Blood repository. It turns on the rules for its folders and skips
  `test-only-definition` under `pkg/`, `std/` and `docs/`.

Use `affine` for move-only types.

For a one-off exception, put a comment above the line and say why.

```blood
// bandage-ignore-next-line unused-function -- called from the generated bindings
pub fn on_load() { }
```

You can also put it above the specific parameter, effect or catch. Bandage flags stale
comments except for `new-access` and `untested-change`, which depend on the Git diff.

## Lint fixes

Pass a file, folder or symbol to limit what Bandage reports and edits. It still checks
the whole workspace. If two functions share a name, Bandage lists your choices and
leaves both alone. Use `file:name` to pick one. Both `.blood` and `.🩸` work.

```sh
bandage lint src/cart.blood:shop.cart.subtotal --fix --dry-run
bandage lint src/cart.blood:shop.cart.subtotal --fix
```

For example, a `u64` already copies on read, so there's no need to clone the price.

```diff
 pub fn subtotal(price: u64, count: u64) -> u64 {
-    price.clone() * count
+    price * count
 }
```

Bandage can also fix redundant copies, read-only `get_cloned` lookups, unused arena
providers and `let assert` patterns that always succeed. Both commands report what
would remain after the edits. Add `--json` to get old and new text, UTF-8 byte ranges
(end excluded) and an `applied` flag in `fixes`.

The preview works offline without Blood. To apply edits, put `blood` on your `PATH`.
Bandage checks a temporary copy of the sources and lockfile. If the compiler refuses a
fix, Bandage leaves out the fixes in that definition, writes the others and says how many
it left out. If the copy needs files outside the workspace or your sources change during
validation, nothing is written. Review the diff and run your tests.

Bandage skips suppressed and baselined findings, files marked `@generated` or
`DO NOT EDIT` in the leading comments, and edits that would remove comments.
It defers overlapping fixes to a later run.

## Libraries

`bandage dead-code` assumes all callers are in your workspace. It checks library exports
and generated code, tracks tests separately and reports each unused definition.
`bandage lint --dead` includes the same checks plus lint.

If another project uses your library, list its public packages. Add callbacks and
custom entry points under `entry`. Put both before any section in `bandage.toml`.

```toml
public_packages = ["shop.client"]
entry = ["shop.plugins.*", "shop.on_frame"]
```

For all libraries, use `--open-world` or set `closed_world = false`. This keeps public
APIs, skips generated definitions and groups unused files. To review unused exports
separately, set `unused-export = "warn"` under `[rules]`. Tests in another package count
as clients. The library's own tests don't.

```sh
bandage dead-code --open-world
bandage lint --dead --entry shop.main
```

Use `--entry` to replace the usual program roots. Repeat it for multiple roots, or name
a package or namespace to use its public `@export` functions. Check for native callers
before deleting an `@export` or `@c_fn` function.

## Trace

`bandage trace shop.pricing.discount` shows how `shop.main` reaches `discount` through
`shop.cart.total`. Try `--cut` to see what else you'd lose. It doesn't edit files.

```console
$ bandage trace --cut shop.cart.total
cut function shop.cart.total  src/cart.blood:6
  breaks 1 that use it
    shop.main  main.blood:6
  nothing needs 2 more definitions after that, 6 lines in all
    struct shop.cart.Line  src/cart.blood:2
    function shop.pricing.discount  src/pricing.blood:4
```

For `x.close()`, Bandage follows the type of `x` through bindings, fields, closures,
generics, return types, patterns and [custom derives](benchmarks.md#dead-code).
If the type is unclear, `~>` and `likely` mark a probable match. `perhaps` marks other
possibilities.

## Other checks

| Command | What it looks for |
| --- | --- |
| `bandage bugs` | A byte slice that can split a UTF-8 character, or a C result declared non-null that can crash before your null check |
| `bandage dead-code` | Unreachable or test-only definitions, unread fields and collections, unused parameters and dependency mistakes |
| `bandage duplication` | Duplicate functions of 25+ tokens, even with renamed locals, and repeated blocks of 50+ tokens and 5+ lines |
| `bandage complexity` | Functions above the cognitive complexity limit |
| `bandage architecture` | Import cycles, access to another package's `.internal` namespace and violations of your layer or boundary rules |

For example, let only `app.store` use `bsqlite`. Each layer can use only those after it.

```toml
layers = ["app.view", "app.logic", "app.store"]

[[boundary]]
to = "bsqlite"
only_from = ["app.store"]
reason = "queries live in one place"
```

## CI

Check out the full Git history so Bandage can find the merge base. For PRs into `main`,
run this to annotate new or worse findings on GitHub.

```sh
bandage audit --base origin/main --format github
```

`audit` catches problems outside the diff too. Delete the last call to a function
and Bandage flags it in its original file. By default, `new-access` warns when a
manifest change grants capabilities or C access. To flag changed functions that no
`test` or `prop` reaches, set `untested-change = "warn"` under `[rules]`.

`lint` fails on warnings and errors. Other checks fail on errors. Override that with
`--fail-on error|warn|advice|never`. Exit codes are `0` for a pass, `1` for a failed
check and `2` if the command couldn't run. Use `--format sarif` for code scanning or
`--format json` for scripts.

Without Git, save a baseline once and check against it on later runs.

```sh
bandage --save-baseline bandage-baseline.json
bandage --baseline bandage-baseline.json
```
