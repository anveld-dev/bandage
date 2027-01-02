# Bandage and Blood

We compared the findings on the [Blood 0.0.28 sources](https://github.com/anomalyco/blood/tree/v0.0.28),
6,363 files and 4.62 million lines. The timings are from [Blood 0.0.26](https://github.com/anomalyco/blood/tree/5e39bf1df33b6f948a10ad29dc8060682bf0233d),
6,122 files and 4.49 million lines. Bandage reads source directly.
Keep `blood check` for types, ownership, effects and contracts.

## Speed

These are the best times for each command across eight pairs of runs with the default
worker counts. Bandage scans the source every time. Blood also checks types and
ownership and can reuse its saved report when nothing changed.

| Workspace | `bandage lint --json` | `blood lint --json` | Faster tool |
| --- | ---: | ---: | ---: |
| One edit, warm Blood cache | 358.2 ms | 60.94 s | Bandage 170× |
| Unchanged | 360.8 ms | 61.7 ms | Blood 5.8× |
| First run, empty cache | 360.1 ms | 131.27 s | Bandage 365× |

We also limited both tools to eight workers. These are **medians**.

| Workspace | Bandage | Blood 0.0.26 | Pairs |
| --- | ---: | ---: | ---: |
| Blood, one edit | 777.9 ms | 93.4 s | 4 |
| Blood, unchanged | 791.3 ms | 71.19 ms | 4 |
| Blood, first run | 785.9 ms | 174.1 s | 4 |
| Bandage, one edit | 22.95 ms | 875.4 ms | 12 |
| Bandage, unchanged | 22.41 ms | 17.89 ms | 12 |
| Bandage, first run | 22.80 ms | 4.063 s | 12 |

We timed startup through output, alternating which tool went first. Each pair started
with local dependencies, a warm OS file cache and an empty workspace cache. We ran
both commands again unchanged, then edited one number and reran both. We rotated
through Blood's compiler, standard library, CSV and time packages. On Bandage's 177
files we rotated through three rules.

With 12 workers, `bandage watch` took a median 583.7 ms to start on Blood. Across
64 saves it took a median **39 ms** to analyze an edit and **98 ms** from the first
write to the printed summary, including the wait for saves to finish. In each of
four sessions we edited and restored a comment and a number in each of the four files.

We used profile-guided builds on a shared 16-core Ryzen 9 5900XT. To repeat the
first table, run this on a disposable checkout and take the low end of each range.

```sh
tools/lint-bench --blood-root DIR --default-workers --edits 8
```

For eight-worker medians on Blood, run `tools/lint-bench --blood-root DIR`.
`tools/lint-bench --edits 12` measures edits to Bandage after a warmup.

## Lint

On Blood 0.0.30, Bandage matched **22,717 of 22,746** compiler findings by rule, relative path, line and count.
Of the 29 it missed:

- 22 are namespace rules for Blood's own repository. Bandage reports the same files and namespaces, but a few
  lines away where the first type has a `@derive`.
- Four are `cache-key-zero-hash-in-hash`.
- Two are `trivial-alias` for functions that forward to generated code.
- One is a `len` method that only tests use.

It also reported 1,755 findings that Blood didn't: 1,726 `needless-clone`, the same 22 namespace findings on their
other lines, four `reverse-pop-drain`, two `trivial-alias` and one `clone-in-loop`. We applied 1,351 of those
`needless-clone` suggestions to a copy of Blood's source, and it still passed `blood check`.

On Blood 0.0.28, Bandage matched **21,404 of 21,408** compiler findings by rule, relative
path, line and count. Blood reported findings for 46 rules. Both tools read the project's
`blood-lint.json`, which enables naming, cache-key and repository checks. Bandage missed two
`clone-in-loop` and two `unused-fails` findings.

There, it also reported 1,703 findings that Blood didn't: 1,698 `needless-clone`, one
`clone-in-loop` and four `reverse-pop-drain`. We haven't reviewed these one by one.
They're the same kinds as on Blood 0.0.26, where we did.

On Blood 0.0.26, Bandage matched all 22,223 findings. Severity and fix availability agreed on 22,219 findings. Bandage gave advice without
an automatic fix for three copies passed to read-only parameters and one `get_cloned`
where switching to `get_view` could let a borrowed value escape.

We reviewed **1,654 extra findings** and judged them valid. They included 1,649
`needless-clone`, one `clone-in-loop` and four `reverse-pop-drain` findings. Applying
the suggested changes to a temporary copy passed `blood check` and left the compiler's
22,223 findings unchanged.

Only three extras offer automatic edits. A clone might be intentional, for example
in `assert key(a) == key(a.clone())`. Bandage keeps the copy when removing it would
make both sides of a test's equality assertion identical.

## Dead code

We compared the category, full name and relative file for each definition reported
by `blood lint --dead`, excluding downloaded dependencies in `.blood/pkgs/`.

| Workspace | Dead matched | Test-only matched | Extra dead | Extra test-only |
| --- | ---: | ---: | ---: | ---: |
| Blood 0.0.30 | 1,258 / 1,258 | 33,945 / 33,959 | 1 | 8 |
| Blood 0.0.29 | 1,258 / 1,258 | 33,942 / 33,956 | 1 | 8 |
| Blood 0.0.28 | 1,314 / 1,314 | 32,750 / 32,750 | 1 | 8 |
| Blood 0.0.26 | 1,272 / 1,272 | 31,397 / 31,397 | 1 | 8 |
| Earlier comparison across 68 workspaces | 23,914 / 23,914 | 73,425 / 73,425 | 2 | 20 |

The nine extras are alike on all four versions. No production code uses them. They involve methods named
`is_str`, `disarm` and `wipe` on different types, which `blood lint --dead` doesn't tell apart
by type. On 0.0.26 and 0.0.28, we gave them distinct names and updated their callers in a temporary copy.
Blood then reported all nine in the same categories.

Bandage keeps the same 14 definitions on Blood 0.0.29 and 0.0.30 that only tests use. Twelve are methods called `len`, which it keeps
because it can't tell the type in one `.len()` call. One is used by such a method, and one is a type whose name
begins another's.
The table uses the unmodified releases.

The earlier comparison used saved compiler reports. We ran compiler 0.0.23 on
Blood 0.0.25 at `427981f`. It rejected the test-only service `LiveVariadicPointerHost`,
so we removed it and its dependent test from a temporary copy for both tools.
On that copy, Bandage matched 1,368 dead and 30,979 test-only definitions.

For `Row.load().close()`, Bandage reads the code that generates `load` without running
it. If `load` returns a `File`, the call keeps `File.close` alive and leaves `Socket.close`
eligible for a warning. If the return type is unclear, Bandage keeps plausible callees.
On 433 compiler-accepted programs exercising custom derives, Bandage matched all
15,440 dead definitions with no extras.

## Check your own project

Results depend on your code and settings. These commands fail on missed compiler
findings and print extras for review. Add `--missed` to see individual misses.

```sh
tools/oracle WORKSPACE --lint --check-coverage
tools/oracle WORKSPACE --check-coverage
```
