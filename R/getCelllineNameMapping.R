# Lookup table from any known cell line name to cellline.celllinename.
#
# Uses the view cellline.other_celllinename (alternative names, CCLE name, DepMap ID,
# Cell Model Passport ID, Cellosaurus ID) plus celllinename itself. Names that point to
# more than one cell line are dropped; an exact celllinename always wins.
#
# Returns a data frame with the columns `name` and `celllinename`.
getCelllineNameMapping <- function() {
  con <- getPostgresqlConnection()
  cellline <- dplyr::tbl(con, dbplyr::in_schema("cellline", "cellline")) |>
    dplyr::filter(species == "human") |>
    dplyr::select(celllinename) |>
    dplyr::collect()
  other <- dplyr::tbl(con, dbplyr::in_schema("cellline", "other_celllinename")) |>
    dplyr::select(celllinename, name = other_celllinename) |>
    dplyr::collect()
  RPostgres::dbDisconnect(con)
  # names of other cell lines never override an exact celllinename
  other <- other |>
    dplyr::filter(celllinename %in% cellline$celllinename, !name %in% cellline$celllinename) |>
    dplyr::distinct(name, celllinename)
  ambiguous <- other |>
    dplyr::count(name) |>
    dplyr::filter(n > 1)
  if (nrow(ambiguous) > 0) logger::log_trace("{nrow(ambiguous)} ambiguous cell line names are ignored")
  dplyr::bind_rows(
    cellline |> dplyr::mutate(name = celllinename),
    other |> dplyr::filter(!name %in% ambiguous$name)
  ) |>
    dplyr::select(name, celllinename)
}
