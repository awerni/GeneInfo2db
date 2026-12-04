---
inclusion: always
---
# Product

GeneInfo2db is an R package. It fills a PostgreSQL database ("bioinfo") that serves as
the backend for the Shiny apps CLIFF (cell lines) and TIFF (tissues).

## What it loads
- **Annotation (schema `public`)**: Ensembl genes, transcripts and exons for human, mouse
  and rat; Entrez Gene and RefSeq; the Entrez-to-Ensembl mapping; UniProt; MSigDB gene sets.
- **Cell lines (schema `cellline`)**: mainly DepMap (Broad), covering annotation, RNAseq,
  mutations, copy number and CRISPR (Chronos). Also Sanger Project Score, DEMETER2 DRIVE
  (RNAi), PRISM, DrugComb, CCLE metabolomics, RPPA, mass-spec proteomics, MetMap and MSI.
- **Tissues (schema `tissue`)**: TCGA and GTEx through recount3 and TCGAbiolinks.

## Key domain rules
- **Ensembl is the primary annotation.** Every gene-level table is keyed on `ensg` and
  every transcript-level table on `enst`. Other identifiers (Entrez, HGNC symbols) are
  mapped to Ensembl at import time.
- The Ensembl release must match the Gencode version of the DepMap release.
  DepMap 26Q3 uses Gencode v38, which is Ensembl 104.
- A cell line is identified by `celllinename`, the DepMap `CellLineName` (display name, for
  example `NIH:OVCAR-3`), since 26Q3. The CCLE name is in `cellline.ccle`. `cellline.depmap`
  holds the DepMap ModelID (`ACH-…`), which joins to the DepMap files.
- All known names of a cell line are in the view `cellline.other_celllinename` (alternative
  names, CCLE name, DepMap ID, Cell Model Passport ID, Cellosaurus ID). Importers that match
  by name use `getCelllineNameMapping()`.
- Each DepMap release is imported into a fresh database (for example `bioinfo_26Q3.hg38`).
  Imports append rows and are not idempotent.

## Current data versions
- DepMap Public 26Q3, downloaded manually (see `tech.md`).
- Ensembl 104: human GRCh38, mouse GRCm39, rat Rnor_6.0.
- MSigDB v2026.2.Hs.
