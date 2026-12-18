# rlowdb: A Simple JSON-Based Database in R

The \`rlowdb\` class provides a lightweight, JSON-based database
solution for storing and managing structured data in R. It supports CRUD
operations (Create, Read, Update, Delete) and enables querying with
custom functions.

## Methods

### Public methods

- [`rlowdb$new()`](#method-rlowdb-new)

- [`rlowdb$commit()`](#method-rlowdb-commit)

- [`rlowdb$get_data()`](#method-rlowdb-get_data)

- [`rlowdb$get_data_collection()`](#method-rlowdb-get_data_collection)

- [`rlowdb$get_data_key()`](#method-rlowdb-get_data_key)

- [`rlowdb$insert()`](#method-rlowdb-insert)

- [`rlowdb$find()`](#method-rlowdb-find)

- [`rlowdb$update()`](#method-rlowdb-update)

- [`rlowdb$upsert()`](#method-rlowdb-upsert)

- [`rlowdb$delete()`](#method-rlowdb-delete)

- [`rlowdb$update_where()`](#method-rlowdb-update_where)

- [`rlowdb$delete_where()`](#method-rlowdb-delete_where)

- [`rlowdb$query()`](#method-rlowdb-query)

- [`rlowdb$filter()`](#method-rlowdb-filter)

- [`rlowdb$drop()`](#method-rlowdb-drop)

- [`rlowdb$drop_all()`](#method-rlowdb-drop_all)

- [`rlowdb$clear()`](#method-rlowdb-clear)

- [`rlowdb$count()`](#method-rlowdb-count)

- [`rlowdb$list_collections()`](#method-rlowdb-list_collections)

- [`rlowdb$exists_collection()`](#method-rlowdb-exists_collection)

- [`rlowdb$exists_key()`](#method-rlowdb-exists_key)

- [`rlowdb$exists_value()`](#method-rlowdb-exists_value)

- [`rlowdb$transaction()`](#method-rlowdb-transaction)

- [`rlowdb$restore()`](#method-rlowdb-restore)

- [`rlowdb$backup()`](#method-rlowdb-backup)

- [`rlowdb$search()`](#method-rlowdb-search)

- [`rlowdb$bulk_insert()`](#method-rlowdb-bulk_insert)

- [`rlowdb$status()`](#method-rlowdb-status)

- [`rlowdb$set_auto_commit()`](#method-rlowdb-set_auto_commit)

- [`rlowdb$set_verbose()`](#method-rlowdb-set_verbose)

- [`rlowdb$rename_collection()`](#method-rlowdb-rename_collection)

- [`rlowdb$list_keys()`](#method-rlowdb-list_keys)

- [`rlowdb$count_values()`](#method-rlowdb-count_values)

- [`rlowdb$insert_default_values()`](#method-rlowdb-insert_default_values)

- [`rlowdb$clone_collection()`](#method-rlowdb-clone_collection)

- [`rlowdb$sample_records()`](#method-rlowdb-sample_records)

- [`rlowdb$set_schema()`](#method-rlowdb-set_schema)

- [`rlowdb$get_schema()`](#method-rlowdb-get_schema)

- [`rlowdb$to_data_frame()`](#method-rlowdb-to_data_frame)

- [`rlowdb$distinct_values()`](#method-rlowdb-distinct_values)

- [`rlowdb$rename_key()`](#method-rlowdb-rename_key)

- [`rlowdb$remove_key()`](#method-rlowdb-remove_key)

- [`rlowdb$reload()`](#method-rlowdb-reload)

- [`rlowdb$clone()`](#method-rlowdb-clone)

------------------------------------------------------------------------

### Method `new()`

Initialize the database, loading data from a JSON file. If the file does
not exist, an empty database is created.

#### Usage

    rlowdb$new(
      file_path,
      default_values = list(),
      auto_commit = TRUE,
      verbose = FALSE,
      pretty = FALSE
    )

#### Arguments

- `file_path`:

  The path to the JSON file that stores the database. A relative path is
  resolved once, when the object is created: changing the working
  directory afterwards has no effect on the database's location.

- `default_values`:

  A list of named list with the format: list(collection_name =
  list(key_name_1 = value, key_name_2 = value, ..., key_name_n = value))
  containing the default values that will be inserted each time the
  \`insert\` method is called. Note that the default_values will not
  override the existing records. Default is an empty list (\`list()\`).

- `auto_commit`:

  whether to update the DB automatically each time there's an insertion,
  an update or a deletion. Defaults to TRUE.s Note that you can use the
  \`commit\` method to update the DB manually.

- `verbose`:

  If TRUE, will print informative messages to the console. Defaults to
  FALSE

- `pretty`:

  Use pretty = FALSE for compact JSON, which is more efficient for data
  transmission and storage. TRUE for a human readable format. Defaults
  to FALSE.

------------------------------------------------------------------------

### Method `commit()`

Update the DB with the operated changes. When called within a
\`transaction()\`, the write is deferred until the transaction succeeds.

#### Usage

    rlowdb$commit()

#### Returns

The rlowdb object, invisibly.

------------------------------------------------------------------------

### Method `get_data()`

Retrieve all stored data.

#### Usage

    rlowdb$get_data()

#### Returns

A list containing all database records.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$get_data()
    unlink("database.json")

------------------------------------------------------------------------

### Method `get_data_collection()`

Retrieve data from a specific collection.

#### Usage

    rlowdb$get_data_collection(collection)

#### Arguments

- `collection`:

  The name of the collection

#### Returns

A list containing a specific collection's records.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$get_data_collection("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `get_data_key()`

Retrieve the records of a specific key within a collection

#### Usage

    rlowdb$get_data_key(collection, key)

#### Arguments

- `collection`:

  The name of the collection

- `key`:

  The key name

#### Returns

A vector/list containing a specific key's records.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$insert("users", list(id = 2, name = "Omar"))
    db$get_data_key("users", "name")
    unlink("database.json")

------------------------------------------------------------------------

### Method `insert()`

Insert a new record into a specified collection.

#### Usage

    rlowdb$insert(collection, record)

#### Arguments

- `collection`:

  The collection name (a string).

- `record`:

  A named list representing the record to insert.

#### Examples

    db <- rlowdb$new("database.json", default_values = list(
      "users" = list("active" = TRUE)
     )
    )
    db$insert("users", list(id = 1, name = "Alice"))
    unlink("database.json")

------------------------------------------------------------------------

### Method [`find()`](https://rdrr.io/r/utils/apropos.html)

Find records in a collection that match a given key-value pair.

#### Usage

    rlowdb$find(collection, key, value)

#### Arguments

- `collection`:

  The collection name (a string).

- `key`:

  The field name to search for.

- `value`:

  The value to match. If several values are supplied, records matching
  any of them are returned, in the order of the collection.

#### Returns

A list of matching records. Returns an empty list if no match is found.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$insert("users", list(id = 2, name = "Bob"))
    db$find("users", "id", 1)
    db$find("users", "id", c(1, 2))
    unlink("database.json")

------------------------------------------------------------------------

### Method [`update()`](https://rdrr.io/r/stats/update.html)

Update existing records in a collection.

#### Usage

    rlowdb$update(collection, key, value, new_data)

#### Arguments

- `collection`:

  The collection name.

- `key`:

  The field name to search for.

- `value`:

  The value to match.

- `new_data`:

  A named list containing the updated data. Nested named lists are
  merged recursively, any other value (including unnamed lists) replaces
  the existing one. Setting a key to \`NULL\` removes it.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$update("users", "id", 1, list(name = "Alice Updated"))
    unlink("database.json")

------------------------------------------------------------------------

### Method `upsert()`

If a record exists, update it; otherwise, insert a new record. Note that
in order to use the method, the 'collection' has to exist and, unless
the collection is empty, so does the 'key'.

#### Usage

    rlowdb$upsert(collection, key, value, new_data)

#### Arguments

- `collection`:

  The collection name.

- `key`:

  The field name to search for.

- `value`:

  The value to match.

- `new_data`:

  A named list containing the updated data.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 100, name = "Coconut"))
    db$upsert("users", "id", 1, list(name = "Alice Updated"))
    unlink("database.json")

------------------------------------------------------------------------

### Method `delete()`

Delete records from a collection that match a given key-value pair.

#### Usage

    rlowdb$delete(collection, key, value)

#### Arguments

- `collection`:

  The collection name.

- `key`:

  The field name to search for.

- `value`:

  The value to match.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$delete("users", "id", 1)
    db$get_data()
    unlink("database.json")

------------------------------------------------------------------------

### Method `update_where()`

Update every record of a collection that satisfies a condition string.
Unlike \`update()\`, which matches a single key/value pair,
\`update_where()\` accepts the same kind of condition as \`query()\`. If
a schema is defined for the collection, every updated record is
validated before any change is applied (all-or-nothing).

#### Usage

    rlowdb$update_where(collection, condition, new_data, env = parent.frame())

#### Arguments

- `collection`:

  The collection name.

- `condition`:

  A string representing a logical condition, e.g. \`"age \> 30 & active
  == TRUE"\`.

- `new_data`:

  A named list containing the updated data.

- `env`:

  The environment in which variables referenced in \`condition\` (other
  than the record's own fields) are looked up. Defaults to the calling
  environment.

#### Returns

The rlowdb object, invisibly. A message is printed when no record
matches.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 32),
      list(id = 3, name = "Charlie", age = 40)
    ))
    db$update_where("users", "age > 30", list(senior = TRUE))
    db$get_data_collection("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `delete_where()`

Delete every record of a collection that satisfies a condition string.
Unlike \`delete()\`, which matches a single key/value pair,
\`delete_where()\` accepts the same kind of condition as \`query()\`. To
remove every record, use \`clear()\` instead.

#### Usage

    rlowdb$delete_where(collection, condition, env = parent.frame())

#### Arguments

- `collection`:

  The collection name.

- `condition`:

  A non-empty string representing a logical condition, e.g. \`"age \<
  18"\`.

- `env`:

  The environment in which variables referenced in \`condition\` (other
  than the record's own fields) are looked up. Defaults to the calling
  environment.

#### Returns

The rlowdb object, invisibly. A message is printed when no record
matches.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 15),
      list(id = 3, name = "Charlie", age = 12)
    ))
    db$delete_where("users", "age < 18")
    db$get_data_collection("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `query()`

Query a collection using a condition string. This function allows
filtering records from a collection using a condition string that is
evaluated dynamically. The condition supports multiple logical
expressions using standard R operators (e.g., \`\>\`, \`\<\`, \`==\`,
\`&\`, \`\|\`).

#### Usage

    rlowdb$query(
      collection,
      condition = NULL,
      select = NULL,
      sort_by = NULL,
      decreasing = FALSE,
      limit = NULL,
      env = parent.frame()
    )

#### Arguments

- `collection`:

  The collection name (a string).

- `condition`:

  A string representing a logical condition for filtering records. -
  Supports comparisons (\`\>\`, \`\<\`, \`\>=\`, \`\<=\`, \`==\`,
  \`!=\`). - Allows logical operators (\`&\` for AND, \`\|\` for OR). -
  Example: \`"views \> 200 & id \> 2"\`. - If \`NULL\` or an empty
  string (\`""\`), returns all records. - Variables that are not fields
  of the record are looked up in \`env\`. - A key that exists in the
  collection but is missing from a record (or is \`null\` in the JSON
  file) is treated as \`NA\` for that record (so \`"age \> 30"\` skips
  records without an \`age\`, and \`"is.na(age)"\` selects them).

- `select`:

  An optional character vector of keys to keep in each returned record.

- `sort_by`:

  An optional character vector of keys to sort the result by. Records
  missing a sort key are placed last.

- `decreasing`:

  Logical, whether to sort in decreasing order. Either a single value or
  one value per key in \`sort_by\`. Defaults to \`FALSE\`.

- `limit`:

  An optional positive integer, the maximum number of records to return
  (applied after sorting).

- `env`:

  The environment in which variables referenced in \`condition\` (other
  than the record's own fields) are looked up. Defaults to the calling
  environment.

#### Returns

A list of records that satisfy the condition. If no records match,
returns an empty list.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("posts", list(id = 1, title = "LowDB in R", views = 100))
    db$insert("posts", list(id = 2, title = "Data Management", views = 250))
    db$insert("posts", list(id = 3, title = "Advanced R", views = 300))

    # Query posts with views > 200 AND id > 2
    db$query("posts", "views > 200 & id > 2")

    # Query posts with views > 100 OR id == 1
    db$query("posts", "views > 100 | id == 1")

    # Query all posts (no condition)
    db$query("posts", "")

    # Top 2 posts by views, keeping only the title
    db$query("posts", sort_by = "views", decreasing = TRUE, limit = 2, select = "title")

    # Reference a variable from the calling environment
    min_views <- 200
    db$query("posts", "views >= min_views")

    unlink("database.json")

------------------------------------------------------------------------

### Method [`filter()`](https://rdrr.io/r/stats/filter.html)

Filter Records Using a Custom Function This method applies a
user-defined function to filter records in a specified collection. The
function should take a record as input and return \`TRUE\` for records
that should be included in the result and \`FALSE\` for records that
should be excluded.

#### Usage

    rlowdb$filter(collection, filter_fn)

#### Arguments

- `collection`:

  A character string specifying the name of the collection.

- `filter_fn`:

  A function that takes a record (a list) as input and returns \`TRUE\`
  or \`FALSE\`.

#### Returns

A list of records that satisfy the filtering condition.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("users", list(name = "Gamma", age = 36))
    # Find users older than 30
    db$filter("users", function(record) record$age > 30)
    unlink("database.json")

------------------------------------------------------------------------

### Method [`drop()`](https://rdrr.io/r/base/drop.html)

Just like DROP TABLE in SQL, drops a complete collection.

#### Usage

    rlowdb$drop(collection)

#### Arguments

- `collection`:

  The collection name.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$drop("users")
    db$get_data()
    unlink("database.json")

------------------------------------------------------------------------

### Method `drop_all()`

Drop all the collections available in your JSON file DB

#### Usage

    rlowdb$drop_all()

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$drop_all()
    db$get_data()
    unlink("database.json")

------------------------------------------------------------------------

### Method `clear()`

Removes all records from a collection without deleting the collection
itself

#### Usage

    rlowdb$clear(collection)

#### Arguments

- `collection`:

  the collection name

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$clear("users")
    db$get_data()
    unlink("database.json")

------------------------------------------------------------------------

### Method `count()`

Count the number of records in a collection

#### Usage

    rlowdb$count(collection)

#### Arguments

- `collection`:

  the collection name

#### Returns

numeric

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("users", list(name = "Gamma", age = 36))
    db$count("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `list_collections()`

List the available collections

#### Usage

    rlowdb$list_collections()

#### Returns

character

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$list_collections()
    unlink("database.json")

------------------------------------------------------------------------

### Method `exists_collection()`

Check if a collection exists.

#### Usage

    rlowdb$exists_collection(collection)

#### Arguments

- `collection`:

  The collection name

#### Returns

TRUE if the collection exists, FALSE otherwise

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$exists_collection("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `exists_key()`

Check if a key exists within a specific collection.

#### Usage

    rlowdb$exists_key(collection, key)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The key name

#### Returns

TRUE if the key exists, FALSE otherwise

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$exists_key("users", "name")
    unlink("database.json")

------------------------------------------------------------------------

### Method `exists_value()`

Check if a value exists within a specific collection/key combination.

#### Usage

    rlowdb$exists_value(collection, key, value)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The key name

- `value`:

  The value to look for

#### Returns

TRUE if the value exists, FALSE otherwise

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$insert("consumers", list(name = "Teta", age = 22))
    db$exists_value("users", "name", "Delta")
    unlink("database.json")

------------------------------------------------------------------------

### Method `transaction()`

Perform a Transaction with Rollback on Failure

This method executes a sequence of operations as a transaction. If any
operation fails, it rolls back all changes to maintain data integrity.
While the transaction runs, nothing is written to the JSON file: if
\`auto_commit\` is \`TRUE\` (or if \`commit()\` is called within the
transaction), the file is written once, after every operation succeeded.
A failed or interrupted transaction therefore leaves the file untouched.
Schemas and default values are rolled back along with the records.

#### Usage

    rlowdb$transaction(transaction_fn)

#### Arguments

- `transaction_fn`:

  A function that performs operations on \`self\`. It should not return
  a value.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(name = "Delta", age = 25))
    db$count("users")
    db$transaction(function() {
      db$insert("users", list(name = "Zlatan", age = 40))
      db$insert("users", list(name = "Neymar", age = 28))
      # if an error is raised, a rollback will happen and
      # the records won't be inserted
    })
    db$count("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `restore()`

Load a JSON backup and replace the current database.

#### Usage

    rlowdb$restore(backup_path)

#### Arguments

- `backup_path`:

  The path of the backup JSON file.

#### Returns

The rlowdb object, invisibly.

------------------------------------------------------------------------

### Method `backup()`

Allow users to quickly backup their database.

#### Usage

    rlowdb$backup(backup_path)

#### Arguments

- `backup_path`:

  The path of the backup JSON file

#### Returns

The rlowdb object, invisibly.

------------------------------------------------------------------------

### Method [`search()`](https://rdrr.io/r/base/search.html)

Search Records in a Collection

This method searches for records in a collection where a specified key's
value contains a given search term.

#### Usage

    rlowdb$search(collection, key, term, ignore.case = FALSE, fixed = FALSE)

#### Arguments

- `collection`:

  A character string specifying the name of the collection.

- `key`:

  A character string specifying the field to search within.

- `term`:

  A character string specifying the term to search for. Interpreted as a
  regular expression unless \`fixed = TRUE\`.

- `ignore.case`:

  A logical value indicating whether the search should be
  case-insensitive (default: \`FALSE\`).

- `fixed`:

  If \`TRUE\`, \`term\` is matched literally instead of as a regular
  expression (default: \`FALSE\`).

#### Returns

A list of matching records. Returns an empty list if no matches are
found. Records that do not have the key are never matched.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$insert("users", list(id = 2, name = "Bob"))
    db$insert("users", list(id = 3, name = "alice"))

    # Case-sensitive search
    db$search("users", "name", "Alice", ignore.case = FALSE)

    # Case-insensitive search
    db$search("users", "name", "alice", ignore.case = TRUE)

    # Literal (non-regex) search
    db$search("users", "name", "A.", fixed = TRUE)
    unlink("database.json")

------------------------------------------------------------------------

### Method `bulk_insert()`

Insert Multiple Records into a Collection

This method inserts multiple records into a specified collection at
once. Each record should be a named list representing an entry in the
collection. A \`data.frame\` can also be supplied, in which case each
row becomes a record (factor columns are converted to character).

Default values (see the \`default_values\` parameter of \`new()\`) are
applied to every record, and if a schema is defined for the collection,
every record is validated before any of them is inserted
(all-or-nothing).

#### Usage

    rlowdb$bulk_insert(collection, records)

#### Arguments

- `collection`:

  A character string specifying the name of the collection.

- `records`:

  A list of named lists, where each named list represents a record to
  insert, or a \`data.frame\`.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 32),
      list(id = 3, name = "Charlie", age = 40)
    ))
    db$count("users")

    # Insert the rows of a data.frame
    db$bulk_insert("cars", head(mtcars[, c("mpg", "cyl")], 3))
    db$get_data_collection("cars")
    unlink("database.json")

------------------------------------------------------------------------

### Method `status()`

Provides some useful information about the database

#### Usage

    rlowdb$status()

------------------------------------------------------------------------

### Method `set_auto_commit()`

Set the auto_commit value

#### Usage

    rlowdb$set_auto_commit(auto_commit)

#### Arguments

- `auto_commit`:

  TRUE will update automatically the JSON by each
  insertion/update/delete. If FALSE, you'll need to use the commit
  method whenever you want to commit your changes to the JSON DB.

#### Returns

The rlowdb object, invisibly.

------------------------------------------------------------------------

### Method `set_verbose()`

Set the verbose value.

#### Usage

    rlowdb$set_verbose(verbose)

#### Arguments

- `verbose`:

  If TRUE, informative messages will be printed to the console.

#### Returns

The rlowdb object, invisibly.

------------------------------------------------------------------------

### Method `rename_collection()`

Allows you to rename an existing collection in the database. It checks
if the specified collection exists before attempting to rename it. The
collection's schema and default values (if any) follow the new name.

#### Usage

    rlowdb$rename_collection(collection_name, new_collection_name)

#### Arguments

- `collection_name`:

  A character string representing the current name of the collection to
  be renamed.

- `new_collection_name`:

  A character string representing the new name for the collection.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 32),
      list(id = 3, name = "Charlie", age = 40)
    ))
    db$list_collections()
    db$rename_collection("users", "customers")
    db$list_collections()
    unlink("database.json")

------------------------------------------------------------------------

### Method `list_keys()`

Retrieves the names (keys) of all keys within a given collection.

#### Usage

    rlowdb$list_keys(collection)

#### Arguments

- `collection`:

  The collection name

#### Returns

A character vector containing the unique keys (field names) present
across all records in the collection.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 32),
      list(id = 3, name = "Charlie")
    ))
    db$list_keys("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `count_values()`

Count Occurrences of a Key's Values in a Collection

#### Usage

    rlowdb$count_values(collection, key)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The key name

#### Returns

A table (a frequency count) of the values associated with the specified
key, showing the number of occurrences of each unique value. If the key
does not exist, an error is thrown. An error is also thrown if some
values are not scalar (vectors or nested lists), as they can't be
tabulated.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob", age = 32),
      list(id = 3, name = NA),
      list(id = 4, name = NA)
    ))
    db$count_values("users", "name")
    unlink("database.json")

------------------------------------------------------------------------

### Method `insert_default_values()`

Add Default Values to Records in a Collection

Ensures that all records in a collection have specific default values
for certain keys. If a key is missing, the default value is added.
Optionally, existing values can be replaced with defaults. If a schema
is defined for the collection, every resulting record is validated
before any change is applied (all-or-nothing).

#### Usage

    rlowdb$insert_default_values(collection, defaults, replace_existing = FALSE)

#### Arguments

- `collection`:

  The collection name.

- `defaults`:

  A named list of default values to add.

- `replace_existing`:

  Logical; if \`TRUE\`, replaces existing values with defaults. If
  \`FALSE\`, only adds missing keys. Defaults to \`FALSE\`.

#### Returns

Updates the collection in place, ensuring consistency of data.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(name = "Alice", age = 30),
      list(name = "Bob"),
      list(name = "Charlie", age = 25, role = "admin")
    ))

    # Add defaults without replacing existing values
    db$insert_default_values("users", list(role = "guest", active = TRUE))

    # Add defaults and replace existing values
    db$insert_default_values("users", list(role = "guest", active = TRUE), replace_existing = TRUE)

    unlink("database.json")

------------------------------------------------------------------------

### Method `clone_collection()`

Clone an existing collection to a new collection with a different name.
This creates an exact copy of the original collection's records under
the new name.

#### Usage

    rlowdb$clone_collection(from, to, overwrite = FALSE)

#### Arguments

- `from`:

  The name of the source collection to clone.

- `to`:

  The name of the new collection.

- `overwrite`:

  If FALSE (default), will abort if target collection exists. If TRUE,
  will overwrite existing target collection.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$clone_collection("users", "users_backup")
    db$list_collections()
    unlink("database.json")

------------------------------------------------------------------------

### Method `sample_records()`

Randomly sample records from a collection

#### Usage

    rlowdb$sample_records(collection, n = 1, replace = FALSE, seed = NULL)

#### Arguments

- `collection`:

  The name of the collection to sample from

- `n`:

  Number of records to sample. If n \> collection size, returns all
  records with a warning.

- `replace`:

  Should sampling be with replacement? Default FALSE

- `seed`:

  Optional random seed for reproducible sampling. The state of the
  session's random number generator is restored afterwards.

#### Returns

A list of sampled records (empty if the collection is empty)

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice"))
    db$insert("users", list(id = 2, name = "Bob"))
    db$insert("users", list(id = 3, name = "Charlie"))

    # Sample 2 records without replacement
    db$sample_records("users", n = 2)

    # Sample with replacement
    db$sample_records("users", n = 5, replace = TRUE)

    # Reproducible sampling with seed
    db$sample_records("users", n = 2, seed = 123)
    unlink("database.json")

------------------------------------------------------------------------

### Method `set_schema()`

Set schema for a collection to validate future inserts/updates

#### Usage

    rlowdb$set_schema(collection, schema)

#### Arguments

- `collection`:

  The collection name

- `schema`:

  A named list where: - Names are field names - Values can be: \* A type
  string ("character", "numeric", etc.). "numeric" accepts both integers
  and doubles. \* A function that returns TRUE/FALSE \* A vector of
  allowed values (a single string is always interpreted as a type) \*
  NULL to make the field optional

#### Examples

    db <- rlowdb$new("database.json")

    # Define schema before inserting
    db$set_schema("users", list(
      id = "numeric",
      name = function(x) is.character(x) && nchar(x) > 0,
      age = function(x) is.numeric(x) && x >= 0,
      email = NULL  # Optional
    ))

    # This will fail validation:
    try(db$insert("users", list(id = "1", name = "")))

------------------------------------------------------------------------

### Method `get_schema()`

Retrieve the schema for a specific collection. Since a schema can be
defined before the collection receives its first record, the collection
does not need to exist.

#### Usage

    rlowdb$get_schema(collection)

#### Arguments

- `collection`:

  The collection name

#### Returns

The schema (a named list), or \`NULL\` if no schema is defined.

------------------------------------------------------------------------

### Method `to_data_frame()`

Convert a collection into a \`data.frame\`, one row per record and one
column per key. Keys missing from a record are filled with \`NA\`; non
scalar values (vectors, nested lists) become list-columns.

#### Usage

    rlowdb$to_data_frame(collection)

#### Arguments

- `collection`:

  The collection name

#### Returns

A \`data.frame\`. An empty collection returns an empty \`data.frame\`.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(id = 1, name = "Alice", age = 25),
      list(id = 2, name = "Bob"),
      list(id = 3, name = "Charlie", age = 40)
    ))
    db$to_data_frame("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `distinct_values()`

Retrieve the distinct values of a key within a collection. Records that
do not have the key are ignored.

#### Usage

    rlowdb$distinct_values(collection, key)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The key name

#### Returns

A vector of unique values (a list if the values cannot be combined into
an atomic vector), in order of first appearance.

#### Examples

    db <- rlowdb$new("database.json")
    db$bulk_insert("users", list(
      list(name = "Alice", city = "Algiers"),
      list(name = "Bob", city = "Hamburg"),
      list(name = "Charlie", city = "Algiers")
    ))
    db$distinct_values("users", "city")
    unlink("database.json")

------------------------------------------------------------------------

### Method `rename_key()`

Rename a key in every record of a collection. The collection's schema
and default values (if any) are updated accordingly.

#### Usage

    rlowdb$rename_key(collection, key, new_key)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The current key name

- `new_key`:

  The new key name. It must not already exist in the collection.

#### Returns

The rlowdb object, invisibly.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, nm = "Alice"))
    db$rename_key("users", "nm", "name")
    db$list_keys("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `remove_key()`

Remove a key (and its values) from every record of a collection. The key
is also removed from the collection's schema and default values (if
any).

#### Usage

    rlowdb$remove_key(collection, key)

#### Arguments

- `collection`:

  The collection name

- `key`:

  The key name to remove

#### Returns

The rlowdb object, invisibly.

#### Examples

    db <- rlowdb$new("database.json")
    db$insert("users", list(id = 1, name = "Alice", password = "1234"))
    db$remove_key("users", "password")
    db$list_keys("users")
    unlink("database.json")

------------------------------------------------------------------------

### Method `reload()`

Refreshes the in-memory database by re-reading the current state from
the JSON file be aware that if `auto_commit` is set to FALSE, when
reloading, you will lose the modifications operated on your DB.

#### Usage

    rlowdb$reload()

#### Returns

rlowdb object invisibly for chaining

------------------------------------------------------------------------

### Method `clone()`

The objects of this class are cloneable with this method.

#### Usage

    rlowdb$clone(deep = FALSE)

#### Arguments

- `deep`:

  Whether to make a deep clone.

## Examples

``` r

