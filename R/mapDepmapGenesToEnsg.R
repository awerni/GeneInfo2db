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
