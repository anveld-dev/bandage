# Changelog

## Unreleased

- Built with Blood 0.0.30.
- `bandage lint` has the 15 lint rules that were new in Blood 0.0.29. `omitted-default-field` is on by default.
  It finds struct patterns that leave out a field with a default and don't say so with `..`.
- With `lexicon`: `too-many-params`, `enum-none-variant`, `forwarding-twin`, `default-boilerplate`, `trivial-alias`,
  `result-str-return`, `str-to-bytes-forwarder`, `trivial-is-predicate`, `shared-core-fan-in`, `into-param-order`
  and `lex-try-parse`. `lex-banned-suffix` also finds `_opt`.
- With `blood_repo`: `retired-codename-prefix`, `mixed-namespace-dir` and `multi-namespace-file`.
- `bool-param-flag` also checks the operations of public services and traits, and no longer checks test files.
  With `lexicon` it checks private functions and operations too.
- `lex-stutter-type` no longer suggests names that are taken, such as `Vec` for `bit.BitVec`.
- `needless-clone` no longer suggests passing borrowed text where Blood then reports `view_escapes`.
- `unused-needs` knows that `std.test.wait_until` needs `Clock`.
- `unused-fails` follows a `Result` through functions that pass on failures, such as `std.sync.Shared.with_mutex`,
  and the error of `fail err` where `err` comes from an `Option` or a `Result`.
