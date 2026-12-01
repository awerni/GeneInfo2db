---
inclusion: fileMatch
fileMatchPattern: ["R/**/*.R", "data-raw/**/*.R", "inst/**/*.R"]
---
# R coding style

## Files and functions
- Every top-level function goes into its own file `R/<functionName>.R`. Helper functions
  defined inside another function may stay there. Some legacy files still hold several functions.
- Document exported functions with roxygen (`#' @export`) and keep `NAMESPACE` in sync.
  Internal helpers get a short comment block saying what they return.

## Importer return value
- Importers (`get*`, `create*`) return a **named list of data frames** for `writeDatabase()`.
- Name each element explicitly as `"<schema>.<table>"` in one `list(...)` at the end of the
  importer. Don't assemble the list with `c()` or with names built in a helper function.
  ```r
  list(
    cellline.cellline = cl_anno,
    cellline.alternative_celllinename = cl_alternative,
    public.similaritytype = similarity$similaritytype,
    cellline.similarity = similarity$similarity
  )
  ```
- Helper functions return plain data frames (or a list of data frames with plain names),
  not `"<schema>.<table>"` lists.
- Order the elements so that referenced tables come first (foreign keys).
- An element may have 0 rows (for example a lookup value that already exists). `writeDatabase()`
  skips empty tables.
- Column names are lower case and match the SQL schema in `data-raw/DB_structure/`.

## Code
- Use the native pipe `|>` and namespace-qualified calls (`dplyr::filter`, `tidyr::pivot_longer`).
  Don't rely on attached packages (`library()`) inside package code.
- Log progress with `logger::log_trace()`, `log_warn()` and similar, not `print()` or `cat()`.
- Open database connections with `getPostgresqlConnection()` and close them with
  `RPostgres::dbDisconnect()` in the same function. Read lookup data at the start of the importer.
- Never put credentials, hosts or local paths in package code. Configuration goes through
  options (`setDBconfig()`, `setLocalFileRepo()`, `options("msigdb_path")`).
- Source files are read with `getFileData("<data_file>")`, never with hard-coded URLs or paths.

## Changes to the database schema
- Change the table definitions in `data-raw/DB_structure/*.sql`, then regenerate
  `data/db_schema.rda` with `Rscript data-raw/db_structure.R`.
- Existing databases need a matching `ALTER TABLE`; note it in the spec tasks.
