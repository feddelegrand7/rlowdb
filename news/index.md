# Changelog

## rlowdb (development version)

### New methods

- `update_where()` and `delete_where()`: update or delete every record
  that satisfies a `query()`-style condition string
  (e.g. `"age > 30 & active"`).
- `to_data_frame()`: convert a collection into a `data.frame` (missing
  keys become `NA`).
- `distinct_values()`: unique values of a key within a collection.
- `rename_key()` and `remove_key()`: rename or drop a key across every
  record of a collection.

### New parameters

- `query()` gains `select`, `sort_by`, `decreasing`, `limit` and `env`
  parameters. Conditions can now reference variables from the calling
  environment, and keys missing from some records are treated as `NA`
  instead of making the whole query fail.
- [`find()`](https://rdrr.io/r/utils/apropos.html) accepts several
  values and returns the records matching any of them.
- [`search()`](https://rdrr.io/r/base/search.html) gains a `fixed`
  parameter for literal (non-regex) matching.
- `bulk_insert()` now accepts a `data.frame` (one record per row).
- `clone_collection()` gains the `overwrite` parameter (previously
  documented but not implemented). By default it now refuses to
  overwrite an existing collection.

### Bug fixes

- [`search()`](https://rdrr.io/r/base/search.html) ignored `ignore.case`
  and was always case-insensitive. It also failed when a record did not
  contain the searched key.
- [`find()`](https://rdrr.io/r/utils/apropos.html),
  [`update()`](https://rdrr.io/r/stats/update.html), `delete()`,
  `exists_value()` and `upsert()` failed when some records did not
  contain the key.
- `exists_key()`, `get_data_key()` and friends failed on empty
  collections.
- `transaction()` wrote intermediate states to the JSON file when
  `auto_commit = TRUE`, so a rolled back transaction still left partial
  changes on disk. The file is now written once, only if the whole
  transaction succeeds.
- [`update()`](https://rdrr.io/r/stats/update.html) and `bulk_insert()`
  now validate records against the collection’s schema. Validation is
  all-or-nothing.
- `bulk_insert()` now applies `default_values`, like `insert()`.
- Default values are now merged before schema validation, so they can
  satisfy required schema fields.
- `get_schema()` no longer errors when the collection has no records
  yet.
- `backup()` now returns the object invisibly.
- `null` values (including stored `NA`s) were turned into `[]`, and
  single element arrays such as `["a"]` into `"a"`, the next time the
  file was written. Both are now preserved. Single element arrays are
  read as `I("a")`; use [`I()`](https://rdrr.io/r/base/AsIs.html) to
  store a length one vector as an array.
- `query()`, `update_where()` and `delete_where()` treat `null` values
  as `NA`.
- [`update()`](https://rdrr.io/r/stats/update.html), `update_where()`
  and `insert_default_values()` silently ignored new values that were
  unnamed lists when the existing value was a list too, and
  `default_values` were mixed by position with the unnamed lists of a
  record. Unnamed lists are now replaced as a whole.
- [`find()`](https://rdrr.io/r/utils/apropos.html) evaluated R code
  found between braces in `value` when no record matched.
- `upsert()` inserted the key twice when `new_data` contained it, and
  failed on an empty collection.
- `transaction()` now also rolls back schemas and default values, rolls
  back when interrupted or when the file can’t be written, and defers
  `commit()` calls made within the transaction until it succeeds.
- Schemas: the `"numeric"` type now accepts integers, and allowed values
  work with `NULL`, vectors and a single non-character allowed value.
- `rename_collection()` now carries over the schema and default values.
- `insert_default_values()` now validates records against the schema.
- `restore()`, `reload()` and `new()` reject JSON files whose top level
  is not an object, instead of replacing the database with unusable
  data.
- `count_values()` gives an informative error for non scalar values.
- `sample_records()` validates `n`, supports empty collections, and no
  longer alters the session’s random number generator when `seed` is
  used.
- The JSON file is now replaced in one step, so that a crash while
  writing can’t leave a truncated database behind.
- Integers too large for an R integer (e.g. timestamps in milliseconds)
  were read as strings. They are now read as doubles, unless they are
  too large to be represented exactly (2^53 and above).
- A relative `file_path` is resolved when the object is created: calling
  [`setwd()`](https://rdrr.io/r/base/getwd.html) afterwards no longer
  changes where the database is read and written.
- `commit()`, `set_auto_commit()` and `set_verbose()` return the object
  invisibly, and the setters validate their input.

## rlowdb 0.2.0

CRAN release: 2025-04-16

- Adding the `verbose` parameter which when set to `TRUE` will print
  informative information to the console.

- Adding the `auto_commit` parameter which when set to `FALSE`, the user
  will have to use the `commit` method in order to reflect the data
  changes into the `JSON` file.

- Adding new methods:

- `count_values`

- `list_keys`

- `rename_collection`

- `set_auto_commit`

- `set_verbose`

- `status`

## rlowdb 0.1.0

CRAN release: 2025-03-17

- Initial release
