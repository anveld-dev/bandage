<div align="center">

<h1>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="assets/banner.png">
    <img src="assets/banner.gif" width="960" alt="bandage">
  </picture>
</h1>

**Stop the bleeding in your Blood codebase.**

A linter for [Blood](https://blood-lang.org), written in Blood.<br>
Catch bugs, dead code and duplicate functions even when your project won't compile.

[![CI](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml/badge.svg)](https://github.com/anveld-dev/bandage/actions/workflows/ci.yml)
![Blood 0.0.30](https://img.shields.io/badge/Blood-0.0.30-dc1f3a)
[![License: MIT](https://img.shields.io/badge/license-MIT-dc1f3a)](LICENSE)

</div>

## Quickstart

[Download Bandage](https://github.com/anveld-dev/bandage/releases/latest) for Linux
(x86-64 or Arm64) or macOS (Apple silicon).
Unpack it, put `bandage` on your `PATH` and run it from your project folder.

```sh
bandage          # run all checks
bandage watch    # see what changed after each save
```

Releases after 0.3.2 also have an experimental build for Windows (x86-64). It needs the
[Visual C++ runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe), which you already have if Blood runs on
your machine.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/demo-dark.svg">
  <img src="assets/demo-light.svg" alt="Bandage finds two unused functions, an unused dependency and an import cycle in a shop project.">
</picture>

## Lint and fix

`bandage lint` checks your whole project. It supports the 79 lint rules of
Blood 0.0.30 and picks up your `blood-lint.json`.

```sh
bandage lint src/cart.blood --fix --dry-run  # preview fixes in one file
bandage lint src/cart.blood --fix            # apply them
```

You only need Blood to apply fixes. Bandage runs `blood check` on a copy first.
If the check fails, your files stay untouched.

On the source of Blood 0.0.30, Bandage matched **22,717 of 22,746 lint findings**.
After an edit to Blood 0.0.28, Bandage took **358 ms** without a cache and `blood lint` took
**60.94 s** with a warm cache ([best of eight runs](docs/benchmarks.md#speed)).

## Common questions

| Question | Command |
| --- | --- |
| What's unused? | `bandage dead-code` |
| Who calls `discount`? | `bandage trace shop.pricing.discount` |
| What breaks if I delete `total`? | `bandage trace --cut shop.cart.total` |
| How do I fix `unused-function`? | `bandage explain unused-function` |
| Which problems did this PR introduce? | `bandage audit --base origin/main` |

Writing a library? `bandage dead-code --open-world` keeps your public API even if
nobody in the repo calls it.

[Configuration and CI](docs/guide.md) · [Coverage and benchmarks](docs/benchmarks.md) · [Build and test](docs/development.md)
