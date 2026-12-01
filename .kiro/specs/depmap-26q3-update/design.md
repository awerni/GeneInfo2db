# Design: DepMap 26Q3, Ensembl 104 and MSigDB v2026.2 update

## Overview

The import pipeline stays the same: an importer reads source files through `getFileData()`,
maps identifiers to Ensembl, filters to known cell lines and genes, and returns a named
list of data frames for `writeDatabase()`. The changes are in the download layer (manual
files), the DepMap parsers (new file layout), the Ensembl release, and the gene ID mapping.

## Download layer

```
getFileData(dfile)
  └─ getFileDownload(dfile)          download_file_info: data_name, url, data_file, local_file
       └─ safeReadFile(url, <cache>/<local_file or data_file>)
            └─ safeDownloadFile()    url = NA → use the local file or stop
```

- `download_file_info` gains an optional `local_file` column. Only DepMap 26Q3 entries
  set it (`26Q3/<data_file>.csv`). Other sources are unchanged.
- `safeDownloadFile()`: with an empty or NA URL it skips the remote size check. It returns
  the local file, or stops with the expected path.
- `safeReadFile()`: a Manual file that fails to parse is kept (normal files are deleted
  and downloaded again).

## DepMap 26Q3 files

| data_file | Used by | Layout |
|---|---|---|
| Model, ModelCondition, OmicsProfiles | annotation, RNAseq | tables |
| OmicsExpressionTPMLogp1HumanAllGenes | RNAseq | sequencing × gene matrix with 6 leading ID columns |
| OmicsExpressionRawReadCountHumanAllGenes | RNAseq | same |
| OmicsCNGeneWGS | copy number | same, linear relative CN |
| OmicsSomaticMutations | mutations | long table with SequencingID/ModelID and default flags |
| CRISPRGeneEffect, CRISPRGeneDependency | Avana CRISPR | ModelID × gene |
| AchillesCommonEssentialControls, AchillesNonessentialControls | gene sets | one column `Gene` |
| Gene (planned) | gene ID mapping | HGNC export (columns still to check) |

## Matrix helpers (`R/mapDepmapGenesToEnsg.R`, `R/getDepmapGeneMatrixLong.R`)

- `mapDepmapGenesToEnsg(col_names)` → tibble(`column`, `ensg`): plain `ENSG…` columns map
  directly; `SYMBOL (EntrezID)` columns go through `getEntrezGene2ENSG()`. Duplicate `ensg` keep
  the first column. Unmapped columns and the ID columns are dropped.
- `getDepmapGeneMatrixLong(x, id_col, ids, value_name, ensg_keep)` filters rows to `ids`,
  maps and filters genes, and pivots to long format (`id_col`, `ensg`, `value_name`).

### Planned change for Requirement 6

`mapDepmapGenesToEnsg()` gets an Entrez-to-Ensembl table built from `Gene.csv`
(`getDepmapGene2ENSG()`), keeping only Entrez IDs with exactly one Ensembl gene. Order of
precedence: plain ENSG → Gene.csv → database mapping. CRISPR (`getCellline_CRISPR_screen_chronos`)
switches from `separate_gene()` + `getEntrezGene2ENSG()` to the same mapping. Gene.csv
`ensembl_gene_id` values that are not in `public.gene` are dropped by the existing `ensg_keep` filter.

## Importers

- **RNAseq** (`getCelllineRNAseq`): RNA profiles from `OmicsProfiles` + `ModelCondition`.
  The matrices are indexed by SequencingID and mapped to ProfileID. The split/merge logic for
  machines with less than 32 GB RAM is unchanged.
- **Copy number** (`getCelllineCopynumber`): default sequencing per model; `log2(CN)` because
  26Q3 is linear-scale (24Q2 was `log2(CN + 1)`, and the old formula equals `log2(CN)` too).
- **Mutations** (`getCelllineMutation`): filter `IsDefaultEntryForModel == "Yes"`, otherwise unchanged.
- **Annotation** (`getCelllineAnnotation`): OncoTree via `jsonlite::fromJSON()` on the API.

## Ensembl 104

`db_info` and `db_compara` in `source_info.R`. The existing SQL runs unchanged on 104 (checked
against the public server). Coverage of 26Q3 identifiers:

| | Ensembl 95 | Ensembl 104 |
|---|---|---|
| expression ENSG-only columns | 16,986 / 19,112 | 19,112 / 19,112 |
| mutation ENST | 19,546 / 20,914 | 20,265 / 20,914 |

Consequences: mouse moves to GRCm39. Tissue genes retired since Gencode v26 (recount3) are
dropped by `filterRNAseqForImport()`. The whole database must be rebuilt.

## MSigDB

`gmt.files` gains `c9.all.$.entrez.gmt`. `public.msigdb.collection` is free text, so no schema change is needed.

## Error handling

- Missing Manual file: stop with the path (Requirement 1.2).
- Unknown `data_file`: stop with the name (Requirement 1.5).
- Gene columns that cannot be mapped are dropped and counted in the log (Requirement 6.6).

## Testing strategy

There is no test suite yet. The verification used so far:
- Truncated copies of the 26Q3 files (header + 40 rows) in `/tmp/gi2db_testcache/26Q3/`.
- The importers run with database access stubbed out (`testthat::with_mocked_bindings`), and the
  checks cover row and gene counts, ID uniqueness, integer counts and value ranges.
- The full import runs on a large machine (charlotte) into `bioinfo_26Q3.hg38`. The result is
  compared with the 24Q4 database through `inst/demo/compare-db.R`.
