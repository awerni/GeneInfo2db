# Helpers for DepMap omics matrices (release 26Q3 and later).
#
# These files have one row per sequencing and the columns
#   <row number>, SequencingID, ModelConditionID, ModelID, IsDefaultEntryForMC,
#   IsDefaultEntryForModel, <one column per gene>.
# Gene columns are named "SYMBOL (EntrezID)". Genes without an Entrez ID are
# named by their Ensembl ID ("ENSG00000002079"). Pseudo-autosomal copies on
# chromosome Y carry the suffix "_PAR_Y" and are ignored.

# Maps the column names of a DepMap matrix to Ensembl gene IDs.
#
# Order of precedence:
#   1. plain "ENSG..." column names
#   2. Entrez ID via the DepMap release file Gene.csv (getDepmapGene2ENSG())
#   3. Entrez ID via the database mapping (getEntrezGene2ENSG()), for IDs not in Gene.csv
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

  gene_csv <- getDepmapGene2ENSG() |>
    dplyr::rename(ensg_gene_csv = ensg)
  res <- res |>
    dplyr::left_join(gene_csv, by = "geneid")

  missing_geneid <- unique(res$geneid[!is.na(res$geneid) & is.na(res$ensg_gene_csv)])
  ensg_db <- if (length(missing_geneid) > 0) {
    getEntrezGene2ENSG(missing_geneid) |>
      dplyr::transmute(geneid = as.numeric(geneid), ensg_db = ensg)
  } else {
    tibble::tibble(geneid = numeric(), ensg_db = character())
  }

  res <- res |>
    dplyr::left_join(ensg_db, by = "geneid") |>
    dplyr::mutate(ensg = dplyr::coalesce(ensg_direct, ensg_gene_csv, ensg_db))

  n_gene_cols <- sum(!is.na(res$ensg_direct) | !is.na(res$geneid))
  logger::log_trace(paste0(
    "DepMap gene columns: ", n_gene_cols, " | ENSG: ", sum(!is.na(res$ensg_direct)),
    " | Gene.csv: ", sum(is.na(res$ensg_direct) & !is.na(res$ensg_gene_csv)),
    " | database: ", sum(is.na(res$ensg_direct) & is.na(res$ensg_gene_csv) & !is.na(res$ensg_db)),
    " | not mapped: ", sum(!is.na(res$geneid) & is.na(res$ensg)),
    " | duplicated ensg: ", sum(duplicated(res$ensg[!is.na(res$ensg)]))
  ))

  res |>
    dplyr::filter(!is.na(ensg)) |>
    dplyr::distinct(ensg, .keep_all = TRUE) |>
    dplyr::select(column, ensg)
}
