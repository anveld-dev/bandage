<div align="center">

<h1>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="assets/banner.png">
    <img src="assets/banner.gif" width="960" alt="bandage">
  </picture>
</h1>

**Stop the bleeding in your Blood codebase.**

A linter and code analyzer for [Blood](https://blood-lang.org), written in Blood.<br>
Lint a workspace, preview fixes and trace dead code without a build.

[Quickstart](#quickstart) · [New in 0.3.0](#new-in-030) · [What it finds](#what-it-finds) · [Trace](#trace) · [CI](#in-ci) · [Configure](#configure) · [Coverage and speed](#can-i-trust-it)

[![CI](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml/badge.svg)](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml)
![Blood 0.0.26](https://img.shields.io/badge/Blood-0.0.26-dc1f3a)
[![License: MIT](https://img.shields.io/badge/license-MIT-dc1f3a)](LICENSE)

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/demo-dark.svg">
  <img src="assets/demo-light.svg" alt="bandage on a small shop project: two unused functions, an unused dependency, and two namespaces that use each other in a loop. Each comes with a file, a line and a fix.">
</picture>

</div>

The shop above passes `blood check`. Bandage still finds two unused functions, an unused
dependency and an import cycle. It works offline, even with type errors. If it can't read
a file, it reports the problem and keeps going.

## New in [0.3.0](https://github.com/anveld-dev/bandage/releases/tag/v0.3.0)

[`bandage lint`](#lint) covers **all 64 active lint rules in Blood 0.0.26** and reads
your [`blood-lint.json`](#lint-settings). The same checks run in `bandage`, `bandage watch`
and `bandage audit`. You can [preview fixes for a single function](#applying-lint-fixes)
without Blood. When you apply them, Bandage runs `blood check` on a temporary copy first.

On Blood's 6,122 files, Bandage [matched all 22,223 compiler lint findings](#lint-coverage)
and reported 1,654 more. In the [best of eight runs after an edit](#performance-after-an-edit),
`bandage lint --json` took **358 ms** without a cache and `blood lint --json` took
**60.94 s** with a warm cache. Watch mode took a median **39 ms** to analyze an edit.

[`bandage trace`](#trace) and [dead-code analysis](#dead-code-coverage) now follow calls
through generics, closures and custom derives. [`bandage bugs`](#bugs) flags unsafe
UTF-8 slices and C calls where a null result stops the program before your null check runs.

**Upgrading from 0.2.x?** Dead-code analysis now checks library exports and generated
definitions by default. [Declare external callers](#libraries-and-external-callers)
or pass `--open-world` to keep public APIs and skip generated code.

<details>
<summary>Keep the 0.2.x defaults for libraries, audits and complexity</summary>

[`bandage audit`](#audit-rules) now warns when a change grants new access, and
the [complexity limit](#complexity) rose from 25 to 35. To restore the earlier settings
and report unused library exports separately, merge these entries into `bandage.toml`.
Put `closed_world` before any section.

```toml
closed_world = false

[rules]
unused-export = "warn"
new-access = "off"

[complexity]
max = 25
```

</details>

## Quickstart

To install the latest release on Linux x86-64 with AVX2, run this at the root of a Blood project.

```sh
curl -fsSL https://github.com/anveld-dev/bandage/releases/latest/download/bandage-linux-x86_64.tar.gz | tar xz bandage
./bandage                      # full scan
./bandage lint                 # lint only
./bandage lint --fix --dry-run # preview fixes without changing files
```

[Releases](https://github.com/anveld-dev/bandage/releases) also include `linux-arm64` (Armv8.2-A
with dot product) and `macos-arm64` (macOS 15+). Scanning requires neither Blood nor Clang.
`bandage lint --fix` uses `blood check` to validate edits before applying them.
Linux needs glibc 2.34 or newer, as in Ubuntu 22.04, Debian 12 and RHEL 9.

<details>
<summary>Build from source</summary>

You need Blood 0.0.26, Clang 16+ and lld (`sudo apt install clang lld` on Ubuntu).
Set `BLOOD_CC` to select a different Clang.

```sh
git clone https://github.com/anveld-dev/bandage.git && cd bandage
blood pkg fetch                # fetch dependencies from Blood's repository
blood build --release          # writes ./bandage
```

</details>

Put `bandage` on your `PATH` for the examples below.

```sh
bandage lint src/cart.blood      # lint one file in the context of the workspace
bandage lint --dead              # include dead code and unused dependencies
bandage src/app                  # report only findings under src/app
bandage watch                    # check once, then report changes after each save
bandage bugs                     # check for UTF-8 slicing and C interop bugs
bandage explain unused-function  # see an example, caveats and a fix
```

## What it finds

A plain `bandage` scan includes lint, dead code, bugs, duplication, architecture and complexity.
`bandage explain` lists the rules and their default severities.

### Lint

`bandage lint` exits with status 1 for warnings or errors. Use `--fail-on error` to
match the default for other commands, or `--fail-on advice` for stricter checks.

```sh
bandage lint                           # lint the workspace
bandage lint src/cart.blood shop.main  # report just this file and this function
bandage lint --dead --entry shop.main  # check reachability from this entry point
bandage lint --fix --dry-run           # preview edits across the workspace
bandage lint --fix                     # validate the edits and apply them
```

The source checks look for swallowed failures, ignored values, unused locals and closure
parameters, misleading interpolation, ineffective tests, redundant effects and copies,
expensive collection operations, and ambiguous APIs. For example, `"$xs[0]"` prints the
value of `xs` followed by literal brackets. Write `"${xs[0]}"` to print its first element.
Run `bandage explain bare-interp-access` to see the rule and its caveats.
The [rule catalog](src/rules.blood) covers the 42 general checks and 22 project policies
in Blood 0.0.26. Project policies depend on the source paths or [lint settings](#lint-settings).

Plain lint also finds public functions that only tests reach in a program. It reports
these under `test-only-definition`, Bandage's name for the broader check. Add `--dead`
for the full dead-code and dependency report. With `--dead`, each `--entry NAME` supplies
a replacement program root. Use a qualified definition name, or name a package or
namespace to select its public `@export` functions. Repeat the option for several roots.

A file, directory or symbol limits both the findings you see and the edits Bandage
can apply. The analysis still follows calls across the workspace. Exact names win
over short names, then public definitions over private ones. If a name is ambiguous,
Bandage exits with code 1, lists file-qualified choices and leaves the files alone.
For example, `bandage lint src/cart.blood:shop.cart.subtotal` selects one definition. The same
syntax works for `.🩸` files, including with `--fix`. JSON errors include these choices
in `candidates`.

Like the dead-code check, lint includes generated definitions by default. It never
offers edits for files marked `@generated` or `DO NOT EDIT` in the leading comments.
Use `--open-world` to skip generated definitions or `ignore` to exclude specific paths.

Bandage reads source directly. The rules use local declarations, control flow and the
workspace graph. Missing types, indirect calls and generated code can change what is
visible. Keep `blood check` for type, ownership, effect and contract validation.

#### Applying lint fixes

Suppose `shop.cart.subtotal` clones a price before multiplying it. A `u64` already
copies on read, so Bandage can remove the clone.

```diff
 pub fn subtotal(price: u64, count: u64) -> u64 {
-    price.clone() * count
+    price * count
 }
```

Use the file and symbol together to limit the edit to that function. The first
command previews the fix in memory without Blood. Only the second changes source.

```sh
bandage lint src/cart.blood:shop.cart.subtotal --fix --dry-run
bandage lint src/cart.blood:shop.cart.subtotal --fix
```

Bandage can also fix unnecessary clones, read-only `get_cloned` lookups, unused arena
providers and `let assert` patterns that always succeed. It skips suppressed and
baselined findings. A second pass reports what remains, even for a preview.
With `--json`, edits appear in `fixes` with half-open UTF-8 byte offsets, the old and new
text, and an `applied` flag.

Before applying edits, Bandage runs `blood check` on a temporary copy of the workspace
sources and lockfile. This requires a working `blood` on PATH. If the proposed copy
cannot be checked, for instance because it relies on files outside the workspace,
the originals stay unchanged. Bandage also checks for source and lockfile changes
during validation. It preserves file permissions on POSIX, skips edits that would remove
comments, and defers overlapping edits. Review the diff and run your tests after applying fixes.

### Dead code and dependencies

`bandage dead-code` finds unreachable functions, types, constants, services and files.
It also flags definitions used only by tests and struct fields that code writes but never reads.
In manifests, it checks for unused, unlisted and test-only dependencies.

Inside functions, `unused-param` finds parameters a private function never reads. `unread-local` finds
lists and strings that code fills but never reads.

For enum variants, bandage distinguishes two cases.

- `unused-variant` means nothing names the variant.
- `unbuilt-variant` means code names the variant but no production code creates it. For example,
  a `match` handles `.Lost` but only tests ever set a parcel's state to `.Lost`.

#### Libraries and external callers

By default, bandage assumes all callers are in the workspace, like `blood lint --dead`. It checks
library exports and generated Blood files, follows tests separately from program entry points,
and reports each dead definition individually. To group findings by file, set `unused-file = "warn"`
or `"error"` under `[rules]`. Explicit `ignore` patterns still apply.

**If you publish a library**, list its package in `public_packages` to keep the public API and
everything it uses. Bandage recognizes benchmark entry points with the signature
`pub fn bench_name(mut b: std.perf.Bencher) -> u64`. For other benchmark runners,
individual callbacks or build tools, use `entry`. Put these settings before any
section in `bandage.toml`.

```toml
public_packages = ["shop.client"]
entry = ["shop.plugins.*", "shop.on_frame"]
```

For the previous behavior across all libraries, set `closed_world = false` or pass `--open-world`.
This also skips generated definitions and groups dead files. In this mode, you can review
unused exports separately with `unused-export = "warn"` under `[rules]`. A library's own tests
don't count as clients. Tests in another package do.

```sh
bandage dead-code --open-world
bandage trace --closed-world shop.pricing.discount
```

Both flags override the configuration for a plain run, `dead-code`, `lint`, `trace`, `audit` or `watch`.
Check for native callers before deleting code. The default scan warns about private `@c_fn`
and `@export` functions and exported constants with no visible caller.

### Bugs

`bandage bugs` finds code that can crash on unusual input.

- `utf8-slice` means a string is cut at a byte that may be in the middle of a character. `name[0..20]` crashes
  if an `é` or an emoji sits across byte 20.
- `ffi-null-check` means code checks a C result for null, but the declaration says it's never null.
  Blood stops the program before that check runs. Declare the result as an `Option` instead.

### Duplication

`bandage duplication` compares functions and blocks, skipping tests by default.

- `duplicate-function` catches the same function written under different names, even with
  renamed parameters and locals. It compares bodies of 25 tokens or more.
- `code-duplication` finds repeated blocks of at least 50 tokens and 5 lines by default.
  Use `--threshold PERCENT` to fail when the percentage of repeated lines exceeds your limit.

### Architecture

`bandage architecture` finds cycles between packages or namespaces. It also flags code that uses
another package's `.internal` namespace or breaks your [layer and boundary rules](#configure).

### Complexity

`bandage complexity` lists functions over the cognitive complexity limit (35 by default).
A plain `bandage` run counts these warnings without listing each function.

<a name="why-is-this-function-still-in-use"></a>

## Trace

**Who calls `discount`?** In the shop example, `bandage trace shop.pricing.discount` shows the path
from `shop.main` through `shop.cart.total` to `discount`. If there's no path, `trace` says so.

For a call like `x.close()`, Bandage follows the type of `x` through parameters, local bindings,
fields, generics, closures, return types and patterns. It also follows calls generated by
[custom derives](#dead-code-coverage). When the type is still unknown, `~>` and `likely` mark a
probable match. `perhaps` marks other possibilities. A `priv` method is local to its file.
A `quote` can put a call into a different file when the compiler expands it.

**What if I delete `total`?** `trace --cut` shows which callers would break and which other
definitions would become unused. It doesn't edit any files.

```console
$ bandage trace --cut shop.cart.total
cut function shop.cart.total  src/cart.blood:6
  breaks 1 that use it
    shop.main  main.blood:5
  nothing needs 2 more definitions after that, 9 lines in all
    struct shop.cart.Line  src/cart.blood:2
    function shop.pricing.discount  src/pricing.blood:4
```

## In CI

For pull requests targeting `main`, check out the full Git history so `audit` can find the merge base.

```sh
bandage audit --base origin/main --format github
```

`audit` checks the whole project and reports only what got worse. Delete the last call to a function
and bandage flags it as dead, even in a file you didn't touch.

- **Exit codes.** A run returns `1` for findings at or above the failure threshold, `0` otherwise,
  and `2` if the command could not run. The threshold defaults to `warn` for `lint` and `error`
  for other checks. Use `--fail-on error|warn|advice|never` to change it.
- **Output.** Use `--format github` for GitHub annotations, `--format sarif` for code scanning
  or `--format json` for scripts.

<details>
<summary>Compare against a saved baseline</summary>

Findings have stable IDs, so you can check for new or worse findings without Git.

```sh
bandage --save-baseline bandage-baseline.json  # once
bandage --baseline bandage-baseline.json       # each run
```

</details>

### Audit rules

`new-access` runs by default during `audit` (as a warning). It reports capabilities and C access
granted by changes to `package.blood` or `workspace.blood`, checking `caps`, `test_caps`,
`allow_ffi`, `allow_callbacks` and `ffi`. Removing a package's `caps` grants all capabilities. For a
new workspace package, bandage checks only its external dependencies.

`untested-change` is off by default. Enable it in [bandage.toml](#configure):

```toml
[rules]
untested-change = "warn"
```

`untested-change` flags new or changed functions that no `test` or `prop` reaches, even indirectly.
It skips `main`, benchmarks and dead code. bandage follows calls by name without running tests.
It can't see external test scripts or tell whether a test checks the result.

## Configure

Configuration is optional. `bandage init` writes `bandage.toml` at the project root with the defaults
commented out. This example restricts `bsqlite` to `app.store` and treats unused variants as errors.

```toml
layers = ["app.view", "app.logic", "app.store"]   # each may use only the ones after it

[[boundary]]
to = "bsqlite"
only_from = ["app.store"]
reason = "queries live in one place"              # printed with each violation

[rules]
unused-variant = "error"

[complexity]
max = 25
```

#### Lint settings

Existing `blood-lint.json` files at the project root are read automatically by commands
that include lint. Bandage understands `allow` (rules to disable), `affine` (move-only
types), `lexicon` and `cache_keys`. Explicit entries in `bandage.toml` take precedence.

```toml
[lint]
lexicon = true
affine = ["app.Socket"]

[rules]
silent-catch = "error"
shadowed-param = "advice"
bool-param-flag = "off"
```

The naming rules focus on public APIs in `std/` and `pkg/`. Set `lexicon` to extend them
to your own code. Some policies are repository-specific, including checks for
multi-letter generic parameters in `std/` and compiler protocol matches. The eight
cache-key checks require `cache_keys = true` and apply under `compiler/` and `pkg/core/`.

Use `error`, `warn`, `advice` or `off` under `[rules]`. Blood spellings such as
`unused_local` and `unwired_export` work in settings, suppressions and `explain`.
Reports use `unused-local` and `test-only-definition` respectively.

To suppress a finding, give a reason on the line above it. For a finding on
a declaration that names a particular parameter, effect or catch, you can also
put the comment immediately above that part of the declaration.

```blood
// bandage-ignore-next-line unused-function -- called from the generated bindings
pub fn on_load() { }
```

bandage warns about comments that no longer suppress anything. It skips this check for
`untested-change` and `new-access` because those findings depend on the change under review.

## Can I trust it?

Use `bandage watch` while editing and `bandage audit` to review a change. Before removing an API,
check its callers with `bandage trace` and confirm with `blood lint --dead` when the project compiles.

### Lint coverage

On the [Blood 0.0.26 sources](https://github.com/anomalyco/blood/tree/5e39bf1df33b6f948a10ad29dc8060682bf0233d),
`bandage lint` matched **22,223 of 22,223** findings from `blood lint` (100% recall).
The compiler reported findings for 46 rules. Both tools read the project's
`blood-lint.json`, which enables the naming and cache-key policies.

Run `tools/oracle WORKSPACE --lint --check-coverage` to repeat this check. It compares
the rule, relative path and line, counting repeated findings separately. It ignores
wording, severity and fix availability. Other workspaces can exercise different
cases or rules.

We reviewed all **1,654 additional findings** on that release and judged them
valid. They include 1,649 for `needless-clone`, one for `clone-in-loop` and four
for `reverse-pop-drain`. Applying those edits to a disposable copy passed
`blood check` and left the compiler's 22,223 lint findings unchanged.

Only three of those extra findings offer automatic edits. Review the rest in
context. For example, `assert key(a) == key(a.clone())` can check that separate
buffers with the same contents yield the same key. Bandage keeps the copy when
removing it would make both sides of a test's equality assertion identical.

Severity and fix availability also agreed on 22,219 of the 22,223 matches.
Bandage kept the other four as advice without an automatic edit. Three involve
copies passed to read-only parameters. In the fourth, switching from `get_cloned`
to `get_view` could let a borrowed value escape. Preview changes with
`bandage lint --fix --dry-run`.

### Dead-code coverage

On the [Blood 0.0.26 release](https://github.com/anomalyco/blood/tree/5e39bf1df33b6f948a10ad29dc8060682bf0233d),
the default scan matched every dead and test-only definition from `blood lint --dead`.
We compared category, full name and relative file path, excluding downloaded
dependencies under `.blood/pkgs/`.

| Workspace | Dead matched | Test-only matched | Extra dead | Extra test-only |
| --- | ---: | ---: | ---: | ---: |
| Blood 0.0.26 | 1,272 / 1,272 | 31,397 / 31,397 | 1 | 8 |
| Earlier comparison across 68 workspaces | 23,914 / 23,914 | 73,425 / 73,425 | 2 | 20 |

The nine extra findings in Blood 0.0.26 involve methods named `is_str`, `disarm`
and `wipe` on different types. We gave the affected methods distinct names and
updated their callers in a temporary copy. It passed `blood check`. Blood then
reported all nine in the same categories as Bandage. The table uses the unmodified
release. Bandage recognizes implicit runtime calls such as `std.rt.box_alloc_cell`
without an `entry` override.

The earlier comparison used saved compiler reports. Its Blood workspace used
compiler 0.0.23 on the 0.0.25 sources at `427981f`. The compiler refused one
test-only service, `LiveVariadicPointerHost`. We removed it and its dependent
test from a temporary copy and ran both tools there. Both matched 1,368 dead
and 30,979 test-only definitions. With `--open-world`, which keeps library APIs,
Bandage matched 103 dead and 1,067 test-only definitions on that copy.

For a call like `Row.load().close()`, bandage reads the code that generates `load` without
running it. It follows helper functions, local variables and branches that depend on
the shape of `Row`. If `load` returns a `File`, this call keeps `File.close` alive and
leaves `Socket.close` eligible for a dead-code warning. Both a plain run and
`bandage dead-code` do this by default.

In a separate check of 433 compiler-accepted programs that exercise custom derives, both
commands matched all 15,440 dead definitions without reporting any extra ones.

Results can differ on other workspaces. If several builders disagree about the return
type, bandage keeps all plausible callees. When it can identify the receiver, it may
flag a same-named method on another type that the compiler kept.

Bandage also checks fields, variants and dependencies, works on incomplete code, and can
limit reports to new or worsened findings. The compiler has more information about inferred
types and generated code. Neither tool sees every call made from outside the workspace.

### Performance after an edit

On Blood's 6,122 files (4.49 million lines), the best of eight runs after one edit took **358.2 ms**
for `bandage lint --json` and **60.94 s** for `blood lint --json` with a warm
Blood cache. Each column shows that tool's fastest run for each case. On an
unchanged workspace, Blood can reuse its saved report. Bandage scans the source
on every run. Blood also checks types and ownership.

| Default workers, best time | Bandage | Blood 0.0.26 | Faster tool | Pairs |
| --- | ---: | ---: | ---: | ---: |
| Blood, one edit | 358.2 ms | 60.94 s | Bandage 170× | 8 |
| Blood, unchanged | 360.8 ms | 61.7 ms | Blood 5.8× | 8 |
| Blood, first run | 360.1 ms | 131.27 s | Bandage 365× | 8 |

| Eight workers, median time | Bandage | Blood 0.0.26 | Pairs |
| --- | ---: | ---: | ---: |
| Blood, one edit | 777.9 ms | 93.4 s | 4 |
| Blood, unchanged | 791.3 ms | 71.19 ms | 4 |
| Blood, first run | 785.9 ms | 174.1 s | 4 |
| Bandage, one edit | 22.95 ms | 875.4 ms | 12 |
| Bandage, unchanged | 22.41 ms | 17.89 ms | 12 |
| Bandage, first run | 22.80 ms | 4.063 s | 12 |

These are wall times, including startup and output. We used identical
input for both commands and alternated which ran first. Each pair started with an
empty workspace cache, local dependencies and a warm OS file cache. We ran each
command again with no changes, then changed one number and timed both commands
again. On Blood we edited the compiler, standard library, CSV package and time
package in separate pairs. On Bandage's 177 files, we rotated through three rules.

We also compared profile-guided Bandage builds before and after the latest
optimizations. Each setting used 16 paired runs with an edit in Blood's JSON
cursor module. Both builds produced byte-for-byte identical reports in every
pair. With the default worker count, median CPU time fell 17% and wall time
fell 14.8%.

| Bandage build comparison | Previous | Optimized | Median peak memory |
| --- | ---: | ---: | ---: |
| Default workers | 428 ms | 365 ms | 350 to 358 MiB |
| Eight workers | 898 ms | 780 ms | 329 to 342 MiB |

With 12 workers, `bandage watch` took a median 583.7 ms to start on Blood.
Across 64 saves, it took a median **39 ms** to analyze an edit and **98.0 ms**
from the start of the write to the printed summary, including the wait for saves
to finish. In each of four sessions we edited and restored a comment and a number
in each of the same four files.

The benchmarks used profile-guided Bandage builds on a shared 16-core Ryzen 9
5900XT. Timings vary with machine load and the file you change. To repeat the
comparison on a disposable copy of a Blood 0.0.26 checkout, run
`tools/lint-bench --blood-root DIR`. Add `--default-workers --edits 8` for the
first table and use the low end of each reported range.

## Develop

<details>
<summary>Tests, compiler comparisons and releases</summary>

```sh
blood test && blood lint && ./bandage
tools/ci-test                     # run every Blood test once across up to four workers
tools/ci-self-test                # check test discovery, coverage and failure reporting
tools/cli-test                    # test the built binary end to end
tools/lint-test                   # exercise lint selection, settings, diagnostics and repairs
tools/lint-test --oracle          # compare trigger cases, selectors and cross-file copies with Blood
tools/lint-bench                  # time both linters after edits to a temporary copy of Bandage
tools/lint-bench --blood-root DIR # time first runs, unchanged reruns and edits on copies of Blood 0.0.26
tools/oracle WORKSPACE --lint     # compare ordinary lint findings by rule, file and line
tools/oracle WORKSPACE --missed   # compare definitions with blood lint --dead
tools/compare OLD NEW WORKSPACE   # compare two builds
tools/watch-test WORKSPACE        # compare watch with fresh runs
tools/lexer WORKSPACE             # compare the lexer with a reference implementation
tools/pgo WORKSPACE               # build as for a release, with a profile of a run on WORKSPACE
```

For a workspace lint comparison, `tools/oracle WORKSPACE --lint` runs both tools.
Use `--lint-json FILE` to reuse the output of `blood lint --json`. Repeated findings
on a single line count separately. A diagnostic on a declaration in one report and on
its parameter in the other counts as two differing locations. Use `--missed` to see
the locations. By default, additional Bandage findings make the comparison fail.
`--check-coverage` instead fails on missing compiler findings.

For dead code, add `--dead FILE` to `tools/oracle` to reuse a saved compiler report.
The comparison matches the full name and relative file path, skips downloaded packages
and counts each verdict separately. It exits
with status 1 when bandage reports a live definition or marks a test-only definition dead.
To check coverage, add `--check-coverage`. The comparison then fails if a compiler finding
is missing or falls in a different category. Extra findings are still printed for review.
Use `--missed` with it to list missing and misclassified definitions. Project settings still
apply. For example, an `entry` can keep a function that only tests call in the workspace.

`tools/update-blood` updates the Blood pin, runs the checks and tests the lint examples
against the new compiler. It also compares both builds on Blood's source.

To release, add notes under `Unreleased` in the [changelog](CHANGELOG.md), run
`tools/release VERSION`, then commit and push to `main`. For an unpublished version,
[CI](.github/workflows/ci.yml) runs the suite once per platform and tests the profile-guided
binaries it will ship. While each binary builds, [two Linux runners or three Mac runners](.github/workflows/tests.yml)
split that platform's suite. They must discover the same tests and pass each one exactly once.
The [release workflow](.github/workflows/release.yml) tags and publishes
only after all three platforms pass. A failed build retries on the next push. Running Release
by hand creates the same archives without publishing.

</details>

## License

[MIT](LICENSE)
