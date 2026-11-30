---
inclusion: always
---
# Tech

## Stack
- R (>= 4.0, currently used with 4.6) package, using the native pipe `|>` and
  namespace-qualified calls (`dplyr::filter`) inside package functions.
- Main packages: dplyr, tidyr, tibble, readr, purrr, stringi/stringr, logger, jsonlite, httr, RCurl.
- Bioconductor: GSVA, TCGAbiolinks, recount, recount3.
- Target database is PostgreSQL through RPostgres/DBI. Ensembl is read from the public
  MySQL server `ensembldb.ensembl.org` (user `anonymous`) through RMariaDB.
- Database connection settings come from `getDBConfig()`/`setDBconfig()` and `.pgpass`.
  Never put credentials in code.

## Data download and local file cache
- `download_file_info` (built by `data-raw/source_info.R`, stored in `data/`) lists every
  source file with the columns `data_name`, `url`, `data_file` and an optional `local_file`.
- `getFileData("<data_file>")` reads a file through `getFileDownload()` → `safeReadFile()`.
  Files are cached under `getOption("geneinfo2db_local_filecache")`.
- `url = NA` marks a manually downloaded file. It is only read from the cache, never
  re-downloaded, and never deleted when it fails to read.
- Since DepMap 25Q2 the release files are not on figshare, and depmap.org blocks automated
  download (bot check). Download them by hand into `<cache>/26Q3/<File>.csv`.
  Do not scrape depmap.org or try to bypass the bot check.

## DepMap 26Q3 file conventions
- Omics matrices (expression, copy number) have one row per sequencing and the columns
  `<rownum>, SequencingID, ModelConditionID, ModelID, IsDefaultEntryForMC,
  IsDefaultEntryForModel`, then one column per gene.
- Gene columns are named `SYMBOL (EntrezID)`, or a plain `ENSG…` when there is no Entrez ID.
  Columns ending in `_PAR_Y` are ignored. Use `getDepmapGeneMatrixLong()`.
- CRISPR matrices have ModelID row names and `SYMBOL (EntrezID)` columns.
- RNA profiles: `OmicsProfiles` with `DataType == "rna"` and `IsDefaultEntryForMC == "Yes"`.
  `rnaseqrunid` is the ProfileID.

## MSigDB
- Gene sets are read from a manually downloaded copy of MSigDB (Entrez GMT files), not from
  the download cache. Current version: **v2026.2.Hs**, located at
  `~/Downloads/msigdb_v2026.2.Hs_files_to_download_locally/msigdb_v2026.2.Hs_GMTs/`.
- Set the folder with `options("msigdb_path" = ...)`, then call `getMSigDB("v2026.2.Hs")`.
- `gmt.files` (built in `data-raw/source_info.R`, stored in `data/gmt.files.rda`) lists the
  collections to load. The `$` in the file names is replaced by the version (for example
  `c2.cp.reactome.$.entrez.gmt`). It has 21 entries, including C9 (computational
  perturbation signatures, 62 gene sets derived from DepMap CRISPR and CCLE expression),
  which has been available since v2025.1.
- When a new MSigDB version comes out, check that every file in `gmt.files` exists in the
  new folder before importing.
- Entrez IDs are mapped to Ensembl through `normchromentrezgene2ensemblgene`. Gene sets
  are stored in `public.msigdb` as `ensg` arrays.

## Machines
- **kermit**: Windows 11 with WSL (development, 7 GB RAM, R 4.6). Home directory `/home/andreas` is local to WSL.
- **charlotte**: Fedora 43 server (import runs, PostgreSQL host, 15 GB RAM). Home directory is `/nas1/home/andreas`.
  R 4.5.3 (Fedora `R-core`) with Bioconductor 3.22. Packages are in `/nas1/R-libs/4.5`
  (`R_LIBS_USER=/nas1/R-libs/%v`, set in `~/.bash_profile`). Non-interactive ssh commands must
  use a login shell (`bash -lc`) to see it.
- Both share `/nas1/`, and the user `andreas` has uid 3029 on both. kermit can reach
  charlotte's home as `/nas1/home/andreas` and over `ssh charlotte`. charlotte has no access to kermit.
- `~` differs between the machines. On charlotte the default Cache
  `~/Downloads/geneinfo2db_local_filecache` is the NAS copy (with `26Q3/`); on kermit it is a
  different, local folder. Files needed by an import on charlotte must be under `/nas1/`.
- The repo is cloned twice: kermit `/home/andreas/git/GeneInfo2db` (development branches) and
  charlotte `/nas1/home/andreas/git/GeneInfo2db` (`master`). Move code to charlotte through
  GitHub (`origin`), not by copying files.

## Common commands
```bash
# load the package for development (all dependencies must be installed)
Rscript -e 'devtools::load_all(".")'
# regenerate data/*.rda after editing data-raw/source_info.R
Rscript data-raw/source_info.R
```
The full import (`inst/demo/execute_cl.R`) needs a lot of RAM: the expression matrices
alone exceed 7 GB. For development, test parsers on truncated copies of the files
(for example the first 40 rows) in a separate cache directory, with the database
functions stubbed out.

## Constraints
- There is no automated test suite yet (no `tests/` directory).
- Do not modify or delete files in the user's local file cache without asking.
