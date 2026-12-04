# https://doi.org/10.1016/j.cell.2018.03.035
createCelllineSigRAS <- function() {

  name_mapping <- getCelllineNameMapping()

  file <- "https://raw.githubusercontent.com/greenelab/pancancer/master/results/ccle_Ras_classifier_scores.tsv"
  data <- read_tsv(file) |>
    select(l = cell_line, score = weight) |>
    separate(col = l, c("celllinename", "cl2"), extra ="drop") |>
    select(-cl2)

  # source files use CCLE or other names: map them to celllinename
  data <- data |>
    dplyr::rename(name = celllinename) |>
    dplyr::inner_join(name_mapping, by = "name") |>
    dplyr::select(-name) |>
    unique()

  data2 <- data |>
    mutate(signature = "RAS")

  signature_db <- data.frame(
    signature   = "RAS",
    description = "RAS activation signature",
    unit        = "arbitrary units",
    hyperlink   = "https://doi.org/10.1016/j.celrep.2018.03.046"
  )

  list(public.genesignature = signature_db,
     cellline.cellline2genesignature = data2)
}
