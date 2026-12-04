#' @export
getCelllineDrive <- function() {
  # DRIVE uses CCLE names: map them to celllinename
  name_mapping <- getCelllineNameMapping()

  # -------------------------

  gene_effect_long <- getFileData('gene_effect@drive') |>
    as.data.frame()

  # the Drive RNAi come in 2 different formats
  if (grepl("\\(.*\\)", gene_effect_long[1, 1])) {
    gene_effect_long2 <- gene_effect_long |>
      dplyr::rename(gene = 1) |>
      tidyr::pivot_longer(!gene, names_to = "celllinename", values_to = "d2")
  } else {
    gene_effect_long2 <- gene_effect_long |>
      tibble::rownames_to_column("celllinename") |>
      tidyr::pivot_longer(!celllinename, names_to = "gene", values_to = "d2")
  }

  gene_effect_long2 <- gene_effect_long2 |>
    dplyr::mutate(geneid = gsub(".* \\(", "(", gene)) |>
    dplyr::select(-gene) |>
    dplyr::mutate(geneid = gsub("(\\(|\\))", "", geneid)) |>
    dplyr::filter(!is.na(geneid) & !is.na(d2)) |>
    dplyr::mutate(geneid = lapply(str_split(geneid, "&"), as.integer)) |>
    tidyr::unnest(geneid)

  ensg <- getEntrezGene2ENSG(unique(gene_effect_long2$geneid))

  gene_effect_long2 <- gene_effect_long2 |>
    dplyr::inner_join(ensg, by = "geneid") |>
    dplyr::rename(name = celllinename) |>
    dplyr::inner_join(name_mapping, by = "name") |>
    dplyr::select(celllinename, ensg, d2) |>
    dplyr::mutate(depletionscreen = "Drive") |>
    dplyr::distinct(celllinename, ensg, .keep_all = TRUE)

  depletion_screen <- tibble::tribble(
    ~depletionscreen, ~depletionscreendescription,
    "Drive", "Novartis Drive siRNA Screen with Demeter2 score"
  )

  list(cellline.depletionscreen = depletion_screen,
       cellline.processeddepletionscore = gene_effect_long2)
}
