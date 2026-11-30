# Helpers for DepMap omics matrices (release 26Q3 and later).
#
# These files have one row per sequencing and the columns
#   <row number>, SequencingID, ModelConditionID, ModelID, IsDefaultEntryForMC,
#   IsDefaultEntryForModel, <one column per gene>.
# Gene columns are named "SYMBOL (EntrezID)". Genes without an Entrez ID are
# named by their Ensembl ID ("ENSG00000002079"). Pseudo-autosomal copies on
# chromosome Y carry the suffix "_PAR_Y" and are ignored.

# Maps the column names of a DepMap omics matrix to Ensembl gene IDs.
#
# Returns a tibble with the columns `column` and `ensg`. Columns that can not be
# mapped are dropped. If several columns map to the same ensg, the first one is kept.
mapDepmapGenesToEnsg <- function(col_names) {
  entrez <- stringi::stri_match_first_regex(col_names, "\\((\\d+)\\)$")[, 2]
  res <- tibble::tibble(
    column = col_names,
    geneid = as.numeric(entrez),
    ensg_direct = ifelse(grepl("^ENSG[0-9]+$", col_names), col_names, NA_character_)
  )
  geneid <- res$geneid[!is.na(res$geneid)]
  ensg_entrez <- getEntrezGene2ENSG(geneid) |>
    dplyr::mutate(geneid = as.numeric(geneid)) |>
    dplyr::rename(ensg_entrez = ensg)
  res |>
    dplyr::left_join(ensg_entrez, by = "geneid") |>
    dplyr::mutate(ensg = dplyr::coalesce(ensg_direct, ensg_entrez)) |>
    dplyr::filter(!is.na(ensg)) |>
    dplyr::distinct(ensg, .keep_all = TRUE) |>
    dplyr::select(column, ensg)
}

# Converts a DepMap omics matrix (one row per sequencing, one column per gene)
# into a long table with the columns `id_col`, `ensg` and `value_name`.
#
# x          matrix as returned by getFileData()
# id_col     name of the column that identifies the rows to keep (e.g. "SequencingID")
# ids        values of id_col that should be kept
# ensg_keep  optional vector of ensg. Other genes are dropped.
getDepmapGeneMatrixLong <- function(x, id_col, ids, value_name, ensg_keep = NULL) {
  x <- x[x[[id_col]] %in% ids, , drop = FALSE]
  map <- mapDepmapGenesToEnsg(colnames(x))
  if (!is.null(ensg_keep)) map <- dplyr::filter(map, ensg %in% ensg_keep)
  logger::log_trace("{nrow(x)} rows and {nrow(map)} genes are kept from the DepMap matrix.")
  x <- x[, c(id_col, map$column)]
  colnames(x) <- c(id_col, map$ensg)
  tidyr::pivot_longer(x, !dplyr::all_of(id_col), names_to = "ensg", values_to = value_name)
}
