<div align="center">

<h1>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="assets/banner.png">
    <img src="assets/banner.gif" width="960" alt="bandage">
  </picture>
</h1>

**Stop the bleeding in your Blood codebase.**

A code analyzer for [Blood](https://blood-lang.org), written in Blood.<br>
Find dead code, unused dependencies, import cycles and duplicate functions without a build.

[Quickstart](#quickstart) · [What it finds](#what-it-finds) · [Trace](#trace) · [CI](#in-ci) · [Configure](#configure) · [Compiler comparison](#can-i-trust-it)

[![CI](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml/badge.svg)](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml)
![Blood 0.0.25](https://img.shields.io/badge/Blood-0.0.25-dc1f3a)
[![License: MIT](https://img.shields.io/badge/license-MIT-dc1f3a)](LICENSE)

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/demo-dark.svg">
  <img src="assets/demo-light.svg" alt="bandage on a small shop project: two unused functions, an unused dependency, and two namespaces that use each other in a loop. Each comes with a file, a line and a fix.">
</picture>

</div>

The shop above passes `blood check`. bandage still finds two unused functions, an unused dependency
and an import cycle. Each rule suggests a fix. When bandage can't tell whether something is used, it stays quiet.

On a 16-core desktop, bandage checks all 4.3 million lines of Blood's repository in about 0.2 seconds.
There's no cache to warm up. It works offline, even with type errors. If it can't read a file,
it reports the problem and keeps going.

## Quickstart

On Linux x86-64 with AVX2, run this at the root of a Blood project.

```sh
curl -fsSL https://github.com/anveld-dev/bandage/releases/latest/download/bandage-linux-x86_64.tar.gz | tar xz bandage
./bandage
```

[Releases](https://github.com/anveld-dev/bandage/releases) also include `linux-arm64` (Armv8.2-A
with dot product) and `macos-arm64` (macOS 15+). Neither Blood nor Clang is required.
Linux needs glibc 2.36 or newer, as in Debian 12 and Ubuntu 24.04. Ubuntu 22.04 and RHEL 9 are too old.

<details>
<summary>Build from source</summary>

You need Blood 0.0.25, Clang 16+ and lld (`sudo apt install clang lld` on Ubuntu).
Set `BLOOD_CC` to select a different Clang.

```sh
git clone https://github.com/anveld-dev/bandage.git && cd bandage
blood pkg fetch                # fetch dependencies from Blood's repository
blood build --release          # writes ./bandage
```

</details>

Put `bandage` on your `PATH` for the examples below.

```sh
bandage src/app                # report only findings under src/app
bandage watch                  # check once, then report changes after each save
bandage explain unused-export  # see an example, caveats and a fix
```

## What it finds

`bandage` runs all four checks. `bandage explain` lists each rule and its default severity.

### Dead code and dependencies

`bandage dead-code` finds unreachable functions, types, constants, services and files.
It also flags unread struct fields and definitions used only by tests, and can flag exports unused in the workspace when `unused-export` is enabled.
In manifests, it checks for unused, unlisted and test-only dependencies.

For enum variants, bandage distinguishes two cases.

- `unused-variant` means nothing names the variant.
- `unbuilt-variant` means code names the variant but no production code creates it. For example,
  a `match` handles `.Lost` but only tests ever set a parcel's state to `.Lost`.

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

bandage follows names without resolving types. For ambiguous calls like `x.close()`,
`~>` and `likely` mark a probable match. `perhaps` marks other possibilities.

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

- **Exit codes.** By default, `0` means no errors, `1` means errors and `2` means bandage couldn't run.
  Add `--fail-on warn` to fail on warnings too.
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

To suppress a finding, give a reason on the line above it.

```blood
// bandage-ignore-next-line unused-function -- called from the generated bindings
pub fn on_load() { }
```

bandage warns about comments that no longer suppress anything. It skips this check for
`untested-change` and `new-access` because those findings depend on the change under review.

## Can I trust it?

Use `bandage watch` while editing, `bandage audit` on pull requests and `blood lint --dead` for a deeper check.

If five functions are called `parse`, the compiler can tell which one a call means. When bandage
can't tell, it stays quiet. One call can keep all five alive.

We compared both tools on Blood's own repository at version 0.0.25, with 152 packages,
5,916 files and 4.3 million lines. The compiler refuses one test-only service in there, so we took that out first.

| | bandage | `blood lint --dead` |
| --- | --- | --- |
| Unused struct fields, enum variants and dependencies | Checks all three | No |
| Code with type errors | Works | Has to compile first |
| Report only what got worse | `bandage audit` | No |
| Time on Blood's repository | About 0.2 s, every run | As fast when nothing changed, minutes on a first run or after a change |

The compiler listed 1,368 dead definitions. bandage marked 97 as dead,
flagged 235 more as unused exports or test-only, and missed 1,036.

The compiler agreed on all 1,131 definitions bandage marked dead or test-only.

| Finding | Count | Compiler disagreed |
| --- | ---: | ---: |
| Dead function, type, const or service | 97 | **0** |
| Only tests use it | 1,034 | **0** |
| Export unused in the workspace (warning) | 2,518 | 22 |

The compiler generates code that uses those 22 exports. Before deleting a public export,
check for generated code and callers outside your workspace.

## Develop

<details>
<summary>Tests, compiler comparisons and releases</summary>

```sh
blood test && blood lint && ./bandage
tools/cli-test                    # test the built binary end to end
tools/oracle WORKSPACE            # compare findings with the compiler
tools/compare OLD NEW WORKSPACE   # compare two builds
tools/watch-test WORKSPACE        # compare watch with fresh runs
tools/lexer WORKSPACE             # compare the lexer with a reference implementation
```

`tools/update-blood` updates the Blood pin, runs the checks and compares both builds on Blood's source.

To release, add notes under `Unreleased` in the [changelog](CHANGELOG.md), run
`tools/release VERSION`, then commit and push to `main`. The [workflow](.github/workflows/release.yml)
tags and publishes only after all three platforms pass. If a check fails, the next push retries it.

</details>

## License

[MIT](LICENSE)
