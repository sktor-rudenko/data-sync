# data-sync

A small shell tool for pulling dataset snapshots over rsync while keeping a
checksum manifest beside every tree. The manifest is written after each
successful transfer, and the next run refuses to sync a local tree that no
longer matches its recorded hashes.

## Quick start

    cp config/datasets.toml ~/.config/data-sync.toml
    bin/data-sync --config ~/.config/data-sync.toml --list
    bin/data-sync --config ~/.config/data-sync.toml --dry-run imagenet-mini
    bin/data-sync --config ~/.config/data-sync.toml imagenet-mini

## Options

| Flag | Argument | Effect |
| --- | --- | --- |
| `-c`, `--config` | path | TOML file to read; defaults to `config/datasets.toml` beside the script |
| `-l`, `--list` | none | print the configured dataset names, one per line |
| `-n`, `--dry-run` | none | print the rsync command line without executing it |
| `--check` | none | verify manifests only, no transfer |
| `--manifest` | path | override the manifest path for the selected datasets |
| `-h`, `--help` | none | usage summary |
| `-V`, `--version` | none | print the version string |

## Exit codes

| Code | Meaning |
| --- | --- |
| 0 | all requested datasets finished cleanly |
| 2 | usage error, unknown flag, or missing flag value |
| 3 | local checksums differ from the manifest |
| 4 | dataset path or manifest could not be found |
| 1 | rsync or manifest write failed |

## Sample session

    $ bin/data-sync --check imagenet-mini
    data-sync: dataset imagenet-mini checksums match
    $ bin/data-sync --dry-run imagenet-mini
    rsync -a --delete --partial --exclude *.tmp --dry-run mirror.local:/srv/datasets/imagenet-mini datasets/imagenet-mini/

## Configuration notes

Every `[dataset.<name>]` table accepts `path`, `remote`, `checksum_manifest`,
`verify`, `retention` and `exclude`. Missing keys fall back to the
`[defaults]` table, and an absent `remote` is treated as a configuration
error rather than a silent local copy.

## Limitations

A local tree that drifted from its manifest is refused rather than repaired;
clear the manifest deliberately when the drift is intentional. `retention` is
read but not yet enforced, so manifest files are kept until removed by hand.

## Tests

    bash tests/run-tests.sh

The suite builds temporary trees under `mktemp -d`, exercises the manifest
round trip, and checks the CLI list, version and verify paths. It needs
`sha256sum` and `bash` 4.2 or newer; rsync is not required.
