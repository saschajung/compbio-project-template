# data/

| Folder | Content | In git |
|---|---|---|
| `raw/` | Inputs downloaded by `scripts/download.sh`. Read-only: never edit by hand. | only `SHA256SUMS` |
| `resources/` | Snapshots of external resources (ID maps, gene sets), named with source and date or version, e.g. `GO_BP_2026-11-25.gmt`, `cellcycle_ensembl109.csv`. Small files: commit them. | yes |
| `frozen/` | Outputs of stages with random steps, written by `./run.sh process`. Archived on Zenodo. | only `MD5SUMS` |

Code reads inputs only from these folders, never from `~/Downloads` or other
places outside the project.