## ------------------------------------------------
## Method `rlowdb$get_data`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$get_data()
#> $users
#> $users[[1]]
#> $users[[1]]$id
#> [1] 1
#> 
#> $users[[1]]$name
#> [1] "Alice"
#> 
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$get_data_collection`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$get_data_collection("users")
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$get_data_key`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$insert("users", list(id = 2, name = "Omar"))
db$get_data_key("users", "name")
#> [1] "Alice" "Omar" 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$insert`
## ------------------------------------------------

db <- rlowdb$new("database.json", default_values = list(
  "users" = list("active" = TRUE)
 )
)
db$insert("users", list(id = 1, name = "Alice"))
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$find`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$insert("users", list(id = 2, name = "Bob"))
db$find("users", "id", 1)
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 
db$find("users", "id", c(1, 2))
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 2
#> 
#> [[2]]$name
#> [1] "Bob"
#> 
#> 
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$update`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$update("users", "id", 1, list(name = "Alice Updated"))
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$upsert`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 100, name = "Coconut"))
db$upsert("users", "id", 1, list(name = "Alice Updated"))
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$delete`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$delete("users", "id", 1)
db$get_data()
#> $users
#> list()
#> 
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$update_where`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 32),
  list(id = 3, name = "Charlie", age = 40)
))
db$update_where("users", "age > 30", list(senior = TRUE))
db$get_data_collection("users")
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> [[1]]$age
#> [1] 25
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 2
#> 
#> [[2]]$name
#> [1] "Bob"
#> 
#> [[2]]$age
#> [1] 32
#> 
#> [[2]]$senior
#> [1] TRUE
#> 
#> 
#> [[3]]
#> [[3]]$id
#> [1] 3
#> 
#> [[3]]$name
#> [1] "Charlie"
#> 
#> [[3]]$age
#> [1] 40
#> 
#> [[3]]$senior
#> [1] TRUE
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$delete_where`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 15),
  list(id = 3, name = "Charlie", age = 12)
))
db$delete_where("users", "age < 18")
db$get_data_collection("users")
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> [[1]]$age
#> [1] 25
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$query`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("posts", list(id = 1, title = "LowDB in R", views = 100))
db$insert("posts", list(id = 2, title = "Data Management", views = 250))
db$insert("posts", list(id = 3, title = "Advanced R", views = 300))

# Query posts with views > 200 AND id > 2
db$query("posts", "views > 200 & id > 2")
#> [[1]]
#> [[1]]$id
#> [1] 3
#> 
#> [[1]]$title
#> [1] "Advanced R"
#> 
#> [[1]]$views
#> [1] 300
#> 
#> 

# Query posts with views > 100 OR id == 1
db$query("posts", "views > 100 | id == 1")
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$title
#> [1] "LowDB in R"
#> 
#> [[1]]$views
#> [1] 100
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 2
#> 
#> [[2]]$title
#> [1] "Data Management"
#> 
#> [[2]]$views
#> [1] 250
#> 
#> 
#> [[3]]
#> [[3]]$id
#> [1] 3
#> 
#> [[3]]$title
#> [1] "Advanced R"
#> 
#> [[3]]$views
#> [1] 300
#> 
#> 

# Query all posts (no condition)
db$query("posts", "")
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$title
#> [1] "LowDB in R"
#> 
#> [[1]]$views
#> [1] 100
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 2
#> 
#> [[2]]$title
#> [1] "Data Management"
#> 
#> [[2]]$views
#> [1] 250
#> 
#> 
#> [[3]]
#> [[3]]$id
#> [1] 3
#> 
#> [[3]]$title
#> [1] "Advanced R"
#> 
#> [[3]]$views
#> [1] 300
#> 
#> 

# Top 2 posts by views, keeping only the title
db$query("posts", sort_by = "views", decreasing = TRUE, limit = 2, select = "title")
#> [[1]]
#> [[1]]$title
#> [1] "Advanced R"
#> 
#> 
#> [[2]]
#> [[2]]$title
#> [1] "Data Management"
#> 
#> 

# Reference a variable from the calling environment
min_views <- 200
db$query("posts", "views >= min_views")
#> [[1]]
#> [[1]]$id
#> [1] 2
#> 
#> [[1]]$title
#> [1] "Data Management"
#> 
#> [[1]]$views
#> [1] 250
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 3
#> 
#> [[2]]$title
#> [1] "Advanced R"
#> 
#> [[2]]$views
#> [1] 300
#> 
#> 

unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$filter`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("users", list(name = "Gamma", age = 36))
# Find users older than 30
db$filter("users", function(record) record$age > 30)
#> [[1]]
#> [[1]]$name
#> [1] "Gamma"
#> 
#> [[1]]$age
#> [1] 36
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$drop`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$drop("users")
db$get_data()
#> named list()
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$drop_all`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$drop_all()
db$get_data()
#> named list()
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$clear`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$clear("users")
db$get_data()
#> $users
#> list()
#> 
#> $consumers
#> $consumers[[1]]
#> $consumers[[1]]$name
#> [1] "Teta"
#> 
#> $consumers[[1]]$age
#> [1] 22
#> 
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$count`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("users", list(name = "Gamma", age = 36))
db$count("users")
#> [1] 2
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$list_collections`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$list_collections()
#> [1] "users"     "consumers"
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$exists_collection`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$exists_collection("users")
#> [1] TRUE
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$exists_key`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$exists_key("users", "name")
#> [1] TRUE
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$exists_value`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$insert("consumers", list(name = "Teta", age = 22))
db$exists_value("users", "name", "Delta")
#> [1] TRUE
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$transaction`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(name = "Delta", age = 25))
db$count("users")
#> [1] 1
db$transaction(function() {
  db$insert("users", list(name = "Zlatan", age = 40))
  db$insert("users", list(name = "Neymar", age = 28))
  # if an error is raised, a rollback will happen and
  # the records won't be inserted
})
db$count("users")
#> [1] 3
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$search`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$insert("users", list(id = 2, name = "Bob"))
db$insert("users", list(id = 3, name = "alice"))

