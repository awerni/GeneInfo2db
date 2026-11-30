#' @export
getCelllineCopynumber <- function() {
  con <- getPostgresqlConnection()

  gene <- dplyr::tbl(con, "gene") |>
    dplyr::filter(species == "human") |> 
    dplyr::collect()

  cellline <- dplyr::tbl(con, dbplyr::in_schema("cellline", "cellline"))  |>
    dplyr::filter(species == "human")  |> 
    dplyr::select(celllinename, depmap) |>
    dplyr::collect()

  RPostgres::dbDisconnect(con)

  # OmicsCNGeneWGS contains linear-scale relative copy number (diploid = 1) with
  # one row per sequencing. Only the default sequencing of each model is used.
  DepMap_gene_cn <- getFileData("OmicsCNGeneWGS") |>
    dplyr::filter(IsDefaultEntryForModel == "Yes")
  DepMap_gene_cn <- getDepmapGeneMatrixLong(
    DepMap_gene_cn,
    id_col = "ModelID", ids = cellline$depmap,
    value_name = "relativecopynumber", ensg_keep = gene$ensg
  ) |>
    dplyr::inner_join(cellline, by = c("ModelID" = "depmap")) |>
    dplyr::mutate(log2relativecopynumber = log2(relativecopynumber)) |>
    dplyr::select(celllinename, ensg, log2relativecopynumber) |>
    dplyr::distinct(celllinename, ensg, .keep_all = TRUE)
  av_cn <- DepMap_gene_cn |>
    dplyr::group_by(celllinename) |>
    dplyr::summarize(avg_cn = mean(2*2^log2relativecopynumber))
  print(summary(av_cn$avg_cn))

  list(
    cellline.processedcopynumber = DepMap_gene_cn
  )
}