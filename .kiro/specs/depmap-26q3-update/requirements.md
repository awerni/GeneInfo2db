# Requirements: DepMap 26Q3, Ensembl 104 and MSigDB v2026.2 update

## Introduction

This update moves GeneInfo2db from DepMap 24Q4 (figshare), Ensembl 95 and MSigDB v2023.2
to DepMap Public 26Q3, Ensembl 104 and MSigDB v2026.2. DepMap releases after 24Q4 are
not on figshare, and depmap.org blocks automated downloads, so the DepMap files are
downloaded by hand into the local file cache. DepMap 26Q3 is based on Gencode v38, and
Ensembl 104 matches it, so Ensembl stays the primary annotation of the database.

Out of scope (postponed): transcript-level RNAseq (`cellline.processedrnaseqtranscript`).

## Glossary
- **Cache**: the local file cache, `getOption("geneinfo2db_local_filecache")`.
- **Manual file**: an entry in `download_file_info` with `url = NA`.
- **Default profile**: the row with `IsDefaultEntryForMC == "Yes"` (per model condition)
  or `IsDefaultEntryForModel == "Yes"` (per model) in DepMap 26Q3 files.

## Requirement 1: Manually downloaded source files

**User Story:** As the maintainer, I want to import DepMap files that I downloaded by hand,
so that the import works although depmap.org blocks automated downloads.

### Acceptance Criteria
1. WHEN a file in `download_file_info` has `url = NA` and exists in the Cache
   THE SYSTEM SHALL read it from the Cache without a network request.
2. WHEN a file has `url = NA` and does not exist in the Cache
   THE SYSTEM SHALL stop with an error that names the expected file path.
3. WHEN a Manual file cannot be parsed
   THE SYSTEM SHALL keep the file and stop with an error.
4. WHEN an entry has a `local_file` value
   THE SYSTEM SHALL read the file from that path relative to the Cache, otherwise from `data_file`.
5. WHEN `getFileData()` is called with a name that is not in `download_file_info`
   THE SYSTEM SHALL stop with an error that names the missing entry.
6. THE SYSTEM SHALL list the DepMap 26Q3 files in `data-raw/source_info.R` as Manual files
   in the Cache subdirectory `26Q3/`, and record the version `26q3` in `file_version`.

## Requirement 2: Cell line RNAseq from DepMap 26Q3

**User Story:** As a CLIFF user, I want gene expression for the 26Q3 cell lines with
integer read counts, so that I can run differential expression analyses.

### Acceptance Criteria
1. THE SYSTEM SHALL select one RNA profile per model condition from `OmicsProfiles`
   (`DataType == "rna"`, `IsDefaultEntryForMC == "Yes"`) and use the ProfileID as `rnaseqrunid`.
2. THE SYSTEM SHALL read log2 TPM from `OmicsExpressionTPMLogp1HumanAllGenes`.
3. THE SYSTEM SHALL read counts from `OmicsExpressionRawReadCountHumanAllGenes` (STAR raw counts)
   and store them as integers.
4. THE SYSTEM SHALL map gene columns to `ensg` as defined in Requirement 6 and keep only
   genes present in `public.gene`.
5. THE SYSTEM SHALL keep only cell lines present in `cellline.cellline` (`depmap == ModelID`).

## Requirement 3: Copy number, mutations and CRISPR from DepMap 26Q3

**User Story:** As a CLIFF user, I want copy number, mutation and CRISPR data from 26Q3.

### Acceptance Criteria
1. THE SYSTEM SHALL read copy number from `OmicsCNGeneWGS`, using the Default profile per model,
   and store `log2relativecopynumber = log2(relative copy number)`.
2. THE SYSTEM SHALL read mutations from `OmicsSomaticMutations`, using only rows of the
   Default profile per model, and aggregate them per cell line and `enst`.
3. THE SYSTEM SHALL read CRISPR gene effect and dependency from `CRISPRGeneEffect` and
   `CRISPRGeneDependency`.
4. THE SYSTEM SHALL read the essential and non-essential gene sets from
   `AchillesCommonEssentialControls` and `AchillesNonessentialControls`.

## Requirement 4: Cell line annotation without mskcc.oncotree

**User Story:** As the maintainer, I want the annotation import to work without the
`mskcc.oncotree` package, which was removed from CRAN.

### Acceptance Criteria
1. THE SYSTEM SHALL read OncoTree tumor types from `https://oncotree.mskcc.org/api/tumorTypes`.
2. WHEN an OncoTree name occurs more than once THE SYSTEM SHALL keep the first main type.
3. THE SYSTEM SHALL NOT depend on `mskcc.oncotree` (removed from `DESCRIPTION`).
4. THE SYSTEM SHALL read `Model.csv` from 26Q3, including the removed `LegacyMolecularSubtype`
   column (`histology_subtype` is NA).

