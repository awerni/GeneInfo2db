#' @export
getFileDownload <- function(dfile) {
  
  if (grepl("@", dfile)) {
    dfile_part <- strsplit(dfile, "@")[[1]]
    
    de <- download_file_info |>
      dplyr::filter(data_file == dfile_part[1]) |>
      dplyr::filter(grepl(dfile_part[2], data_name)) |>
      as.list()
    
  } else {
    de <- download_file_info |>
      dplyr::filter(data_file == dfile) |>
      as.list()
  }

  if (length(de$data_file) == 0) stop("'", dfile, "' is not listed in download_file_info.")
  # local_file (optional column) allows a different path inside the local file cache,
  # e.g. manually downloaded files of a DepMap release: "26Q3/Model.csv"
  local_file <- if (!is.null(de$local_file) && !is.na(de$local_file)) de$local_file else de$data_file
  safeReadFile(de$url, useLocalFileRepo(local_file), read_fnc = guessingReadingFunction)
}
