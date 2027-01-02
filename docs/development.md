# Working on Bandage

## Install

[Release builds](https://github.com/anveld-dev/bandage/releases/latest) support Linux
x86-64 with AVX2, Linux Arm64 with Armv8.2-A and dot product, and Apple silicon on
macOS 15+. Linux needs glibc 2.34 or newer.

The build for Windows x86-64 with AVX2 is experimental. It needs `VCRUNTIME140.dll` from the
[Visual C++ runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe), as Blood itself does, until
[Blood #1470](https://github.com/anomalyco/blood/issues/1470) is fixed. It is built without a profile.

On Linux x86-64 with AVX2, you can run Bandage straight from your project folder.

```sh
curl -fsSL https://github.com/anveld-dev/bandage/releases/latest/download/bandage-linux-x86_64.tar.gz | tar xz bandage
./bandage
```

## Build from source

Use the Blood version pinned in [package.blood](../package.blood), Clang 16+ and lld
(`sudo apt install clang lld` on Ubuntu). On Arm64 it takes Clang 18+ or Apple Clang 17+. Set `BLOOD_CC` to select a different Clang.

```sh
git clone https://github.com/anveld-dev/bandage.git && cd bandage
blood pkg fetch
blood build --release
./bandage
```

On Windows x86-64 you also need the Visual Studio Build Tools with the C++ workload, and Blood itself from its
[installer](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md#install-it). The binary is
`bandage.exe`.

## Test

Run these from the repo root after building.

```sh
blood test && blood lint && ./bandage
tools/cli-test                 # check the binary end to end
tools/lint-test --oracle       # check lint and fixes against Blood
tools/watch-test .             # compare watch with fresh scans while files change
tools/ci-test                  # split the test suite across workers
tools/ci-self-test             # check the test runner itself
```

For [compiler comparisons](benchmarks.md#check-your-own-project), `tools/oracle`
accepts saved reports via `--lint-json FILE` or `--dead FILE`. By default, extra
findings fail the comparison. Use `--check-coverage` to allow extras and catch
missed or misclassified findings. With `--lint` or `--lint-json`, `--exact` fails on both.
`--known FILE` fails on both too, except for the differences that FILE lists.

```sh
tools/compare OLD NEW WORKSPACE  # compare reports from two builds
tools/lexer WORKSPACE            # compare with the reference lexer
tools/pgo WORKSPACE              # build a binary with a profile from this workspace
```

## Release

`tools/update-blood` updates the compiler pin, runs the suite, compares both builds on
Blood's source, and checks dead code and lint there against the compiler. It fails on any
difference that isn't in [tools/known-differences](../tools/known-differences).

Add notes under `Unreleased` in the [changelog](../CHANGELOG.md), run `tools/release VERSION`,
then commit and push to `main`. [CI](../.github/workflows/ci.yml) builds the release
binaries and [splits tests](../.github/workflows/tests.yml) across runners on each platform.
Every runner must discover the same tests and each test must pass once per platform.

The [release workflow](../.github/workflows/release.yml) tags and publishes after every
platform passes. A failed build retries on the next push. Running Release by hand creates
the same archives without publishing.
