# kovarex commander

A Total Commander style dual-pane file manager, written in [kpp](https://github.com/kovarex/kpp).

## Goals

- Classic two-panel layout with keyboard-first navigation, in the spirit of Total Commander.
- Cross-platform: Windows and Linux first, macOS later.
- Written entirely in kpp.

## Status

The first step: the file manager's model and a text view of it.

- `src/core/`: the model, independent of any UI. `Panel` lists a directory (`..`, then directories, then
  files), sorts it by name, extension, size or time (choosing the same column again reverses it), moves a
  cursor, enters directories and goes back up with the cursor on the directory it came from, and keeps a
  selection. `Commander` holds the two panels and which one is active.
- `src/console/`: `ConsoleView` prints both panels side by side in Total Commander's columns.
- `tests/`: the model's tests, on directory trees made under the temporary directory.

The interactive UI is not chosen yet (see the pull request that added this).

## Building

Install [kpp](https://github.com/kovarex/kpp/releases) (on Linux it needs clang 19 or later and lld:
`KPP_CLANG=/usr/bin/clang-19` when clang 19 is not the clang on the PATH). In this directory:

```
kpp                                     # build (debug)
kpp kovarex-commander --run [LEFT] [RIGHT]  # show two directories side by side
kpp --test                              # run the tests
```

## Downloads

The newest build is always the [latest release](https://github.com/kovarex/kovarex_commander/releases/latest):
a zip and an installer for Windows, a tar.gz for Linux (x86-64, glibc 2.39 or later).

## CI and releases

`.github/workflows/ci.yml` runs `kpp --test`, builds the release configuration and packages it on Linux and
Windows for every push to main and every pull request. Every green push to main publishes the packages as
the release "kovarex commander X.Y.Z", marked Latest. The version works as kpp's (`tools/version.sh`): X.Y is
the `VERSION` file, changed by hand to start a new version, and Z counts the commits since `VERSION` last
changed, so the commit that changes it is X.Y.0.
A pull request's packages are kept as its run's artifacts for 14 days. `.github/kpp-version` is the kpp
release CI uses; change it to move to a newer kpp.