## Requirement 4a: Model type, engineered models and models from the same patient

**User Story:** As a CLIFF user, I want to tell organoids and engineered models apart from
ordinary cell lines, and to find models derived from the same patient.

### Acceptance Criteria
1. THE SYSTEM SHALL store `Model.ModelType` in lower case in `cellline.cellline.modeltype`
   ("cell line" or "organoid").
2. THE SYSTEM SHALL set `cellline.cellline.engineered` to TRUE WHEN `Model.EngineeredModel`
   is not empty, otherwise FALSE.
3. WHEN two or more imported models share a `Model.PatientID` THE SYSTEM SHALL store them as one
   group in `cellline.similarity` with `similaritytype = "from same patient"`,
   `source = "DepMap Model PatientID"` and the PatientID as `comment`.
4. THE SYSTEM SHALL number new similarity groups after the highest `similarityid` already in
   `cellline.similarity`.
5. WHEN `public.similaritytype` has no "from same patient" entry THE SYSTEM SHALL add it.

## Requirement 4b: DepMap CellLineName as cell line name

**User Story:** As a CLIFF user, I want readable and consistent cell line names, also for models
that have no CCLE name.

### Acceptance Criteria
1. THE SYSTEM SHALL use `Model.CellLineName` as `cellline.cellline.celllinename`.
2. THE SYSTEM SHALL store `Model.CCLEName` in `cellline.cellline.ccle`.
3. THE SYSTEM SHALL store `StrippedCellLineName`, `ModelIDAlias` and the Sanger Cell Model Passport
   names and synonyms in `cellline.alternative_celllinename`, without names equal to the cell line's own name.
4. THE view `cellline.other_celllinename` SHALL list all names of a cell line with their source.
5. WHEN an importer matches source data by name THE SYSTEM SHALL map the names through
   `getCelllineNameMapping()`, where an exact `celllinename` wins and ambiguous names are dropped.
6. THE hand-curated names in `alternative_celllinenames.sql` SHALL be looked up via `cellline.ccle`.

## Requirement 5: Ensembl 104 annotation

**User Story:** As the maintainer, I want the Ensembl release to match the DepMap Gencode
version, so that DepMap genes and transcripts are not lost at import.

### Acceptance Criteria
1. THE SYSTEM SHALL load genes, transcripts and exons from `homo_sapiens_core_104_38`,
   `mus_musculus_core_104_39` and `rattus_norvegicus_core_104_6`, and use `ensembl_compara_104`.
2. THE SYSTEM SHALL build the Entrez-to-Ensembl mapping from the same Ensembl release.

## Requirement 6: Gene identifier mapping from DepMap Gene.csv

**User Story:** As the maintainer, I want DepMap gene columns mapped to Ensembl with the same
mapping DepMap uses, so that as few genes as possible are lost.

### Acceptance Criteria
1. WHEN a gene column is a plain `ENSG…` ID THE SYSTEM SHALL use it as `ensg`.
2. WHEN a gene column is `SYMBOL (EntrezID)` and `Gene.csv` of the release maps the
   Entrez ID to exactly one Ensembl gene THE SYSTEM SHALL use that `ensg`.
3. WHEN `Gene.csv` has no unambiguous mapping THE SYSTEM SHALL fall back to
   `normchromentrezgene2ensemblgene`, dropping ambiguous mappings.
4. THE SYSTEM SHALL ignore columns ending in `_PAR_Y`.
5. THE SYSTEM SHALL apply the mapping to RNAseq, copy number and CRISPR.
6. THE SYSTEM SHALL log how many gene columns were mapped through each path and how many were dropped.

## Requirement 7: MSigDB v2026.2

**User Story:** As a user, I want the current MSigDB gene sets, including the C9 collection.

### Acceptance Criteria
1. THE SYSTEM SHALL import the collections listed in `gmt.files` for version `v2026.2.Hs`.
2. THE SYSTEM SHALL include `c9.all` (computational perturbation signatures).

## Requirement 8: Documentation and run script

### Acceptance Criteria
1. THE README SHALL name DepMap 26Q3 and list the files to download manually.
2. THE README SHALL name Ensembl 104 and MSigDB v2026.2.
3. `inst/demo/execute_cl.R` SHALL target `bioinfo_26Q3.hg38`, MSigDB v2026.2 and the Cache path
   that holds `26Q3/`.