# Case-sensitive search
db$search("users", "name", "Alice", ignore.case = FALSE)
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 

# Case-insensitive search
db$search("users", "name", "alice", ignore.case = TRUE)
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 3
#> 
#> [[2]]$name
#> [1] "alice"
#> 
#> 

# Literal (non-regex) search
db$search("users", "name", "A.", fixed = TRUE)
#> list()
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$bulk_insert`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 32),
  list(id = 3, name = "Charlie", age = 40)
))
db$count("users")
#> [1] 3

# Insert the rows of a data.frame
db$bulk_insert("cars", head(mtcars[, c("mpg", "cyl")], 3))
db$get_data_collection("cars")
#> [[1]]
#> [[1]]$mpg
#> [1] 21
#> 
#> [[1]]$cyl
#> [1] 6
#> 
#> 
#> [[2]]
#> [[2]]$mpg
#> [1] 21
#> 
#> [[2]]$cyl
#> [1] 6
#> 
#> 
#> [[3]]
#> [[3]]$mpg
#> [1] 22.8
#> 
#> [[3]]$cyl
#> [1] 4
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$rename_collection`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 32),
  list(id = 3, name = "Charlie", age = 40)
))
db$list_collections()
#> [1] "users"
db$rename_collection("users", "customers")
db$list_collections()
#> [1] "customers"
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$list_keys`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 32),
  list(id = 3, name = "Charlie")
))
db$list_keys("users")
#> [1] "id"   "name" "age" 
unlink("database.json")


## ------------------------------------------------
## Method `rlowdb$count_values`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob", age = 32),
  list(id = 3, name = NA),
  list(id = 4, name = NA)
))
db$count_values("users", "name")
#> count
#> Alice   Bob  <NA> 
#>     1     1     2 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$insert_default_values`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(name = "Alice", age = 30),
  list(name = "Bob"),
  list(name = "Charlie", age = 25, role = "admin")
))

