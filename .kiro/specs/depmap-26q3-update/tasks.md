# Tasks: DepMap 26Q3, Ensembl 104 and MSigDB v2026.2 update

- [x] 1. Download layer for manually downloaded files
  - [x] 1.1 `safeDownloadFile()`: use the local file when `url` is NA or empty, otherwise stop with the path
  - [x] 1.2 `safeReadFile()`: keep Manual files that fail to parse
  - [x] 1.3 `getFileDownload()`: optional `local_file` column, error for unknown `data_file`
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5_

- [x] 2. DepMap 26Q3 source list
  - [x] 2.1 Replace the figshare lookup in `data-raw/source_info.R` with the 11 Manual files in `26Q3/`
  - [x] 2.2 Set `DEPMAP_VERSION` to `26q3` and regenerate `download_file_info.rda` and `file_version.rda`
  - [x] 2.3 Move the stale 24Q2 files in the Cache to `old_24Q2/`
  - _Requirements: 1.6_

- [x] 3. DepMap matrix helpers `R/mapDepmapGenesToEnsg.R` and `R/getDepmapGeneMatrixLong.R`
  - _Requirements: 6.1, 6.4_

- [x] 4. Adapt the DepMap importers
  - [x] 4.1 RNAseq: profiles from `OmicsProfiles`, TPM and raw read counts
  - [x] 4.2 Copy number from `OmicsCNGeneWGS` (default profile per model, linear scale)
  - [x] 4.3 Mutations: filter the default profile per model
  - [x] 4.4 Check CRISPR and the Achilles gene sets against 26Q3 (no code change needed)
  - _Requirements: 2.1–2.5, 3.1–3.4_

- [x] 5. Replace `mskcc.oncotree` with the OncoTree API and remove it from `DESCRIPTION`
  - _Requirements: 4.1–4.4_

- [x] 5a. Model type, engineered flag and patient similarity
  - [x] 5a.1 Add `MODELTYPE` (text) and `ENGINEERED` (bool) to `CELLLINE` in `celllineDB.sql`, regenerate `db_schema.rda`
  - [x] 5a.2 Fill both columns in `getCelllineAnnotation()`
  - [x] 5a.3 `R/getCelllineSimilarityPatient.R`: "from same patient" groups in `cellline.similarity` (197 patients, 436 models)
  - [x] 5a.4 Remove the CCLE 2018 annotation file (names covered by `Model.CellLineName`)
  - [ ] 5a.5 Add the two columns to the existing `bioinfo_26Q3.hg38` (`ALTER TABLE`, table still empty)
  - [ ] 5a.6 Check whether CLIFF needs the new columns or the similarity groups
  - _Requirements: 4a.1–4a.5_

- [ ] 5c. CellLineName as celllinename
  - [x] 5c.1 `getCelllineAnnotation()`: celllinename = CellLineName, ccle = CCLEName, new alternative name sources
  - [x] 5c.2 View `cellline.other_celllinename` with `source` column; `R/getCelllineNameMapping.R`
  - [x] 5c.3 Name-based importers via the mapping: DRIVE (395/397), MSI, MetMap (484/488), RAS signature (736/737)
  - [x] 5c.4 `alternative_celllinenames.sql`: lookups via `ccle`
  - [x] 5c.5 Convert `bioinfo_26Q3.hg38` (rnaseqrun/dnaseqrun renamed, RNAseq and MSI kept), re-import the
    annotation, restore the two foreign keys
  - [ ] 5c.6 Check CLIFF with names containing spaces, `/`, `#`, `;`, `,` and brackets
  - _Requirements: 4b.1–4b.6_

- [ ] 5b. Unused annotation fields (decide)
  - [ ] 5b.1 Bug: `tissue_subtype` is computed but missing in the final `select()` (empty in 24Q2)
  - [ ] 5b.2 Fill `atcc_no`, `dsmz_no`, `ecacc_no`, `jcrb_no`, `riken_no`, `kclb_no` from `CatalogNumber` + `SourceType`
  - [ ] 5b.3 Fill `stage` from `Stage` and `ploidy` (Sanger list or `OmicsGlobalSignatures`)
  - [ ] 5b.4 Optional: `ModelIDAlias` (old ACH IDs) as alternative names

