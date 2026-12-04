#' @export
getCelllineMetMap <- function() {
  name_mapping <- getCelllineNameMapping()

  # -------------------------
  excel_file <- download_file_info |>
    dplyr::filter(data_file == "metmap.xlsx") |>
    as.list()

  readMetmapExcel <- function(filepath) {
    data <- data.frame()

    for (s in readxl::excel_sheets(filepath)) {
      data2 <- readxl::read_xlsx(filepath, sheet = s) |>
        dplyr::rename(celllinename = 1) |>
        dplyr::mutate(organ = gsub("(metp500\\.|5)", "", s))
      if (nrow(data) == 0) {
        data <- data2
      } else {
        data <- data |> dplyr::bind_rows(data2)
      }
    }
    data
  }

  data <- safeReadFile(excel_file$url, read_fnc = readMetmapExcel)

  # source files use CCLE or other names: map them to celllinename
  data <- data |>
    dplyr::rename(name = celllinename) |>
    dplyr::inner_join(name_mapping, by = "name") |>
    dplyr::select(-name)

  dataDB <- data |>
    dplyr::select(celllinename, organ, met_potential = mean, ci5percent = CI.05, ci95percent = CI.95, penetrance)

  list(cellline.metmap = dataDB)
}