# Add defaults without replacing existing values
db$insert_default_values("users", list(role = "guest", active = TRUE))

# Add defaults and replace existing values
db$insert_default_values("users", list(role = "guest", active = TRUE), replace_existing = TRUE)

unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$clone_collection`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$clone_collection("users", "users_backup")
db$list_collections()
#> [1] "users"        "users_backup"
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$sample_records`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice"))
db$insert("users", list(id = 2, name = "Bob"))
db$insert("users", list(id = 3, name = "Charlie"))

# Sample 2 records without replacement
db$sample_records("users", n = 2)
#> [[1]]
#> [[1]]$id
#> [1] 1
#> 
#> [[1]]$name
#> [1] "Alice"
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 3
#> 
#> [[2]]$name
#> [1] "Charlie"
#> 
#> 

# Sample with replacement
db$sample_records("users", n = 5, replace = TRUE)
#> [[1]]
#> [[1]]$id
#> [1] 3
#> 
#> [[1]]$name
#> [1] "Charlie"
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 1
#> 
#> [[2]]$name
#> [1] "Alice"
#> 
#> 
#> [[3]]
#> [[3]]$id
#> [1] 2
#> 
#> [[3]]$name
#> [1] "Bob"
#> 
#> 
#> [[4]]
#> [[4]]$id
#> [1] 3
#> 
#> [[4]]$name
#> [1] "Charlie"
#> 
#> 
#> [[5]]
#> [[5]]$id
#> [1] 3
#> 
#> [[5]]$name
#> [1] "Charlie"
#> 
#> 

