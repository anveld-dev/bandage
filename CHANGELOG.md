# Changelog

## Unreleased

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