- `clone-in-loop` follows functions in other files that return `str`, `Vec`, `Map` or `Set`.
- Runs on Windows, thanks to the port by t5k6 (#6). The new download for Windows x86-64 is experimental and
  needs the Visual C++ runtime, which you have if Blood runs on your machine.

## 0.3.2 (2026-12-30)

- Dead-code analysis follows what a variant holds when it is made by its path, as in `Option.Some(dog)`. It
  used to keep every method with the same name as one called on that value. On Blood 0.0.28 it now finds all
  1,314 dead and 32,750 test-only definitions.

## 0.3.1 (2026-12-30)

- Built with Blood 0.0.28. `bandage lint` follows its lint rules.
- Reads `blood_repo` from `blood-lint.json` and `bandage.toml`. 0.3.0 stopped at it with "unknown key".
- The rules for the folders of the Blood repository (`feature-other`, `wildcard-enum-match`, `ambient-libc`
  and `multi-letter-generic`) are off unless `blood_repo` is set, so a `compiler/` or `pkg/` of your own no
  longer turns them on. `test-only-definition` now also covers `pkg/`, `std/` and `docs/` elsewhere.
- Naming conventions only run with `lexicon = true`, also in `pkg/` and `std/`. `banned-knob-name` reports
  types, services and traits that end in `Opts`, `Cfg`, `Ctx`, `Ctrl` or `Err`, private ones too.
- Reads the fields of a variant in a condition or contract whatever follows them, as in
  `requires door is .Open { since: 1 } ensures { r => r > 0 }`. A contract like this one made bandage skip the file.
- `high-complexity` no longer takes the fields in `if x is .A { n } | .B { n } {` for the body.
- `unused-fails` no longer reports a function that calls a closure parameter with `?` when another file has a
  function of the same name.
- `silent-catch`, `map-double-probe`, the rules for building text from bytes, raw BLAKE3 cache keys and the list
  of impure `std` functions follow the changes in Blood 0.0.28.

## 0.3.0 (2026-12-29)

`bandage lint` checks all 64 active Blood 0.0.26 lint rules without building your project.
The same checks now run in `bandage`, `watch` and `audit`.

### Upgrading

- **Dead-code analysis now assumes all callers are in the workspace.** It checks library
  exports, generated definitions and individual definitions in dead files. Declare callbacks
  with `entry` and published APIs with `public_packages`. To keep the old behavior, use
  `--open-world` or set `closed_world = false` in `bandage.toml`.
- `bandage lint` fails on warnings by default. Other commands keep their error threshold.
  Use `--fail-on advice` to include advisory findings in the exit status.
- Scanning works without Blood. Keep `blood check` for compiler validation.

### Lint and fixes

- Limit lint to a file, directory or symbol. Add `--dead` and repeat `--entry` to check
  reachability from specific program roots. Both `.blood` and `.🩸` files work with
  selectors, fixes, test detection and watch mode.
- Preview changes with `bandage lint --fix --dry-run`. Before writing files, `--fix`
  runs `blood check` on a temporary copy of the workspace.
- Cross-file checks follow borrowed arguments, collection types, effects and arithmetic
  helpers. Fixes preserve copies captured by tasks, arenas required by nested providers
  and intentional clone comparisons in tests.
- On Blood's own sources, Bandage matched **22,223 of 22,223** compiler lint findings by
  rule, relative file, line and count. It reported 1,654 more. Four matched findings
  have advice in place of an automatic fix. Project policies depend on file paths and
  the settings in `blood-lint.json` or `bandage.toml`.

### Dead code and bugs

- Dead-code analysis and `trace` follow receiver types through bindings, generics, patterns,
  fields, closures, method results and custom derives. They distinguish field reads from
  method calls and respect method visibility, argument counts and shadowed names.
- The scanner recognizes benchmark entry points, implicit runtime calls, service operations
  and generated types. It matched all 1,272 dead and 31,397 test-only definitions on Blood
  0.0.26. Across 68 workspaces it matched all 23,914 dead and 73,425 test-only definitions,
  with two additional dead and 20 additional test-only definitions.
- `unused-export` counts tests in another package as callers and finds exports used only
  by other unused exports. New checks find unused private parameters, unread collections
  and fields that are written but never read.
- `bandage bugs` and the default scan flag UTF-8 slices that can split a character and
  null checks on C results declared non-null.

### Speed and compatibility

- Release binaries use profile-guided optimization and retain Linux support down to glibc 2.34.
- Bandage stops at the first separator in a `match` arm, avoiding repeated scans of the
  remaining arms in large comma-separated tables.
- `watch` relinks fewer files and tracks inputs to custom derives. It also catches strings
  naming a field or variant introduced by a later edit. `watch` and `audit` reuse duplicate
  search fingerprints while still checking which copies match across the workspace.
- On Blood's 6,122 files, the best of eight runs after an edit took **358 ms** for
  `bandage lint --json` and **60.94 s** for `blood lint --json` with a warm Blood cache.
  Blood can reuse a saved report on an unchanged run. Bandage scans the source each time.
  See the [measurements and reproduction steps](https://github.com/anveld-dev/bandage/blob/v0.3.0/README.md#performance-after-an-edit).

## 0.2.3 (2026-12-29)

- The Linux downloads now start on systems with glibc 2.34 and 2.35, such as Ubuntu 22.04 and RHEL 9. Every release so
  far stopped there with "version `GLIBC_ABI_DT_RELR' not found".

## 0.2.2 (2026-12-29)

- Built with Blood 0.0.26.
- Reads source files that end in `.🩸`, as Blood 0.0.26 does, also in `audit` and `watch`. bandage used to pass over
  them, and to call what only they use dead.
- A member of a workspace may be written as `./app`, `./*` or `app/`. bandage used to miss such packages.

## 0.2.1 (2026-12-27)

- Built with Blood 0.0.25.
- `**/` in the `include`, `exclude` and `unloaded` of a manifest is any number of directories, none included, as in
  Blood 0.0.24. bandage used to miss `src/main.blood` under `src/**/*.blood`, and to call what only it uses dead.

## 0.2.0 (2026-12-26)

- `duplicate-function` finds a function that is there already, whatever it and its locals are called. `code-duplication`
  misses most of these, since it compares text of at least five lines.
- `unbuilt-variant` finds an enum variant that code names and none makes, or only tests do.
- `trace --cut NAME` tells what breaks if you delete a definition, and what nothing needs any more after that.
- `untested-change`, off by default: `audit` reports new and changed functions that no `test` or `prop` reaches.
- In an audit, copies are reported where the change made them, and not at the first of them by path.
- A string with a tag, as in `sql"select $x"`, counts as a use of the tag's package and of its `begin`, `lit`, `val` and
  `finish`. A package used only this way no longer causes a false `unused-dependency`.
- `trace` says so where a file it could not read may use the definition, and no longer calls that one dead.
- `explain` no longer suggests a comment for the two rules that no comment can suppress.
- Faster on large projects, even with the new checks: a full run takes about 10% less time on one of 6,000 files and
  nearly 30% less on one of 1,000 large ones. On the first, `audit` takes 12% less, `duplication` on its own 11%,
  `architecture` 37%, and `trace` about half.

## 0.1.2 (2026-12-25)

- `trace` lists the callers that may reach a method through a value, as in `w.fonts.wrap()`, where it used to say
  "used by nothing directly". Since it reads names and not types, it says whether such a call is likely or only perhaps
  of this method, and prefers a way without the doubtful ones.
- `unused-const` is a warning for one of a list, such as `KEY_A` beside `KEY_B`, while others of the list are used.
  Setting the rule's severity in `bandage.toml` still decides for all.
- `unused-field` no longer advises deleting the code that fills the field, since that may do more, such as reading the
  next value from a file.

## 0.1.1 (2026-12-25)

Built with Blood 0.0.23.

- `new-access`, off by default: `audit` reports capabilities and C access that a change adds to a manifest.
  @mattmartinez asked for it and worked out how it should behave
  ([#3](https://github.com/anveld-dev/bandage/issues/3)).
- A type parameter or a variant that shares its name with a type in another package no longer causes a false
  `package-cycle` or `unlisted-dependency`. Thanks to @sxnzs, who found and fixed it
  ([#4](https://github.com/anveld-dev/bandage/pull/4)).
- Where a name leads to several definitions, only the nearest counts for `package-cycle` and `unlisted-dependency`.
- `unused-dependency` and `test-only-dependency` stay quiet about packages that only bring others along, and about
  outside packages while the code names something no listed package accounts for.
- An attribute such as `@inline`, a word of the language and a method called `main` are no longer taken for a use of a
  function or for the start of a program.
- `requires w is .A { n } | .B { n } { .. }`, which Blood 0.0.23 accepts, is no longer a `parse-error`. Neither is
  a contract that ends in braces when the function's body starts on the next line.

## 0.1.0 (2026-12-24)

The first release. bandage finds dead code, unused dependencies, import cycles, repeated code and
hard-to-follow functions in Blood projects. It is built with Blood 0.0.21 and reads what that accepts:

- a module called `workspace.blood` below the root, and a nested workspace that keeps its files to itself
- files that start with a byte order mark
- manifests written as `.Package { }` or `.Workspace { }`

Thanks to @JohnC0de, who reported and fixed a false `package-cycle` and `unlisted-dependency` where a local
shares its name with a function in another package ([#2](https://github.com/anveld-dev/bandage/pull/2)).