# Reproducible sampling with seed
db$sample_records("users", n = 2, seed = 123)
#> [[1]]
#> [[1]]$id
#> [1] 3
#> 
#> [[1]]$name
#> [1] "Charlie"
#> 
#> 
#> [[2]]
#> [[2]]$id
#> [1] 1
#> 
#> [[2]]$name
#> [1] "Alice"
#> 
#> 
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$set_schema`
## ------------------------------------------------

db <- rlowdb$new("database.json")

# Define schema before inserting
db$set_schema("users", list(
  id = "numeric",
  name = function(x) is.character(x) && nchar(x) > 0,
  age = function(x) is.numeric(x) && x >= 0,
  email = NULL  # Optional
))

# This will fail validation:
try(db$insert("users", list(id = "1", name = "")))
#> Error in private$.validate_record(collection, record) : 
#>   Schema validation failed for collection 'users':
#> - Key 'id' must be type 'numeric' (got 'character')
#> - Key 'name' failed validation
#> - Missing required field: 'age'

## ------------------------------------------------
## Method `rlowdb$to_data_frame`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(id = 1, name = "Alice", age = 25),
  list(id = 2, name = "Bob"),
  list(id = 3, name = "Charlie", age = 40)
))
db$to_data_frame("users")
#>   id    name age
#> 1  1   Alice  25
#> 2  2     Bob  NA
#> 3  3 Charlie  40
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$distinct_values`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$bulk_insert("users", list(
  list(name = "Alice", city = "Algiers"),
  list(name = "Bob", city = "Hamburg"),
  list(name = "Charlie", city = "Algiers")
))
db$distinct_values("users", "city")
#> [1] "Algiers" "Hamburg"
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$rename_key`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, nm = "Alice"))
db$rename_key("users", "nm", "name")
db$list_keys("users")
#> [1] "id"   "name"
unlink("database.json")

## ------------------------------------------------
## Method `rlowdb$remove_key`
## ------------------------------------------------

db <- rlowdb$new("database.json")
db$insert("users", list(id = 1, name = "Alice", password = "1234"))
db$remove_key("users", "password")
db$list_keys("users")
#> [1] "id"   "name"
unlink("database.json")
```
