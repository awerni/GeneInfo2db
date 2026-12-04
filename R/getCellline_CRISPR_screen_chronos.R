# Chronos gene effect and dependency probability of a CRISPR screen
# (DepMap Avana or Sanger Project Score, ModelID rows and "SYMBOL (EntrezID)" columns).
#
# Gene columns are mapped to Ensembl with mapDepmapGenesToEnsg() (Gene.csv first,
# database mapping as fallback).
getCellline_CRISPR_screen_chronos <- function(
  screen_name,
  screen_desc,
  file_effect,
  file_dependency
) {

  con <- getPostgresqlConnection()

  cellline <- dplyr::tbl(con, dbplyr::in_schema("cellline", "cellline"))  |>
    dplyr::filter(species == "human") |>
    dplyr::select(celllinename, depmap) |>
    dplyr::collect()

  gene <- dplyr::tbl(con, "gene") |>
    dplyr::filter(species == "human") |>
    dplyr::select(ensg) |>
    dplyr::collect()

  RPostgres::dbDisconnect(con)

  # ModelID rows: either matrix row names or the first column
  readChronosMatrix <- function(dfile) {
    x <- getFileData(dfile)
    if ("matrix" %in% class(x)) {
      x |>
        as.data.frame() |>
        tibble::rownames_to_column("depmap")
    } else {
      x |>
        dplyr::rename(depmap = 1)
    }
  }

  gene_effect_long <- getDepmapGeneMatrixLong(
    readChronosMatrix(file_effect),
    id_col = "depmap", ids = cellline$depmap,
    value_name = "chronos", ensg_keep = gene$ensg
  )
  invisible(gc())

  gene_dependency_long <- getDepmapGeneMatrixLong(
    readChronosMatrix(file_dependency),
    id_col = "depmap", ids = cellline$depmap,
    value_name = "chronos_prob", ensg_keep = gene$ensg
  ) |>
    dplyr::mutate(chronos_prob = ifelse(chronos_prob < 1e-45, 0, chronos_prob))
  invisible(gc())

  gene_effect_long <- gene_effect_long |>
    dplyr::inner_join(gene_dependency_long, by = c("depmap", "ensg")) |>
    dplyr::inner_join(cellline, by = "depmap") |>
    dplyr::select(celllinename, ensg, chronos, chronos_prob) |>
    dplyr::mutate(depletionscreen = screen_name) |>
    dplyr::distinct(celllinename, ensg, .keep_all = TRUE)

  depletion_screen <- tibble::tribble(
    ~depletionscreen, ~depletionscreendescription,
    screen_name, screen_desc
  )

  list(cellline.depletionscreen = depletion_screen,
       cellline.processeddepletionscore = gene_effect_long)

}
