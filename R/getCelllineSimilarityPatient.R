# models: data frame with the columns PatientID and celllinename.
#
# Groups cell lines derived from the same patient (DepMap PatientID) into
# cellline.similarity with similaritytype "from same patient". Each group gets
# its own similarityid, starting after the highest id already in the database.
#
# Returns a list of two data frames:
#   similaritytype  rows for public.similaritytype (0 rows if the type already exists)
#   similarity      rows for cellline.similarity
getCelllineSimilarityPatient <- function(models) {
  sim_type <- "from same patient"
  con <- getPostgresqlConnection()
  known_types <- DBI::dbGetQuery(con, "SELECT similaritytype FROM public.similaritytype")$similaritytype
  max_id <- DBI::dbGetQuery(con, "SELECT coalesce(max(similarityid), 0) AS m FROM cellline.similarity")$m
  RPostgres::dbDisconnect(con)
  groups <- models |>
    dplyr::filter(!is.na(PatientID)) |>
    dplyr::distinct(PatientID, celllinename) |>
    dplyr::group_by(PatientID) |>
    dplyr::filter(dplyr::n() > 1) |>
    dplyr::ungroup() |>
    dplyr::arrange(PatientID, celllinename)
  similarity <- groups |>
    dplyr::mutate(similarityid = as.integer(max_id) + dplyr::cur_group_id(), .by = PatientID) |>
    dplyr::transmute(similarityid, celllinename, similaritytype = sim_type,
                     source = "DepMap Model PatientID", comment = PatientID)
  logger::log_trace("{dplyr::n_distinct(similarity$similarityid)} patients with {nrow(similarity)} cell lines")
  similaritytype <- data.frame(
    similaritytype = sim_type,
    similaritydescription = "models derived from the same patient"
  ) |>
    dplyr::filter(!similaritytype %in% known_types)
  list(similaritytype = similaritytype, similarity = similarity)
}
