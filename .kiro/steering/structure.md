---
inclusion: always
---
# Structure

```
R/                      package code, one function per file, named after the function
  getEnsembl*.R         Ensembl gene/transcript/exon/protein import (MySQL)
  getEntrez*.R          Entrez Gene, RefSeq and the Entrez-to-Ensembl mapping
  getCellline*.R        cell line importers (DepMap, Sanger, PRISM, ...)
  getTissue*.R          tissue importers (TCGA, GTEx via recount3)
  getGeneSet*.R, getMSigDB.R  gene sets
  createSig*.R          derived gene signatures
  mapDepmapGenesToEnsg.R, getDepmapGeneMatrixLong.R  helpers for DepMap omics matrices
  getFileData.R, getFileDownload.R, safeRead.R, localFileCache.R  download and cache layer
  writeDatabase.R       writes a named list of data frames to PostgreSQL
data-raw/
  source_info.R         builds data/*.rda (download list, Ensembl DBs, MSigDB files, versions). Not run on build.
  db_structure.R        builds data/db_schema.rda
  DB_structure/*.sql    PostgreSQL schema, views, indexes, stored procedures
data/                   package data objects (download_file_info, db_info, db_compara, gmt.files, ...)
inst/demo/              run scripts. execute_cl.R is the full import sequence.
man/                    roxygen-generated documentation
.kiro/steering/         project context for Kiro (product, tech, structure)
.kiro/specs/            spec-driven development (requirements, design, tasks per feature)
```

## Conventions
- Every top-level function goes into its own file `R/<functionName>.R`. Helper functions
  defined inside another function may stay there. (Some legacy files still hold several functions.)
- Importers return a **named list of data frames**. The names are `"<schema>.<table>"`
  (for example `cellline.processedrnaseq`), and `writeDatabase()` writes them.
- Column names in returned data frames are lower case and match the SQL schema in
  `data-raw/DB_structure/`.
- The cell line list and the gene table are read from the database at the start of an
  importer, and imported data is filtered to known `celllinename` and `ensg`/`enst`.
- Use `logger::log_trace()` and similar for progress, not `print`/`cat` (some legacy code still prints).
- Export functions with roxygen `#' @export` and update `NAMESPACE`.
- When a data source changes, update `data-raw/source_info.R`, regenerate `data/*.rda`,
  and update `README.md` and `inst/demo/execute_cl.R`.
