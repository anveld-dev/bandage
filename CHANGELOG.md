# Changelog

## Unreleased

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
