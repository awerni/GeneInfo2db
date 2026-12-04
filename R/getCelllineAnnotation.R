#' getCelllineAnnotation
#'
#' @importFrom dplyr na_if
#' @importFrom logger log_trace
#' @importFrom magrittr `|>`
#' 
#' @return a named list of data frames for cellline.cellline, cellline.alternative_celllinename,
#' public.similaritytype and cellline.similarity
#'
#' @export
getCelllineAnnotation <- function() {

  cell_model_passport <- safeReadFile(
      "https://cog.sanger.ac.uk/cmp/download/model_list_latest.csv.gz",
      read_fnc = readr::read_csv
    ) |>
    dplyr::filter(model_type == "Cell Line")

  cell_model_passport1 <- cell_model_passport |>
    dplyr::select(CCLEName = CCLE_ID, cell_model_passport2 = model_id) |>
    dplyr::filter(!is.na(CCLEName))

  cell_model_passport2 <- cell_model_passport |>
    dplyr::select(cell_model_passport = model_id, tumortype = cancer_type)

  # celllinename = DepMap CellLineName (unique, never empty). The CCLE name is kept
  # in cellline.ccle and is available through the view cellline.other_celllinename.
  sample_info <- getFileData("Model") |>
    dplyr::mutate(CCLEName = dplyr::na_if(CCLEName, ""),
                  celllinename = CellLineName)

  if (anyNA(sample_info$celllinename)) {
    logger::log_error("{sum(is.na(sample_info$celllinename))} models without CellLineName")
    stop("CellLineName in Model.csv should not contain NA!")
  }

  no <- table(sample_info$celllinename)
  no <- names(no[no > 1])
  if (length(no) > 0) logger::log_warn("{length(no)} duplicated CellLineName values are skipped: {paste(no, collapse = ', ')}")

  # mskcc.oncotree was removed from CRAN: reading the OncoTree API directly.
  # A few names occur with different main types: only the first one is kept.
  tumor_types <- jsonlite::fromJSON("https://oncotree.mskcc.org/api/tumorTypes") |>
    dplyr::transmute(oncotree_name = name, oncotree_main_type = mainType) |>
    dplyr::distinct(oncotree_name, .keep_all = TRUE)

  sample_info <- sample_info |> dplyr::filter(!celllinename %in% no)

  cl_anno <- sample_info |>
    dplyr::left_join(cell_model_passport1, by = "CCLEName") |>
    dplyr::left_join(tumor_types, by = c("OncotreePrimaryDisease" = "oncotree_name")) |>
    dplyr::mutate(species = "human",
                  gender = tolower(Sex),
                  organ = tolower(gsub("_", " ", na_if(OncotreeLineage, ""))),
                  tumortype = tolower(oncotree_main_type),
                  tissue_subtype = tolower(gsub("_", " ", na_if(OncotreePrimaryDisease, ""))),
                  histology_type = tolower(gsub("_", " ", na_if(OncotreeSubtype, ""))),
                  histology_subtype = NA,
                  #histology_subtype = tolower(gsub("_", " ", gsub("_cell", "-cell", na_if(LegacyMolecularSubtype, "")))),
                  tumortype = ifelse(histology_type == "small cell lung cancer", "small cell lung cancer", tumortype),
                  cell_model_passport = dplyr::coalesce(cell_model_passport2, na_if(SangerModelID, "")),
                  cellosaurus = na_if(RRID, ""),
                  growth_type = gsub("[32]d: ", "", tolower(na_if(GrowthPattern, ""))),
                  metastatic_site = tolower(gsub("_", " ", ifelse(PrimaryOrMetastasis == "Metastatic", SampleCollectionSite, NA))),
                  morphology = tolower(ifelse(organ == "fibroblast", organ, NA)),
                  organ = ifelse(grepl("fibroblast", organ), gsub("fibroblast, ", "", histology_type), organ),
                  tumortype = ifelse(grepl("(matched normal|immortalized)", histology_type), "normal", tumortype),
                  comment = dplyr::na_if(PublicComments, ""),
                  modeltype = tolower(ModelType),                 # "cell line" or "organoid"
                  engineered = !is.na(EngineeredModel) & EngineeredModel != "",
                  public = TRUE) |>
    dplyr::rename(ccle = CCLEName,
                  age_at_surgery = Age,
                  cosmicid = COSMICID,
                  depmap = ModelID) |>
    dplyr::select(celllinename, species, organ, tumortype, histology_type, histology_subtype,
                  growth_type, morphology, metastatic_site, cosmicid, gender, age_at_surgery, depmap,
                  cellosaurus, cell_model_passport, ccle, comment, modeltype, engineered, public)


  depmap_stripped <- sample_info |>
    dplyr::select(celllinename, alternative_celllinename = StrippedCellLineName) |>
    dplyr::mutate(source = "depmap_stripped_name")

  # old DepMap ModelIDs, unless they are the ModelID of another current model
  depmap_alias <- sample_info |>
    dplyr::select(celllinename, alternative_celllinename = ModelIDAlias) |>
    dplyr::filter(!is.na(alternative_celllinename)) |>
    tidyr::separate_rows(alternative_celllinename, sep = "[,; ]+") |>
    dplyr::filter(!alternative_celllinename %in% sample_info$ModelID) |>
    dplyr::mutate(source = "depmap_model_id_alias")

  # Sanger Cell Model Passports: matched by CCLE name, otherwise by Sanger model ID
  cmp2celllinename <- cell_model_passport |>
    dplyr::left_join(sample_info |> dplyr::filter(!is.na(CCLEName)) |>
                       dplyr::select(CCLE_ID = CCLEName, cl_ccle = celllinename), by = "CCLE_ID") |>
    dplyr::left_join(cl_anno |> dplyr::filter(!is.na(cell_model_passport)) |>
                       dplyr::select(model_id = cell_model_passport, cl_cmp = celllinename), by = "model_id") |>
    dplyr::mutate(celllinename = dplyr::coalesce(cl_ccle, cl_cmp)) |>
    dplyr::filter(!is.na(celllinename))

  sanger_name <- cmp2celllinename |>
    dplyr::select(celllinename, alternative_celllinename = model_name) |>
    dplyr::mutate(source = "Sanger")

  sanger_synonyms <- cmp2celllinename |>
    dplyr::select(celllinename, alternative_celllinename = synonyms) |>
    dplyr::filter(!is.na(alternative_celllinename)) |>
    tidyr::separate_rows(alternative_celllinename, sep = ";") |>
    dplyr::mutate(source = "Sanger")

  cl_alternative <- dplyr::bind_rows(depmap_stripped, depmap_alias, sanger_name, sanger_synonyms) |>
    dplyr::mutate(alternative_celllinename = trimws(alternative_celllinename)) |>
    dplyr::filter(!is.na(alternative_celllinename), alternative_celllinename != "",
                  alternative_celllinename != celllinename,
                  celllinename %in% cl_anno$celllinename) |>
    dplyr::group_by(celllinename, alternative_celllinename) |>
    dplyr::slice(1) |>
    dplyr::ungroup() |>
    dplyr::arrange(celllinename, alternative_celllinename)

  cl_dupl <- cl_alternative |>
    dplyr::group_by(alternative_celllinename) |>
    dplyr::summarise(n = n(), .groups = "drop") |>
    dplyr::filter(n > 1)

  cl_alternative2 <- cl_alternative |>
    dplyr::filter(!is.na(alternative_celllinename)) |>
    dplyr::filter(!alternative_celllinename %in% cl_dupl$alternative_celllinename)

  if(anyNA(cl_anno$celllinename)) {
    stop("celllinename in cl_anno cannot be NA!")
  }

  # ---- models derived from the same patient (DepMap PatientID) ----
  similarity <- getCelllineSimilarityPatient(
    sample_info |> dplyr::filter(celllinename %in% cl_anno$celllinename) |> dplyr::select(PatientID, celllinename)
  )
  # order matters: referenced tables are written first
  list(
    cellline.cellline = cl_anno,
    cellline.alternative_celllinename = cl_alternative2,
    public.similaritytype = similarity$similaritytype,
    cellline.similarity = similarity$similarity
  )
}

