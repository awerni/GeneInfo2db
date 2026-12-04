# Entrez Gene ID to Ensembl gene ID mapping from the DepMap release file Gene.csv
# (HGNC export used by DepMap to annotate its matrices).
#
# Only Entrez IDs with exactly one Ensembl gene are kept.
#
# Returns a data frame with the columns `geneid` (numeric) and `ensg`.
getDepmapGene2ENSG <- function() {
  gene2ensg <- getFileData("Gene") |>
    dplyr::filter(!is.na(entrez_id), !is.na(ensembl_gene_id), ensembl_gene_id != "") |>
    dplyr::transmute(geneid = as.numeric(entrez_id), ensg = ensembl_gene_id) |>
    dplyr::distinct()
  ambiguous <- gene2ensg |>
    dplyr::count(geneid) |>
    dplyr::filter(n > 1)
  if (nrow(ambiguous) > 0) logger::log_trace("Gene.csv: {nrow(ambiguous)} Entrez IDs with several Ensembl genes are ignored")
  gene2ensg |>
    dplyr::filter(!geneid %in% ambiguous$geneid)
}
