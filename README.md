# QSB
[![Release assets](https://github.com/kubrick06010/qsb/actions/workflows/release-assets.yml/badge.svg)](https://github.com/kubrick06010/qsb/actions/workflows/release-assets.yml)
QSB is a clean-room Swift modernization of WinQSB-style operations research
workflows. It provides a portable core library, a command-line tool, normalized
JSON formats, and a native macOS shell for educational model parsing, solving,
validation, and inspection.

The project can read selected legacy WinQSB model formats from local reference
fixtures, but it does not redistribute the original WinQSB application,
installer payload, help files, manual, or bundled examples.

## Repository Safety

Public commits and remotes must contain only clean-room source code, tests,
documentation, and non-proprietary fixtures.

See [docs/LEGACY_REFERENCE_POLICY.md](https://github.com/kubrick06010/qsb/blob/main/docs/LEGACY_REFERENCE_POLICY.md) for the
working policy before creating or pushing a remote repository.

## Build

```sh
swift build
```

Building the macOS app requires Xcode 16 or later so that Swift 6 uses a
matching SwiftUI SDK. The app deployment target remains macOS 14.

## Test

```sh
swift test
```

Some compatibility tests expect private local fixtures in `reference/winqsb/`.
If those files are absent, run the tests that do not require local-only
compatibility fixtures.

## CLI

```sh
swift run qsb inspect <file>
swift run qsb validate <file>
swift run qsb export-json <legacy-file>
swift run qsb solve <legacy-file> [--backend native|validate|external]
swift run qsb solve-json <json-file> [--backend native|validate|external]
```

These generic commands route through the existing QSBCore import, validation,
normalized JSON, and family-specific backend layers. Family-specific commands
remain available as stable shortcuts for established workflows. See the
[porting roadmap](docs/PORTING_ROADMAP.md) for the broader command inventory.

For LP and MIP models, plus minimum-cost flow, transportation, aggregate
planning, and goal programming, `--backend external` selects the optional
open-source HiGHS adapter when a host-provided `highs` executable is
discoverable through `QSB_HIGHS_PATH` or `PATH`. QSB does not bundle solver
binaries; see [docs/BACKENDS.md](docs/BACKENDS.md) for setup and scope.

Legacy WinQSB fixtures are local-only and are not required for the portable
core tests. When present locally, they can be used with the commands above.

## Academic and Practical Manual

The [Spanish QSB manual](manual/README.md) and its [English edition](manual/en/README.md)
combine macOS and CLI workflows,
operations research fundamentals, original reproducible examples, result
interpretation, and solver limitations. It covers the implemented model families;
run `python3 manual/verify_examples.py` to check its examples and `make -C manual`
to build the Spanish PDF or `make -C manual english` for English.
Run `python3 manual/verify_translation.py` to check technical and structural parity.
The examples do not require proprietary legacy fixtures.

## Roadmap and Contributions

QSB is an open project and welcomes developers who want to help extend it.
Please review the [porting roadmap](docs/PORTING_ROADMAP.md) and contribute
new model families, solver capabilities, macOS workflows, tests, and
documentation as the project continues to grow. See [CONTRIBUTING.md](CONTRIBUTING.md)
for the clean-room rules and development workflow.
