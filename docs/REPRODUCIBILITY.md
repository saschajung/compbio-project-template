# Reproducibility statement

Fill this in at submission and copy the relevant parts into the Methods and the
repository README.

## Computing environment

- Image: `ghcr.io/saschajung/<project>@sha256:<digest>` (archived on Zenodo: `<DOI>`)
- Platform: `linux/amd64`
- R `<version>`, Bioconductor `<version>`, CRAN snapshot `<date>` (Posit Package Manager)
- Python `<version>` (uv.lock)
- Threads: 1 (OpenBLAS/OpenMP) for all reported results
- Reference machine for the reported results: `<machine>`

## Data

- Raw data: `<accessions>`
- Frozen intermediates (embeddings, clusters, labels): `<Zenodo DOI>`, checksums in `data/frozen/MD5SUMS`
- External resources and their versions: `<e.g. Ensembl 109, GO BP gene sets downloaded 2026-11-25>`

## How to rerun

```sh
git clone https://github.com/saschajung/<project>.git && cd <project>
# place the frozen files from Zenodo in data/frozen/
./run.sh
```

## What is reproduced, and how exactly

| Result | Reproduced from | Agreement |
|---|---|---|
| `<e.g. DE tables, GO results, figures 2-4>` | frozen files, same image | `<bit-identical / within 1e-14>` |
| `<e.g. clusters from raw data>` | raw data, same image, same platform | `<identical / ARI …>` |
| `<e.g. UMAP layout>` | raw data, other machine | `<differs; display only>` |

## Robustness

- Clusters across `<n>` seeds: median ARI `<…>` (range `<…>`)
- DE genes significant with every seed: `<n>` of `<n>`

## Known limits

- `<e.g. last-digit differences between CPU generations; GPU steps; online services>`
