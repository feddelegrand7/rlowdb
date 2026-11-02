# rlowdb (development version)

## New methods

* `update_where()` and `delete_where()`: update or delete every record that
  satisfies a `query()`-style condition string (e.g. `"age > 30 & active"`).
* `to_data_frame()`: convert a collection into a `data.frame` (missing keys
  become `NA`).
* `distinct_values()`: unique values of a key within a collection.
* `rename_key()` and `remove_key()`: rename or drop a key across every record
  of a collection.

## New parameters

* `query()` gains `select`, `sort_by`, `decreasing`, `limit` and `env`
  parameters. Conditions can now reference variables from the calling
  environment, and keys missing from some records are treated as `NA` instead
  of making the whole query fail.
* `search()` gains a `fixed` parameter for literal (non-regex) matching.
* `bulk_insert()` now accepts a `data.frame` (one record per row).
* `clone_collection()` gains the `overwrite` parameter (previously documented
  but not implemented). By default it now refuses to overwrite an existing
  collection.

## Bug fixes

* `search()` ignored `ignore.case` and was always case-insensitive. It also
  failed when a record did not contain the searched key.
* `find()`, `update()`, `delete()`, `exists_value()` and `upsert()` failed when
  some records did not contain the key.
* `exists_key()`, `get_data_key()` and friends failed on empty collections.
* `transaction()` wrote intermediate states to the JSON file when
  `auto_commit = TRUE`, so a rolled back transaction still left partial
  changes on disk. The file is now written once, only if the whole
  transaction succeeds.
* `update()` and `bulk_insert()` now validate records against the collection's
  schema. Validation is all-or-nothing.
* `bulk_insert()` now applies `default_values`, like `insert()`.
* Default values are now merged before schema validation, so they can satisfy
  required schema fields.
* `get_schema()` no longer errors when the collection has no records yet.
* `backup()` now returns the object invisibly.

# rlowdb 0.2.0

* Adding the `verbose` parameter which when set to `TRUE` will print informative information to the console.

* Adding the `auto_commit` parameter which when set to `FALSE`, the user will have to use the `commit` method in order to reflect the data changes into the `JSON` file.

* Adding new methods:
- `count_values`
- `list_keys`
- `rename_collection`
- `set_auto_commit`
- `set_verbose`
- `status`

# rlowdb 0.1.0
* Initial release
