# Changelog

## Unreleased

Built with Blood 0.0.22.

## 0.1.0 (2026-12-24)

The first release. bandage finds dead code, unused dependencies, import cycles, repeated code and
hard-to-follow functions in Blood projects. It is built with Blood 0.0.21 and reads what that accepts:

- a module called `workspace.blood` below the root, and a nested workspace that keeps its files to itself
- files that start with a byte order mark
- manifests written as `.Package { }` or `.Workspace { }`

Thanks to @JohnC0de, who reported and fixed a false `package-cycle` and `unlisted-dependency` where a local
shares its name with a function in another package ([#2](https://github.com/anveld-dev/bandage/pull/2)).
