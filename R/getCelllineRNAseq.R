#' @export
getCelllineRNAseq <- function(.splits = 20) {
  con <- getPostgresqlConnection()

  gene <- dplyr::tbl(con, "gene") |>
    dplyr::filter(species == "human") |>
    dplyr::collect()

  cellline <- dplyr::tbl(con, dbplyr::in_schema("cellline", "cellline"))  |>
    dplyr::filter(species == "human") |>
    dplyr::select(celllinename, depmap) |>
    dplyr::collect()

  RPostgres::dbDisconnect(con)

  # ------------------
  lab <- "Broad Institute"
  # one default rna profile per model condition. The matrices below are
  # indexed by SequencingID, rnaseqrunid is the ProfileID.
  model_condition <- getFileData("OmicsProfiles") |>
    dplyr::filter(DataType == "rna", IsDefaultEntryForMC == "Yes") |>
    dplyr::select(ProfileID, SequencingID, ModelConditionID) |>
    dplyr::left_join(
      getFileData("ModelCondition") |> dplyr::select(ModelConditionID, ModelID, FormulationID),
      by = dplyr::join_by(ModelConditionID)
    ) |>
    dplyr::inner_join(cellline, by = dplyr::join_by(ModelID == depmap))
  seq2profile <- stats::setNames(model_condition$ProfileID, model_condition$SequencingID)
  #  --------- load TPMs ---------------------
  expr_TPM_long <- getDepmapGeneMatrixLong(
    getFileData("OmicsExpressionTPMLogp1HumanAllGenes"),
    id_col = "SequencingID", ids = names(seq2profile),
    value_name = "log2tpm", ensg_keep = gene$ensg
  ) |>
    dplyr::mutate(rnaseqrunid = unname(seq2profile[SequencingID])) |>
    dplyr::select(rnaseqrunid, ensg, log2tpm)
  profile_ID <- unname(seq2profile)
  invisible(replicate(5, gc()))
  #  --------- load counts ---------------------
  expr_counts_long <- getDepmapGeneMatrixLong(
    getFileData("OmicsExpressionRawReadCountHumanAllGenes"),
    id_col = "SequencingID", ids = names(seq2profile),
    value_name = "counts", ensg_keep = gene$ensg
  ) |>
    dplyr::mutate(rnaseqrunid = unname(seq2profile[SequencingID]),
                  counts = as.integer(counts)) |>
    dplyr::select(rnaseqrunid, ensg, counts)
  invisible(replicate(5, gc()))
  # --------------------------------------------
  rnaseqrun <- model_condition |>
    dplyr::select(rnaseqrunid = ProfileID, celllinename, growthmedia = FormulationID) |>
    dplyr::mutate(publish = TRUE, canonical = TRUE, rnaseqgroupid = 1, laboratory = lab)

  total_mem <- grep("total memory", system("vmstat -s -S M", intern = TRUE), value = TRUE)
  total_mem <- as.numeric(gsub("M total memory", "",total_mem))

  if (total_mem < 32000) {
    file_n <- 1
    allSplits <- split(profile_ID, cut(1:length(profile_ID), .splits))

    for (n in allSplits) {

      freeMemory <- gsub(grep("free memory", system("vmstat -s -S M", intern = TRUE), value = TRUE), pattern = " |(free memory)", replacement = "")
      log_trace("getCelllineRNAseq - split {file_n} - Free memory: {freeMemory}")
      expr_counts_long_set <- expr_counts_long |> dplyr::filter(rnaseqrunid %in% n)
      expr_TPM_long_set <- expr_TPM_long |> dplyr::filter(rnaseqrunid %in% n)

      depmap_RNAseq_set <- expr_counts_long_set |>
        dplyr::inner_join(expr_TPM_long_set, by = c("ensg", "rnaseqrunid")) |>
        dplyr::filter(ensg %in% gene$ensg & rnaseqrunid %in% rnaseqrun$rnaseqrunid)

      write_rds(depmap_RNAseq_set, useLocalFileRepo(paste0("tmp-depmap_RNAseq_set", file_n, ".rds")))
      file_n <- file_n + 1
      rm(expr_counts_long_set)
      rm(expr_TPM_long_set)
      rm(depmap_RNAseq_set)
      invisible(gc())
    }

    rm(expr_counts_long)
    rm(expr_TPM_long)
    invisible(replicate(3, gc()))

    allFiles <- dir(useLocalFileRepo(""), pattern = "tmp-depmap_RNAseq_set[0-9]+.rds", full.names = TRUE)
    depmap_RNAseq <- map_dfr(allFiles, readRDS)

    unlink(allFiles)
  } else {
    depmap_RNAseq <- expr_counts_long |>
      dplyr::inner_join(expr_TPM_long, by = c("ensg", "rnaseqrunid")) |>
      dplyr::filter(ensg %in% gene$ensg & rnaseqrunid %in% rnaseqrun$rnaseqrunid)
  }

  rnaseqgroup <- data.frame(
    rnaseqgroupid = 1,
    rnaseqname = 'untreated CCLE cellline reference set',
    processingpipeline = 'RNA-seq CCLE'
  )

  c(
    getLaboratory(lab),
    list(cellline.rnaseqgroup = rnaseqgroup,
         cellline.rnaseqrun = rnaseqrun,
         cellline.processedrnaseq = depmap_RNAseq)
  )
}