- [x] 6. Switch to Ensembl 104
  - [x] 6.1 Update `db_info` and `db_compara`, and regenerate `db_info.rda` and `db_compara.rda`
  - [x] 6.2 Run the gene, transcript and Entrez queries against the 104 databases
  - _Requirements: 5.1, 5.2_

- [x] 7. MSigDB v2026.2 with C9
  - [x] 7.1 Add `c9.all` to `gmt.files` and regenerate `gmt.files.rda`
  - [x] 7.2 Update the MSigDB path and version in `inst/demo/execute_cl.R`
  - _Requirements: 7.1, 7.2_

- [x] 8. Offline parser test on truncated 26Q3 files with the database stubbed out
  - _Requirements: 2, 3_

- [ ] 9. Gene ID mapping from DepMap `Gene.csv`
  - [x] 9.1 Download `Gene.csv` (26Q3) into `<cache>/26Q3/`
  - [x] 9.2 Columns `entrez_id`, `ensembl_gene_id`; `Gene` added to the 26Q3 list in `source_info.R`
  - [x] 9.3 `R/getDepmapGene2ENSG.R`; `mapDepmapGenesToEnsg()`: ENSG → Gene.csv → database
  - [x] 9.4 `getCellline_CRISPR_screen_chronos()` uses `getDepmapGeneMatrixLong()` (Avana and Sanger)
  - [x] 9.5 Log the number of columns per mapping path, unmapped and duplicated
  - [x] 9.6 Test: all Entrez columns mapped (expression 41,493, copy number 18,778, CRISPR 18,434);
    CRISPR 18,429 genes in Ensembl 104 (before 18,390)
  - [ ] 9.7 RNAseq in `bioinfo_26Q3.hg38`: delete 36 moved genes, add 16,850 genes
    (`~/tmp/rnaseq_ensg_delete.csv`, `~/tmp/rnaseq_ensg_add.csv`); 43,791 → 60,605 genes per run
  - _Requirements: 6.1–6.6_

- [ ] 10. Documentation
  - [x] 10.1 README: DepMap 26Q3 and the manual download list
  - [ ] 10.2 README: Ensembl 104 (mouse GRCm39) and MSigDB v2026.2
  - [x] 10.3 Cache path on charlotte: the default `~/Downloads/geneinfo2db_local_filecache` resolves to
    `/nas1/home/andreas/Downloads/geneinfo2db_local_filecache` (checked over ssh), so no change is needed
  - [ ] 10.4 Copy MSigDB v2026.2 to `/nas1/home/andreas/Downloads/` (it currently exists only on kermit's
    local `~/Downloads`, which charlotte cannot see)
  - _Requirements: 8.1–8.3_

- [ ] 11. Decision: mouse on GRCm39 (Ensembl 104) or GRCm38 (Ensembl 102)
  - _Requirements: 5.1_

- [ ] 12. Full import on charlotte into `bioinfo_26Q3.hg38`
  - [ ] 12.0 Bring the code to charlotte: commit and push the branch on kermit, then check it out in
    charlotte's clone (which is on `master` with its own uncommitted `data/*.rda` changes)
  - [ ] 12.0a Check RAM: charlotte has 15 GB. The RNAseq import takes the split path (< 32 GB); watch the
    peak memory of reading the 939 MB TPM matrix
  - [ ] 12.1 Create the schemas and run `inst/demo/execute_cl.R`
  - [ ] 12.2 Compare row counts with the 24Q4 database (`inst/demo/compare-db.R`)
  - [ ] 12.3 Check the cell lines without an OncoTree main type (7 primary diseases, mainly "Non-Cancerous")
  - _Requirements: 2–7_

- [ ]* 13. Optional: package-qualify `write_rds` and `map_dfr` in `getCelllineRNAseq()` (split path fails without tidyverse attached)

- [ ]* 14. Optional: testthat tests for the matrix helper and the download layer using small fixture files

- [ ] 14a. Bug: DRIVE and Sanger both use `data_file = "gene_effect"`, so they share one cache file

- [ ] 15. Commit the changes (after review by the maintainer)
