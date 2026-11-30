# GeneInfo2db

GeneInfo2db is an R package for the creation of a PostgreSQL relational database for CLIFF and TIFF.

The current version loads data from [DepMap Public 26Q3](https://depmap.org/portal/data_page/?tab=currentRelease).
DepMap files can no longer be downloaded automatically. Download these files manually and save them
in the subdirectory `26Q3/` of the local file cache (option `geneinfo2db_local_filecache`):
`Model.csv`, `ModelCondition.csv`, `OmicsProfiles.csv`, `OmicsExpressionTPMLogp1HumanAllGenes.csv`,
`OmicsExpressionRawReadCountHumanAllGenes.csv`, `OmicsCNGeneWGS.csv`, `OmicsSomaticMutations.csv`,
`CRISPRGeneEffect.csv`, `CRISPRGeneDependency.csv`, `AchillesCommonEssentialControls.csv`,
`AchillesNonessentialControls.csv`.

This package fills the database with tissue and cell line data as well as annotation data 
from genes and proteins.

### Cell line database structure
![celllineDB](data-raw/DB_structure/celllineDB.png)

### Tissue database structure
![tissueDB](data-raw/DB_structure/tissueDB.png)

> [!IMPORTANT]
> Data are stored in 3 different schemas: cellline, tissue and public. 
> Public contains all purple tables. To show relational dependencies
> the graphs above contains cellline + public tables and tissue + public 
> tables, respectively.
