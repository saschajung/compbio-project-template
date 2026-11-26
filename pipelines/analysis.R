# Stage 2: deterministic analyses on the frozen processed data: ./run.sh
# Never recomputes the random stages; checks the frozen files' checksums first.

library(targets)
tar_source("R")
set_rng()
tar_option_set(seed = read_params()$seed, packages = c("Seurat", "SeuratObject"))

list(
  tar_target(params_file, "config/params.yaml", format = "file"),
  tar_target(params, read_params(params_file)),

  # Always re-check the frozen files against data/frozen/MD5SUMS.
  tar_target(frozen_files, check_frozen(), format = "file", cue = tar_cue(mode = "always")),
  tar_target(annotated, read_frozen(frozen_files, "example_annotated.rds")),

  tar_target(de, pseudobulk_de(annotated, group_col = params$de_group, compare = params$de_compare,
                               n_reps = params$de_pseudo_reps, seed = params$de_seed,
                               min_logfc = params$de_min_logfc, max_fdr = params$de_max_fdr)),
  tar_target(de_table, write_table(de, "results/de_groups.csv"), format = "file"),
  tar_target(fig_umap, plot_umap(annotated, "results/fig_umap.png", seed = params$repel_seed),
             format = "file"),

  # Level 3: do the conclusions survive other seeds?
  tar_target(robust_clusters, seed_sweep_clusters(annotated, params$sweep_seeds, params$resolution)),
  tar_target(robust_de, seed_sweep_de(annotated, params$sweep_seeds,
                                      group_col = params$de_group, compare = params$de_compare,
                                      n_reps = params$de_pseudo_reps, min_logfc = params$de_min_logfc,
                                      max_fdr = params$de_max_fdr)),
  tar_target(robustness, write_robustness(robust_clusters, robust_de, "results/robustness.txt"),
             format = "file"),

  # Last: where all of this came from.
  tar_target(provenance, write_provenance(de_table, fig_umap, robustness), format = "file")
)
