#' rlowdb: A Simple JSON-Based Database in R
#'
#' @description
#' The `rlowdb` class provides a lightweight, JSON-based database solution
#' for storing and managing structured data in R.
#' It supports CRUD operations (Create, Read, Update, Delete)
#' and enables querying with custom functions.
#' @importFrom yyjsonr read_json_file write_json_file read_json_str write_json_str
#' @importFrom purrr keep safely map
#' @importFrom R6 R6Class
#' @importFrom rlang eval_tidy parse_expr abort
#' @importFrom cli cli_alert_success cli_text cli_alert_info cli_abort
#' @export
rlowdb <- R6::R6Class(
  "rlowdb",
  public = list(
    #' @description Initialize the database, loading data from a JSON file.
    #' If the file does not exist, an empty database is created.
    #' @param file_path The path to the JSON file that stores the database. A
    #' relative path is resolved once, when the object is created: changing the
    #' working directory afterwards has no effect on the database's location.
    #' @param default_values A list of named list with the format:
    #' list(collection_name = list(key_name_1 = value, key_name_2 = value, ..., key_name_n = value))
    #' containing the default values that will be inserted each time the `insert` method is called.
    #' Note that the default_values will not override the existing records.
    #' Default is an empty list (`list()`).
    #' @param auto_commit whether to update the DB automatically each time
    #' there's an insertion, an update or a deletion. Defaults to TRUE.s
    #' Note that you can use the `commit` method to update the DB manually.
    #' @param verbose If TRUE, will print informative messages to the console.
    #' Defaults to FALSE
    #' @param pretty Use pretty = FALSE for compact JSON,
    #' which is more efficient for data transmission and storage. TRUE for a
    #' human readable format. Defaults to FALSE.
    initialize = function(
    file_path,
    default_values = list(),
    auto_commit = TRUE,
    verbose = FALSE,
    pretty = FALSE
    ) {

      if (!auto_commit) {
        cli::cli_alert_info(
          "{.strong 'auto_commit' is set to FALSE, to persist your changes,
          within the JSON DB, use the 'commit' method.}"
        )
      }

      file_extension <- tolower(tools::file_ext(file_path))

      if (!file_extension == "json") {
        cli::cli_abort(
          "{file_path} is not of JSON format"
        )
      }

      private$.file_path <- file_path
      private$.resolved_path <- private$.resolve_path(file_path)
      private$.auto_commit <- auto_commit
      private$.verbose <- verbose
      private$.default_values <- default_values
      private$.pretty <- pretty
      private$.read_data()
    },

    #' @description Update the DB with the operated changes. When called within
    #' a `transaction()`, the write is deferred until the transaction succeeds.
    #' @return The rlowdb object, invisibly.
    commit = function() {
      private$.write_data()

      invisible(self)
    },

    #' @description Retrieve all stored data.
    #' @return A list containing all database records.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$get_data()
    #' unlink("database.json")
    #
    get_data = function() {
      private$.data
    },

    #' @description Retrieve data from a specific collection.
    #' @param collection The name of the collection
    #' @return A list containing a specific collection's records.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$get_data_collection("users")
    #' unlink("database.json")

    get_data_collection = function(collection) {
      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      private$.data[[collection]]
    },

    #' @description Retrieve the records of a specific key within a collection
    #' @param collection The name of the collection
    #' @param key The key name
    #' @return A vector/list containing a specific key's records.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$insert("users", list(id = 2, name = "Omar"))
    #' db$get_data_key("users", "name")
    #' unlink("database.json")

    get_data_key = function(collection, key) {

      private$.check_collection(collection)
      private$.check_key(collection, key)

      sapply(private$.data[[collection]], function(x) {
        x[[key]]
      })
    },

    #' @description Insert a new record into a specified collection.
    #' @param collection The collection name (a string).
    #' @param record A named list representing the record to insert.
    #' @examples
    #' db <- rlowdb$new("database.json", default_values = list(
    #'   "users" = list("active" = TRUE)
    #'  )
    #' )
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' unlink("database.json")
    #'
    insert = function(collection, record) {

      private$.check_named_list(record, "record")

      record <- private$.prepare_record(collection, record)

      private$.ensure_key(collection)

      private$.data[[collection]] <- append(private$.data[[collection]], list(record))

      if (private$.verbose) {
        cli::cli_alert_success(
          "record successfully inserted into collection '{collection}'"
        )
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)

    },

    #' @description Find records in a collection that match a given key-value pair.
    #' @param collection The collection name (a string).
    #' @param key The field name to search for.
    #' @param value The value to match. If several values are supplied, records
    #'   matching any of them are returned, in the order of the collection.
    #' @return A list of matching records. Returns an empty list if no match is found.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$insert("users", list(id = 2, name = "Bob"))
    #' db$find("users", "id", 1)
    #' db$find("users", "id", c(1, 2))
    #' unlink("database.json")
    #'
    find = function(collection, key, value) {
      private$.check_collection(collection)
      private$.check_key(collection, key)

      index <- unlist(lapply(value, function(single_value) {
        private$.find_index_by_key(collection, key, single_value)
      }))

      if (length(index) > 0) {
        return(private$.data[[collection]][sort(unique(index))])
      } else {
        # let cli interpolate the values: pasting them into the message first
        # would make cli evaluate any '{...}' they contain as R code
        cli::cli_alert_warning(
          "No record found in '{collection}' where '{key}' = '{value}'."
        )
        return(list())
      }
    },

    #' @description Update existing records in a collection.
    #' @param collection The collection name.
    #' @param key The field name to search for.
    #' @param value The value to match.
    #' @param new_data A named list containing the updated data. Nested named
    #'   lists are merged recursively, any other value (including unnamed lists)
    #'   replaces the existing one. Setting a key to `NULL` removes it.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$update("users", "id", 1, list(name = "Alice Updated"))
    #' unlink("database.json")
    #'
    update = function(collection, key, value, new_data) {

      private$.check_named_list(new_data, "new_data")

      index <- private$.find_index_by_key(collection, key, value)
      if (length(index) > 0) {
        private$.update_indices(collection, index, new_data)

        if (private$.verbose) {
          cli::cli_alert_success(
            "{length(index)} record{?s} updated in collection '{collection}' where '{key}' = '{value}'"
          )
        }

        private$.maybe_commit()

        invisible(self)

      } else {
        rlang::abort(sprintf("Error: No record found in '%s' where '%s' = '%s'.", collection, key, value))
      }
    },

    #' @description If a record exists, update it; otherwise, insert a new record.
    #' Note that in order to use the method, the 'collection' has to
    #' exist and, unless the collection is empty, so does the 'key'.
    #' @param collection The collection name.
    #' @param key The field name to search for.
    #' @param value The value to match.
    #' @param new_data A named list containing the updated data.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 100, name = "Coconut"))
    #' db$upsert("users", "id", 1, list(name = "Alice Updated"))
    #' unlink("database.json")
    #'
    upsert = function(collection, key, value, new_data) {

      private$.check_named_list(new_data, "new_data")

      private$.check_collection(collection)

      # no key can exist in an empty collection, so there's nothing to look up
      is_empty <- length(private$.data[[collection]]) == 0

      if (!is_empty && self$exists_value(collection, key, value)) {
        self$update(collection, key, value, new_data)
      } else {
        # 'new_data' may contain 'key' too: merge to avoid duplicating it
        record <- private$.merge_lists(stats::setNames(list(value), key), new_data)
        self$insert(collection, record)
      }

    },

    #' @description Delete records from a collection that match a given key-value pair.
    #' @param collection The collection name.
    #' @param key The field name to search for.
    #' @param value The value to match.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$delete("users", "id", 1)
    #' db$get_data()
    #' unlink("database.json")
    #'
    delete = function(collection, key, value) {
      index <- private$.find_index_by_key(collection, key, value)
      if (length(index) > 0) {
        private$.data[[collection]] <- private$.data[[collection]][-index]

        if (private$.verbose) {
          cli::cli_alert_success(
            "Value {value} successfully deleted from key '{key}': collection '{collection}'"
          )
        }

        if (private$.auto_commit) {
          private$.write_data()
        }

        invisible(self)

      } else {
        rlang::abort(sprintf("Error: No record found in '%s' where '%s' = '%s'.", collection, key, value))
      }
    },

    #' @description
    #' Update every record of a collection that satisfies a condition string.
    #' Unlike `update()`, which matches a single key/value pair, `update_where()`
    #' accepts the same kind of condition as `query()`. If a schema is defined
    #' for the collection, every updated record is validated before any change
    #' is applied (all-or-nothing).
    #' @param collection The collection name.
    #' @param condition A string representing a logical condition, e.g. `"age > 30 & active == TRUE"`.
    #' @param new_data A named list containing the updated data.
    #' @param env The environment in which variables referenced in `condition`
    #'   (other than the record's own fields) are looked up. Defaults to the
    #'   calling environment.
    #' @return The rlowdb object, invisibly. A message is printed when no record matches.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 32),
    #'   list(id = 3, name = "Charlie", age = 40)
    #' ))
    #' db$update_where("users", "age > 30", list(senior = TRUE))
    #' db$get_data_collection("users")
    #' unlink("database.json")
    update_where = function(collection, condition, new_data, env = parent.frame()) {

      private$.check_collection(collection)
      private$.check_named_list(new_data, "new_data")

      index <- private$.match_condition(collection, condition, env)

      if (length(index) == 0) {
        cli::cli_alert_info("No record in '{collection}' matches the condition, nothing updated")
        return(invisible(self))
      }

      private$.update_indices(collection, index, new_data)

      if (private$.verbose) {
        cli::cli_alert_success("{length(index)} record{?s} updated in collection '{collection}'")
      }

      private$.maybe_commit()

      invisible(self)
    },

    #' @description
    #' Delete every record of a collection that satisfies a condition string.
    #' Unlike `delete()`, which matches a single key/value pair, `delete_where()`
    #' accepts the same kind of condition as `query()`. To remove every record,
    #' use `clear()` instead.
    #' @param collection The collection name.
    #' @param condition A non-empty string representing a logical condition, e.g. `"age < 18"`.
    #' @param env The environment in which variables referenced in `condition`
    #'   (other than the record's own fields) are looked up. Defaults to the
    #'   calling environment.
    #' @return The rlowdb object, invisibly. A message is printed when no record matches.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 15),
    #'   list(id = 3, name = "Charlie", age = 12)
    #' ))
    #' db$delete_where("users", "age < 18")
    #' db$get_data_collection("users")
    #' unlink("database.json")
    delete_where = function(collection, condition, env = parent.frame()) {

      private$.check_collection(collection)

      if (is.null(condition) || identical(condition, "")) {
        rlang::abort("Error: 'condition' must be a non-empty string. Use 'clear()' to remove all records.")
      }

      index <- private$.match_condition(collection, condition, env)

      if (length(index) == 0) {
        cli::cli_alert_info("No record in '{collection}' matches the condition, nothing deleted")
        return(invisible(self))
      }

      private$.data[[collection]] <- private$.data[[collection]][-index]

      if (private$.verbose) {
        cli::cli_alert_success("{length(index)} record{?s} deleted from collection '{collection}'")
      }

      private$.maybe_commit()

      invisible(self)
    },

    #' @description
    #' Query a collection using a condition string.
    #' This function allows filtering records from a collection using a condition
    #' string that is evaluated dynamically. The condition supports multiple logical
    #' expressions using standard R operators (e.g., `>`, `<`, `==`, `&`, `|`).
    #'
    #' @param collection The collection name (a string).
    #' @param condition A string representing a logical condition for filtering records.
    #'   - Supports comparisons (`>`, `<`, `>=`, `<=`, `==`, `!=`).
    #'   - Allows logical operators (`&` for AND, `|` for OR).
    #'   - Example: `"views > 200 & id > 2"`.
    #'   - If `NULL` or an empty string (`""`), returns all records.
    #'   - Variables that are not fields of the record are looked up in `env`.
    #'   - A key that exists in the collection but is missing from a record (or
    #'     is `null` in the JSON file) is treated as `NA` for that record (so `"age > 30"` skips records without
    #'     an `age`, and `"is.na(age)"` selects them).
    #' @param select An optional character vector of keys to keep in each returned record.
    #' @param sort_by An optional character vector of keys to sort the result by.
    #'   Records missing a sort key are placed last.
    #' @param decreasing Logical, whether to sort in decreasing order. Either a
    #'   single value or one value per key in `sort_by`. Defaults to `FALSE`.
    #' @param limit An optional positive integer, the maximum number of records to return
    #'   (applied after sorting).
    #' @param env The environment in which variables referenced in `condition`
    #'   (other than the record's own fields) are looked up. Defaults to the
    #'   calling environment.
    #'
    #' @return A list of records that satisfy the condition. If no records match, returns an empty list.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("posts", list(id = 1, title = "LowDB in R", views = 100))
    #' db$insert("posts", list(id = 2, title = "Data Management", views = 250))
    #' db$insert("posts", list(id = 3, title = "Advanced R", views = 300))
    #'
    #' # Query posts with views > 200 AND id > 2
    #' db$query("posts", "views > 200 & id > 2")
    #'
    #' # Query posts with views > 100 OR id == 1
    #' db$query("posts", "views > 100 | id == 1")
    #'
    #' # Query all posts (no condition)
    #' db$query("posts", "")
    #'
    #' # Top 2 posts by views, keeping only the title
    #' db$query("posts", sort_by = "views", decreasing = TRUE, limit = 2, select = "title")
    #'
    #' # Reference a variable from the calling environment
    #' min_views <- 200
    #' db$query("posts", "views >= min_views")
    #'
    #' unlink("database.json")
    query = function(
    collection,
    condition = NULL,
    select = NULL,
    sort_by = NULL,
    decreasing = FALSE,
    limit = NULL,
    env = parent.frame()
    ) {

      private$.check_collection(collection)

      index <- private$.match_condition(collection, condition, env)
      records <- private$.data[[collection]][index]

      if (!is.null(sort_by)) {
        if (!is.character(sort_by) || length(sort_by) == 0) {
          rlang::abort("Error: 'sort_by' must be a character vector of key names.")
        }
        if (!is.logical(decreasing) || !length(decreasing) %in% c(1, length(sort_by))) {
          rlang::abort("Error: 'decreasing' must be a logical of length 1 or of the same length as 'sort_by'.")
        }
        records <- private$.sort_records(records, sort_by, decreasing)
      }

      if (!is.null(limit)) {
        if (!is.numeric(limit) || length(limit) != 1 || is.na(limit) || limit < 0) {
          rlang::abort("Error: 'limit' must be a single non-negative number.")
        }
        records <- utils::head(records, limit)
      }

      if (!is.null(select)) {
        if (!is.character(select)) {
          rlang::abort("Error: 'select' must be a character vector of key names.")
        }
        records <- lapply(records, function(record) {
          record[intersect(select, names(record))]
        })
      }

      records
    },

    #' @description
    #' Filter Records Using a Custom Function
    #' This method applies a user-defined function to filter records in a specified collection.
    #' The function should take a record as input and return `TRUE` for records that should be included
    #' in the result and `FALSE` for records that should be excluded.
    #'
    #' @param collection A character string specifying the name of the collection.
    #' @param filter_fn A function that takes a record (a list) as input and returns `TRUE` or `FALSE`.
    #'
    #' @return A list of records that satisfy the filtering condition.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("users", list(name = "Gamma", age = 36))
    #' # Find users older than 30
    #' db$filter("users", function(record) record$age > 30)
    #' unlink("database.json")

    filter = function(collection, filter_fn) {

      if (!is.function(filter_fn)) {
        rlang::abort("Error: 'filter_fn' must be a function.")
      }

      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      safe_filter_fn <- purrr::safely(filter_fn, otherwise = FALSE)

      purrr::keep(private$.data[[collection]], function(x) {
        result <- safe_filter_fn(x)$result
        isTRUE(result)
      })

    },

    #' @description Just like DROP TABLE in SQL, drops a complete collection.
    #' @param collection The collection name.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$drop("users")
    #' db$get_data()
    #' unlink("database.json")
    drop = function(collection) {

      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      private$.data[[collection]] <- NULL

      if (private$.verbose) {
        cli::cli_alert_success("'{collection}' successfully droped")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)

    },

    #' @description Drop all the collections available in your JSON file DB
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$drop_all()
    #' db$get_data()
    #' unlink("database.json")
    drop_all = function() {

      for (collection in names(private$.data)) {
        private$.data[[collection]] <- NULL
      }

      if (private$.verbose) {
        cli::cli_alert_success("All collection have been dropped")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)

    },

    #' @description Removes all records from a collection without deleting the collection itself
    #' @param collection the collection name
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$clear("users")
    #' db$get_data()
    #' unlink("database.json")

    clear = function(collection) {
      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }
      private$.data[[collection]] <- list()

      if (private$.verbose) {
        cli::cli_alert_success("'{collection}' collection successfully cleared")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)
    },

    #' @description Count the number of records in a collection
    #' @param collection the collection name
    #' @return numeric
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("users", list(name = "Gamma", age = 36))
    #' db$count("users")
    #' unlink("database.json")
    count = function(collection) {

      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      count_collection <- length(private$.data[[collection]])

      count_collection

    },

    #' @description List the available collections
    #' @return character
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$list_collections()
    #' unlink("database.json")
    list_collections = function() {

      collection_names <- names(private$.data)

      collection_names

    },

    #' @description Check if a collection exists.
    #' @param collection The collection name
    #' @return TRUE if the collection exists, FALSE otherwise
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$exists_collection("users")
    #' unlink("database.json")
    exists_collection = function(collection) {

      exists_collection <- FALSE

      if (collection %in% names(private$.data)) {
        exists_collection <- TRUE
      }

      exists_collection

    },

    #' @description Check if a key exists within a specific collection.
    #' @param collection The collection name
    #' @param key The key name
    #' @return TRUE if the key exists, FALSE otherwise
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$exists_key("users", "name")
    #' unlink("database.json")
    exists_key = function(collection, key) {

      private$.check_collection(collection)

      private$.has_key(collection, key)

    },

    #' @description Check if a value exists within a specific collection/key combination.
    #' @param collection The collection name
    #' @param key The key name
    #' @param value The value to look for
    #' @return TRUE if the value exists, FALSE otherwise
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$insert("consumers", list(name = "Teta", age = 22))
    #' db$exists_value("users", "name", "Delta")
    #' unlink("database.json")
    exists_value = function(collection, key, value) {

      exists_val <- FALSE
      index <- private$.find_index_by_key(collection, key, value)

      if (length(index) > 0) {
        exists_val <- TRUE
      }

      exists_val
    },

    #' @description
    #' Perform a Transaction with Rollback on Failure
    #'
    #' This method executes a sequence of operations as a transaction.
    #' If any operation fails, it rolls back all changes to maintain data integrity.
    #' While the transaction runs, nothing is written to the JSON file: if
    #' `auto_commit` is `TRUE` (or if `commit()` is called within the
    #' transaction), the file is written once, after every operation succeeded.
    #' A failed or interrupted transaction therefore leaves the file untouched.
    #' Schemas and default values are rolled back along with the records.
    #' @param transaction_fn A function that performs operations on `self`. It should not return a value.
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(name = "Delta", age = 25))
    #' db$count("users")
    #' db$transaction(function() {
    #'   db$insert("users", list(name = "Zlatan", age = 40))
    #'   db$insert("users", list(name = "Neymar", age = 28))
    #'   # if an error is raised, a rollback will happen and
    #'   # the records won't be inserted
    #' })
    #' db$count("users")
    #' unlink("database.json")

    transaction = function(transaction_fn) {
      if (!is.function(transaction_fn)) {
        rlang::abort("Error: 'transaction_fn' must be a function.")
      }

      original <- list(
        data = private$.data,
        schemas = private$.schemas,
        default_values = private$.default_values,
        pending_write = private$.pending_write
      )
      # TRUE when this transaction is nested within another one
      nested <- private$.in_transaction
      succeeded <- FALSE

      # on.exit() rather than an error handler, so that interrupts roll back too
      on.exit({
        private$.in_transaction <- nested
        if (!succeeded) {
          private$.data <- original$data
          private$.schemas <- original$schemas
          private$.default_values <- original$default_values
          private$.pending_write <- original$pending_write
        }
      }, add = TRUE)

      # defer every write until the whole transaction succeeded
      private$.in_transaction <- TRUE

      tryCatch(
        transaction_fn(),
        error = function(e) {
          rlang::abort(sprintf("Transaction failed: %s", conditionMessage(e)))
        }
      )

      private$.in_transaction <- nested

      # a nested transaction leaves the write to the outermost one
      if (!nested && private$.pending_write) {
        private$.write_data()
        private$.pending_write <- FALSE
      }

      succeeded <- TRUE

      if (private$.verbose) {
        cli::cli_alert_success("Transaction successfully operated")
      }

      invisible(self)
    },

    #' @description Load a JSON backup and replace the current database.
    #' @param backup_path The path of the backup JSON file.
    #' @return The rlowdb object, invisibly.

    restore = function(backup_path) {

      if (!file.exists(backup_path)) {
        rlang::abort("Error: Backup file does not exist.")
      }

      private$.data <- private$.read_json(backup_path)

      if (private$.verbose) {
        cli::cli_alert_success("Backup successfully restored from {backup_path}")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)
    },

    #' @description Allow users to quickly backup their database.
    #' @param backup_path The path of the backup JSON file
    #' @return The rlowdb object, invisibly.

    backup = function(backup_path) {

      private$.write_json(backup_path)

      if (private$.verbose) {
        cli::cli_alert_success("Backup successfully created at {backup_path}")
      }

      invisible(self)
    },

    #' @description
    #' Search Records in a Collection
    #'
    #' This method searches for records in a collection where a specified key's value
    #' contains a given search term.
    #'
    #' @param collection A character string specifying the name of the collection.
    #' @param key A character string specifying the field to search within.
    #' @param term A character string specifying the term to search for.
    #'   Interpreted as a regular expression unless `fixed = TRUE`.
    #' @param ignore.case A logical value indicating whether the search should be case-insensitive (default: `FALSE`).
    #' @param fixed If `TRUE`, `term` is matched literally instead of as a
    #'   regular expression (default: `FALSE`).
    #'
    #' @return A list of matching records. Returns an empty list if no matches are found.
    #'   Records that do not have the key are never matched.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$insert("users", list(id = 2, name = "Bob"))
    #' db$insert("users", list(id = 3, name = "alice"))
    #'
    #' # Case-sensitive search
    #' db$search("users", "name", "Alice", ignore.case = FALSE)
    #'
    #' # Case-insensitive search
    #' db$search("users", "name", "alice", ignore.case = TRUE)
    #'
    #' # Literal (non-regex) search
    #' db$search("users", "name", "A.", fixed = TRUE)
    #' unlink("database.json")
    search = function(collection, key, term, ignore.case = FALSE, fixed = FALSE) {
      private$.check_collection(collection)
      private$.check_key(collection, key)

      term <- as.character(term)

      if (fixed && ignore.case) {
        # grepl() ignores 'ignore.case' when 'fixed = TRUE'
        matcher <- function(value) grepl(tolower(term), tolower(value), fixed = TRUE)
      } else {
        matcher <- function(value) grepl(term, value, ignore.case = ignore.case, fixed = fixed)
      }

      purrr::keep(private$.data[[collection]], function(item) {
        value <- item[[key]]
        if (is.null(value) || length(value) == 0) {
          return(FALSE)
        }
        isTRUE(any(matcher(as.character(unlist(value)))))
      })
    },

    #' @description
    #' Insert Multiple Records into a Collection
    #'
    #' This method inserts multiple records into a specified collection at once.
    #' Each record should be a named list representing an entry in the collection.
    #' A `data.frame` can also be supplied, in which case each row becomes a record
    #' (factor columns are converted to character).
    #'
    #' Default values (see the `default_values` parameter of `new()`) are
    #' applied to every record, and if a schema is defined for the collection,
    #' every record is validated before any of them is inserted (all-or-nothing).
    #'
    #' @param collection A character string specifying the name of the collection.
    #' @param records A list of named lists, where each named list represents a record to insert,
    #'   or a `data.frame`.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 32),
    #'   list(id = 3, name = "Charlie", age = 40)
    #' ))
    #' db$count("users")
    #'
    #' # Insert the rows of a data.frame
    #' db$bulk_insert("cars", head(mtcars[, c("mpg", "cyl")], 3))
    #' db$get_data_collection("cars")
    #' unlink("database.json")
    bulk_insert = function(collection, records) {

      if (is.data.frame(records)) {
        records <- private$.data_frame_to_records(records)
      }

      if (!is.list(records) || length(records) == 0) {
        rlang::abort("Error: 'records' must be a non-empty list of named lists or a non-empty data.frame.")
      }

      valid_records <- vapply(records, function(record) {
        is.list(record) && !is.null(names(record)) && all(nzchar(names(record)))
      }, logical(1))

      if (!all(valid_records)) {
        rlang::abort("Error: Each record must be a named list with valid field names.")
      }

      records <- unname(lapply(records, function(record) {
        private$.prepare_record(collection, record)
      }))

      private$.ensure_key(collection)

      private$.data[[collection]] <- c(private$.data[[collection]], records)

      if (private$.verbose) {
        cli::cli_alert_success(
          "{length(records)} record{?s} successfully inserted into collection '{collection}'"
        )
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)

    },

    #' @description
    #' Provides some useful information about the database
    #'
    status = function() {

      db_exists <- FALSE

      if (file.exists(private$.resolved_path)) {
        db_exists <- TRUE
      }

      collections <- self$list_collections()

      schema_msg <-  "No schema defined"

      if (length(private$.schemas) > 0) {
        schema_msg <- paste0(
          "Schema defined for the collections ",
          toString(names(private$.schemas)))
      }

      cli::cli_text("{.strong - database path:} {private$.file_path}")
      cli::cli_text("{.strong - database exists:} {db_exists} ")
      cli::cli_text("{.strong - auto_commit:} {private$.auto_commit}")
      cli::cli_text("{.strong - verbose:} {private$.verbose}")
      cli::cli_text("{.strong - collections:} {toString(collections)}")
      cli::cli_text("{.strong - schemas:} {schema_msg}")

    },

    #' @description
    #' Set the auto_commit value
    #' @param auto_commit TRUE will update automatically the JSON
    #' by each insertion/update/delete. If FALSE, you'll need to
    #' use the commit method whenever you want to commit your changes
    #' to the JSON DB.
    #' @return The rlowdb object, invisibly.

    set_auto_commit = function(auto_commit) {
      private$.check_flag(auto_commit, "auto_commit")
      private$.auto_commit <- auto_commit

      invisible(self)
    },
    #' @description
    #' Set the verbose value.
    #' @param verbose If TRUE, informative messages will be printed
    #' to the console.
    #' @return The rlowdb object, invisibly.
    set_verbose = function(verbose) {
      private$.check_flag(verbose, "verbose")
      private$.verbose <- verbose

      invisible(self)
    },

    #' @description
    #' Allows you to rename an existing collection in the database.
    #' It checks if the specified collection exists before attempting to rename it.
    #' The collection's schema and default values (if any) follow the new name.
    #' @param collection_name A character string representing the current name of the collection to be renamed.
    #' @param new_collection_name A character string representing the new name for the collection.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 32),
    #'   list(id = 3, name = "Charlie", age = 40)
    #' ))
    #' db$list_collections()
    #' db$rename_collection("users", "customers")
    #' db$list_collections()
    #' unlink("database.json")
    #'
    rename_collection = function(collection_name, new_collection_name) {
      if (!collection_name %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection_name))
      }

      if (new_collection_name %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' already exists.", new_collection_name))
      }

      private$.data[[new_collection_name]] <- private$.data[[collection_name]]
      private$.data[[collection_name]] <- NULL

      if (!is.null(private$.schemas[[collection_name]])) {
        private$.schemas[[new_collection_name]] <- private$.schemas[[collection_name]]
        private$.schemas[[collection_name]] <- NULL
      }
      if (!is.null(private$.default_values[[collection_name]])) {
        private$.default_values[[new_collection_name]] <- private$.default_values[[collection_name]]
        private$.default_values[[collection_name]] <- NULL
      }

      if (private$.verbose) {
        cli::cli_alert_success("collection '{collection_name}' successfully renamed to '{new_collection_name}'")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)
    },

    #' @description
    #' Retrieves the names (keys) of all keys within a given collection.
    #'
    #' @param collection The collection name
    #'
    #' @return A character vector containing the unique keys (field names) present across all records in the collection.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 32),
    #'   list(id = 3, name = "Charlie")
    #' ))
    #' db$list_keys("users")
    #' unlink("database.json")
    #'
    list_keys = function(collection) {
      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      keys <- unique(unlist(purrr::map(private$.data[[collection]], names)))

      keys
    },

    #' @description
    #' Count Occurrences of a Key's Values in a Collection
    #'
    #' @param collection The collection name
    #' @param key The key name
    #' @return A table (a frequency count) of the values associated with the specified key,
    #'   showing the number of occurrences of each unique value. If the key does not exist,
    #'   an error is thrown. An error is also thrown if some values are not scalar
    #'   (vectors or nested lists), as they can't be tabulated.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob", age = 32),
    #'   list(id = 3, name = NA),
    #'   list(id = 4, name = NA)
    #' ))
    #' db$count_values("users", "name")
    #' unlink("database.json")
    count_values = function(collection, key) {

      if (!self$exists_collection(collection)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      if (!self$exists_key(collection, key)) {
        rlang::abort(sprintf("Error: Key '%s' does not exist in any record of the collection '%s'.", key, collection))
      }

      count <- sapply(private$.data[[collection]], function(x) {
        value <- x[[key]]
        if (is.null(value)) {
          return(NA)
        }
        if (!is.atomic(value) || length(value) != 1) {
          rlang::abort(sprintf(
            "Error: Key '%s' of the collection '%s' holds non scalar values, which can't be counted.",
            key, collection
          ))
        }
        value
      })

      table(count, useNA = "ifany")
    },


    #' @description
    #' Add Default Values to Records in a Collection
    #'
    #' Ensures that all records in a collection have specific default values
    #' for certain keys. If a key is missing, the default value is added.
    #' Optionally, existing values can be replaced with defaults.
    #' If a schema is defined for the collection, every resulting record is
    #' validated before any change is applied (all-or-nothing).
    #'
    #' @param collection The collection name.
    #' @param defaults A named list of default values to add.
    #' @param replace_existing Logical; if `TRUE`, replaces existing values with defaults.
    #'   If `FALSE`, only adds missing keys. Defaults to `FALSE`.
    #'
    #' @return Updates the collection in place, ensuring consistency of data.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(name = "Alice", age = 30),
    #'   list(name = "Bob"),
    #'   list(name = "Charlie", age = 25, role = "admin")
    #' ))
    #'
    #' # Add defaults without replacing existing values
    #' db$insert_default_values("users", list(role = "guest", active = TRUE))
    #'
    #' # Add defaults and replace existing values
    #' db$insert_default_values("users", list(role = "guest", active = TRUE), replace_existing = TRUE)
    #'
    #' unlink("database.json")
    insert_default_values = function(collection, defaults, replace_existing = FALSE) {
      if (!self$exists_collection(collection)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }
      if (!is.list(defaults) || is.null(names(defaults))) {
        rlang::abort("Error: 'defaults' must be a named list.")
      }

      updated <- lapply(private$.data[[collection]], function(record) {
        if (replace_existing) {
          private$.merge_lists(record, defaults)
        } else {
          private$.merge_lists(defaults, record, keep_null = TRUE)
        }
      })

      for (record in updated) {
        private$.validate_record(collection, record)
      }

      private$.data[[collection]] <- updated

      if (private$.verbose) {
        mode <- if (replace_existing) "overwritten" else "added (without overwriting)"
        cli::cli_alert_success("Default values {mode} in collection '{collection}'")
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)
    },

    #' @description
    #' Clone an existing collection to a new collection with a different name.
    #' This creates an exact copy of the original collection's records under the new name.
    #'
    #' @param from The name of the source collection to clone.
    #' @param to The name of the new collection.
    #' @param overwrite If FALSE (default), will abort if target collection exists.
    #'        If TRUE, will overwrite existing target collection.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$clone_collection("users", "users_backup")
    #' db$list_collections()
    #' unlink("database.json")
    clone_collection = function(from, to, overwrite = FALSE) {

      if (from == to) {
        rlang::abort("Both collections have the same name")
      }

      if (!self$exists_collection(from)) {
        rlang::abort(sprintf("Error: Source collection '%s' does not exist.", from))
      }

      if (self$exists_collection(to) && !isTRUE(overwrite)) {
        rlang::abort(sprintf(
          "Error: Collection '%s' already exists. Use 'overwrite = TRUE' to replace it.", to
        ))
      }

      private$.data[[to]] <- private$.data[[from]]

      if (private$.verbose) {
        cli::cli_alert_success(
          "Collection '{from}' successfully cloned to '{to}'"
        )
      }

      if (private$.auto_commit) {
        private$.write_data()
      }

      invisible(self)
    },

    #' @description
    #' Randomly sample records from a collection
    #'
    #' @param collection The name of the collection to sample from
    #' @param n Number of records to sample. If n > collection size, returns all records with a warning.
    #' @param replace Should sampling be with replacement? Default FALSE
    #' @param seed Optional random seed for reproducible sampling. The state of
    #'   the session's random number generator is restored afterwards.
    #' @return A list of sampled records (empty if the collection is empty)
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice"))
    #' db$insert("users", list(id = 2, name = "Bob"))
    #' db$insert("users", list(id = 3, name = "Charlie"))
    #'
    #' # Sample 2 records without replacement
    #' db$sample_records("users", n = 2)
    #'
    #' # Sample with replacement
    #' db$sample_records("users", n = 5, replace = TRUE)
    #'
    #' # Reproducible sampling with seed
    #' db$sample_records("users", n = 2, seed = 123)
    #' unlink("database.json")

    sample_records = function(collection, n = 1, replace = FALSE, seed = NULL) {

      if (!self$exists_collection(collection)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }

      if (!is.numeric(n) || length(n) != 1 || !is.finite(n) || n < 1 || n != round(n)) {
        rlang::abort("Error: 'n' must be a positive integer.")
      }

      collection_size <- self$count(collection)

      if (n > collection_size && !replace) {
        warning(sprintf(
          "Requested sample size (%.0f) is larger than collection size (%d) with replace = FALSE. Returning all records.",
          n, collection_size
        ))
        n <- collection_size
      }

      if (collection_size == 0) {
        return(list())
      }

      if (!is.null(seed)) {
        old_seed <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
        on.exit({
          if (is.null(old_seed)) {
            rm(".Random.seed", envir = globalenv())
          } else {
            assign(".Random.seed", old_seed, envir = globalenv())
          }
        }, add = TRUE)
        set.seed(seed)
      }

      sample_indices <- sample(
        seq_along(private$.data[[collection]]),
        size = n,
        replace = replace
      )

      sampled_records <- private$.data[[collection]][sample_indices]

      if (private$.verbose) {
        cli::cli_alert_info(
          "Sampled {n} record{?s} from '{collection}' (collection size: {collection_size})"
        )
      }

      sampled_records
    },

    #' @description
    #' Set schema for a collection to validate future inserts/updates
    #'
    #' @param collection The collection name
    #' @param schema A named list where:
    #'   - Names are field names
    #'   - Values can be:
    #'     * A type string ("character", "numeric", etc.). "numeric" accepts
    #'       both integers and doubles.
    #'     * A function that returns TRUE/FALSE
    #'     * A vector of allowed values (a single string is always
    #'       interpreted as a type)
    #'     * NULL to make the field optional
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #'
    #' # Define schema before inserting
    #' db$set_schema("users", list(
    #'   id = "numeric",
    #'   name = function(x) is.character(x) && nchar(x) > 0,
    #'   age = function(x) is.numeric(x) && x >= 0,
    #'   email = NULL  # Optional
    #' ))
    #'
    #' # This will fail validation:
    #' try(db$insert("users", list(id = "1", name = "")))
    set_schema = function(collection, schema) {

      if ((!is.null(schema) && !is.list(schema)) || (length(schema) > 0 && is.null(names(schema)))) {
        rlang::abort("Schema must be a named list")
      }

      if (is.null(private$.schemas)) {
        private$.schemas <- list()
      }

      private$.schemas[[collection]] <- schema

      if (private$.verbose) {
        cli::cli_alert_success(
          "Schema set for collection '{collection}' with {length(schema)} field{?s}"
        )
      }

      invisible(self)
    },

    #' @description
    #' Retrieve the schema for a specific collection. Since a schema can be
    #' defined before the collection receives its first record, the collection
    #' does not need to exist.
    #'
    #' @param collection The collection name
    #' @return The schema (a named list), or `NULL` if no schema is defined.
    #'

    get_schema = function(collection) {
      private$.schemas[[collection]]
    },

    #' @description
    #' Convert a collection into a `data.frame`, one row per record and one
    #' column per key. Keys missing from a record are filled with `NA`;
    #' non scalar values (vectors, nested lists) become list-columns.
    #'
    #' @param collection The collection name
    #' @return A `data.frame`. An empty collection returns an empty `data.frame`.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(id = 1, name = "Alice", age = 25),
    #'   list(id = 2, name = "Bob"),
    #'   list(id = 3, name = "Charlie", age = 40)
    #' ))
    #' db$to_data_frame("users")
    #' unlink("database.json")
    to_data_frame = function(collection) {
      private$.check_collection(collection)

      records <- private$.data[[collection]]

      if (length(records) == 0) {
        return(data.frame())
      }

      json <- yyjsonr::write_json_str(private$.null_to_na(records), opts = list(auto_unbox = TRUE))

      yyjsonr::read_json_str(json, opts = list(arr_of_objs_to_df = TRUE))
    },

    #' @description
    #' Retrieve the distinct values of a key within a collection.
    #' Records that do not have the key are ignored.
    #'
    #' @param collection The collection name
    #' @param key The key name
    #' @return A vector of unique values (a list if the values cannot be
    #'   combined into an atomic vector), in order of first appearance.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$bulk_insert("users", list(
    #'   list(name = "Alice", city = "Algiers"),
    #'   list(name = "Bob", city = "Hamburg"),
    #'   list(name = "Charlie", city = "Algiers")
    #' ))
    #' db$distinct_values("users", "city")
    #' unlink("database.json")
    distinct_values = function(collection, key) {
      private$.check_collection(collection)
      private$.check_key(collection, key)

      values <- lapply(private$.data[[collection]], function(record) record[[key]])
      values <- unique(Filter(Negate(is.null), values))

      is_scalar <- vapply(values, function(value) {
        is.atomic(value) && length(value) == 1
      }, logical(1))

      if (all(is_scalar)) unlist(values) else values
    },

    #' @description
    #' Rename a key in every record of a collection. The collection's schema
    #' and default values (if any) are updated accordingly.
    #'
    #' @param collection The collection name
    #' @param key The current key name
    #' @param new_key The new key name. It must not already exist in the collection.
    #' @return The rlowdb object, invisibly.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, nm = "Alice"))
    #' db$rename_key("users", "nm", "name")
    #' db$list_keys("users")
    #' unlink("database.json")
    rename_key = function(collection, key, new_key) {
      private$.check_collection(collection)
      private$.check_key(collection, key)

      if (!is.character(new_key) || length(new_key) != 1 || !nzchar(new_key)) {
        rlang::abort("Error: 'new_key' must be a non-empty string.")
      }

      if (private$.has_key(collection, new_key)) {
        rlang::abort(sprintf(
          "Error: Key '%s' already exists in collection '%s'.", new_key, collection
        ))
      }

      rename <- function(x) {
        if (!is.null(x)) names(x)[names(x) == key] <- new_key
        x
      }

      private$.data[[collection]] <- lapply(private$.data[[collection]], rename)

      # keep the schema and the default values in sync with the data
      if (!is.null(private$.schemas[[collection]])) {
        private$.schemas[[collection]] <- rename(private$.schemas[[collection]])
      }
      if (!is.null(private$.default_values[[collection]])) {
        private$.default_values[[collection]] <- rename(private$.default_values[[collection]])
      }

      if (private$.verbose) {
        cli::cli_alert_success(
          "Key '{key}' renamed to '{new_key}' in collection '{collection}'"
        )
      }

      private$.maybe_commit()

      invisible(self)
    },

    #' @description
    #' Remove a key (and its values) from every record of a collection. The key
    #' is also removed from the collection's schema and default values (if any).
    #'
    #' @param collection The collection name
    #' @param key The key name to remove
    #' @return The rlowdb object, invisibly.
    #'
    #' @examples
    #' db <- rlowdb$new("database.json")
    #' db$insert("users", list(id = 1, name = "Alice", password = "1234"))
    #' db$remove_key("users", "password")
    #' db$list_keys("users")
    #' unlink("database.json")
    remove_key = function(collection, key) {
      private$.check_collection(collection)
      private$.check_key(collection, key)

      drop_key <- function(x) x[names(x) != key]

      private$.data[[collection]] <- lapply(private$.data[[collection]], drop_key)

      # keep the schema and the default values in sync with the data
      if (!is.null(private$.schemas[[collection]])) {
        private$.schemas[[collection]] <- drop_key(private$.schemas[[collection]])
      }
      if (!is.null(private$.default_values[[collection]])) {
        private$.default_values[[collection]] <- drop_key(private$.default_values[[collection]])
      }

      if (private$.verbose) {
        cli::cli_alert_success("Key '{key}' removed from collection '{collection}'")
      }

      private$.maybe_commit()

      invisible(self)
    },

    #' @description Refreshes the in-memory database by re-reading the current state from the JSON file
    #' be aware that if \code{auto_commit} is set to FALSE, when reloading, you will lose
    #' the modifications operated on your DB.
    #' @return rlowdb object invisibly for chaining
    reload = function() {
      private$.read_data()

      if (private$.verbose) {
        cli::cli_alert_success("Database reloaded from {private$.file_path}")
      }
      invisible(self)
    }

  ),

  private = list(
    .file_path = NULL, # as supplied by the user, for display
    .resolved_path = NULL, # absolute, used to read and write
    .auto_commit = NULL,
    .verbose = NULL,
    .pretty = FALSE,
    .schemas = NULL,
    .default_values = NULL,
    .data = NULL,
    .in_transaction = FALSE,
    .pending_write = FALSE,
    .validate_record = function(collection, record) {

      if (is.null(private$.schemas) || is.null(private$.schemas[[collection]])) {
        return(TRUE)
      }

      schema <- private$.schemas[[collection]]

      errors <- list()

      for (field in names(schema)) {
        rule <- schema[[field]]
        value <- record[[field]]

        if (is.null(rule) && !field %in% names(record)) next

        if (!field %in% names(record)) {
          errors <- append(errors, sprintf("Missing required field: '%s'", field))
          next
        }

        if (is.character(rule) && length(rule) == 1) {
          # single element JSON arrays are read as I(value)
          actual_type <- setdiff(class(value), "AsIs")[1]
          if (is.na(actual_type)) actual_type <- class(unclass(value))[1]

          valid_type <- actual_type == rule ||
            (rule == "numeric" && actual_type == "integer")

          if (!valid_type) {
            errors <- append(errors, sprintf(
              "Key '%s' must be type '%s' (got '%s')",
              field, rule, actual_type
            ))
          }
        }

        else if (is.function(rule)) {
          if (!isTRUE(rule(value))) {
            errors <- append(errors, sprintf(
              "Key '%s' failed validation", field
            ))
          }
        }

        else if (is.vector(rule) && length(rule) > 0) {
          if (length(value) == 0 || !all(value %in% rule)) {
            errors <- append(errors, sprintf(
              "Key '%s' must be one of: %s",
              field, paste(rule, collapse = ", ")
            ))
          }
        }
      }

      if (length(errors) > 0) {
        error_msg <- paste(
          sprintf("Schema validation failed for collection '%s':", collection),
          paste("-", errors, collapse = "\n"),
          sep = "\n"
        )
        rlang::abort(error_msg)
      }

      TRUE
    },

    .resolve_path = function(path) {
      path <- path.expand(path)

      if (dir.exists(dirname(path))) {
        return(file.path(normalizePath(dirname(path), winslash = "/"), basename(path)))
      }

      # normalizePath() leaves the path of a missing directory relative
      is_absolute <- grepl("^(/|\\\\|[A-Za-z]:)", path)
      if (is_absolute) path else file.path(getwd(), path)
    },

    .read_json = function(path) {
      read <- function(int64) {
        yyjsonr::read_json_file(
          path,
          opts = list(
            obj_of_arrs_to_df = FALSE,
            arr_of_objs_to_df = FALSE,
            df_missing_list_elem = FALSE,
            # mark ["a"] with I() so that it isn't written back as "a"
            length1_array_asis = TRUE,
            int64 = int64
          )
        )
      }

      data <- private$.resolve_int64(read("double"), read("string"))

      if (!is.list(data) || (length(data) > 0 && is.null(names(data)))) {
        rlang::abort(sprintf(
          "Error: '%s' is not a valid database, the top level must be a JSON object of collections.",
          path
        ))
      }

      data
    },

    # integers that don't fit in an R integer are read as doubles, unless they are
    # too large to be represented exactly (2^53 and above): those are kept as
    # strings. The arguments are the same JSON, read both ways.
    .resolve_int64 = function(as_double, as_string) {
      if (identical(as_double, as_string)) {
        return(as_double)
      }

      if (is.list(as_double) && is.list(as_string) &&
          length(as_double) == length(as_string)) {
        as_double[] <- Map(function(x, y) {
          private$.resolve_int64(x, y)
        }, unname(as_double), unname(as_string))
        return(as_double)
      }

      is_exact <- function(x) {
        if (is.list(x)) {
          return(all(vapply(x, is_exact, logical(1))))
        }
        !is.numeric(x) || all(abs(x) < 2^53, na.rm = TRUE)
      }

      if (is_exact(as_double)) as_double else as_string
    },

    # write to a temporary file, then move it over the target, so that a crash or
    # a full disk can't leave a truncated database behind
    .write_json = function(path) {
      data <- private$.null_to_na(private$.data)

      write <- function(to) {
        yyjsonr::write_json_file(data, to, list(pretty = private$.pretty, auto_unbox = TRUE))
      }

      exists <- file.exists(path)
      # replace the file a symbolic link points to, not the link itself
      target <- if (exists) normalizePath(path) else path

      # write directly when the file can't be replaced safely: directory missing
      # or not writable, read-only file (must fail), or dangling symbolic link
      can_replace <- file.access(dirname(target), 2) == 0 &&
        (!exists || file.access(target, 2) == 0) &&
        (exists || Sys.readlink(path) %in% "")

      if (!can_replace) {
        write(path)
        return(invisible(NULL))
      }

      tmp <- tempfile(paste0(".", basename(target), "-"), tmpdir = dirname(target))
      on.exit(unlink(tmp), add = TRUE)

      write(tmp)

      if (exists) {
        Sys.chmod(tmp, file.mode(target), use_umask = FALSE)
      }

      # the move can fail on Windows if another process holds the file open
      if (!suppressWarnings(file.rename(tmp, target))) {
        write(path)
      }

      invisible(NULL)
    },

    # yyjsonr reads null as NULL but writes NULL as []. NA is written as null.
    .null_to_na = function(x) {
      if (!private$.has_null(x)) {
        return(x)
      }

      replace_null <- function(x) {
        if (is.null(x)) {
          return(NA)
        }
        # leave list-based classes (data.frame, POSIXlt...) alone
        if (is.list(x) && length(x) > 0 && (!is.object(x) || inherits(x, "AsIs"))) {
          x[] <- lapply(x, replace_null)
        }
        x
      }

      replace_null(x)
    },

    # whether a nested list contains a NULL at any depth. Called before each
    # write, hence the level by level (vectorised) traversal: it is much cheaper
    # than visiting every value with a recursive function.
    .has_null = function(x) {
      while (length(x) > 0) {
        if (any(vapply(x[lengths(x) == 0], is.null, logical(1)))) {
          return(TRUE)
        }
        x <- x[vapply(x, is.list, logical(1))]
        # skip list-based classes, like replace_null() does in .null_to_na()
        is_classed <- vapply(x, is.object, logical(1))
        if (any(is_classed)) {
          is_classed[is_classed] <- !vapply(x[is_classed], inherits, logical(1), "AsIs")
          x <- x[!is_classed]
        }
        x <- unlist(x, recursive = FALSE, use.names = FALSE)
      }
      FALSE
    },

    .read_data = function() {
      if (file.exists(private$.resolved_path)) {

        private$.data <- private$.read_json(private$.resolved_path)

        if (private$.verbose) {
          cli::cli_alert_info(
            "JSON DB already available, reading from {private$.file_path}"
          )
        }

      } else {
        private$.data <- list()

        if (private$.verbose) {
          cli::cli_alert_info(
            "JSON DB not found, initializing empty data object"
          )
        }
      }
    },

    .write_data = function() {

      if (private$.in_transaction) {
        private$.pending_write <- TRUE
        return(invisible(NULL))
      }

      private$.write_json(private$.resolved_path)

      if (private$.verbose) {
        cli::cli_alert_success("{basename(private$.file_path)} successfully updated")
      }
    },

    .ensure_key = function(key) {
      if (!key %in% names(private$.data)) {
        private$.data[[key]] <- list()
      }
    },

    .check_collection = function(collection) {
      if (!collection %in% names(private$.data)) {
        rlang::abort(sprintf("Error: Collection '%s' does not exist.", collection))
      }
    },

    .has_key = function(collection, key) {
      any(vapply(private$.data[[collection]], function(item) {
        key %in% names(item)
      }, logical(1)))
    },

    .check_key = function(collection, key) {
      if (!private$.has_key(collection, key)) {
        rlang::abort(sprintf("Error: Key '%s' does not exist in collection '%s'.", key, collection))
      }
    },

    .check_named_list = function(x, arg) {
      if (!is.list(x) || is.null(names(x)) || !all(nzchar(names(x)))) {
        rlang::abort(sprintf("Error: '%s' must be a named list with valid field names.", arg))
      }
    },

    .check_flag = function(x, arg) {
      if (!isTRUE(x) && !isFALSE(x)) {
        rlang::abort(sprintf("Error: '%s' must be TRUE or FALSE.", arg))
      }
    },

    # merge 'new' into 'old'. Only named lists (JSON objects) are merged
    # recursively: anything else, unnamed lists (JSON arrays) included, is
    # replaced as a whole. utils::modifyList() silently ignores unnamed lists and
    # purrr::list_modify() merges them by position.
    # A NULL in 'new' removes the key, unless keep_null = TRUE.
    .merge_lists = function(old, new, keep_null = FALSE) {
      is_object <- function(x) {
        is.list(x) && !is.object(x) && length(x) > 0 && !is.null(names(x))
      }

      for (key in names(new)) {
        value <- new[[key]]
        if (is_object(old[[key]]) && is_object(value)) {
          value <- private$.merge_lists(old[[key]], value, keep_null)
        }
        if (is.null(value) && !keep_null) {
          old[[key]] <- NULL
        } else {
          old[key] <- list(value)
        }
      }

      old
    },

    .maybe_commit = function() {
      if (private$.auto_commit) {
        private$.write_data()
      }
    },

    # merge the collection's default values (if any) into a record and
    # validate the result against the collection's schema (if any)
    .prepare_record = function(collection, record) {
      default_values <- private$.default_values[[collection]]

      if (!is.null(default_values)) {
        record <- private$.merge_lists(default_values, record, keep_null = TRUE)
      }

      private$.validate_record(collection, record)

      record
    },

    # merge new_data into the records at the given indices. Every updated
    # record is validated against the schema before anything is modified.
    .update_indices = function(collection, index, new_data) {
      updated <- lapply(private$.data[[collection]][index], function(record) {
        private$.merge_lists(record, new_data)
      })

      for (record in updated) {
        private$.validate_record(collection, record)
      }

      private$.data[[collection]][index] <- updated
    },

    .data_frame_to_records = function(df) {
      columns <- lapply(df, function(column) {
        if (is.factor(column)) as.character(column) else column
      })

      lapply(seq_len(nrow(df)), function(i) {
        lapply(columns, function(column) column[[i]])
      })
    },

    .find_index_by_key = function(collection, key, value) {
      private$.check_collection(collection)
      private$.check_key(collection, key)
      which(vapply(private$.data[[collection]], function(item) {
        isTRUE(tryCatch(item[[key]] == value, error = function(e) FALSE))
      }, logical(1)))
    },

    # return the indices of the records of a collection satisfying a
    # condition string. NULL or "" matches every record.
    .match_condition = function(collection, condition, env) {
      records <- private$.data[[collection]]

      if (is.null(condition) || identical(condition, "")) {
        return(seq_along(records))
      }

      if (!is.character(condition) || length(condition) != 1) {
        rlang::abort("Error: 'condition' must be a single character string.")
      }

      eval_error <- function(e) {
        rlang::abort(sprintf("Error in evaluating condition: '%s'", condition))
      }

      expr <- tryCatch(rlang::parse_expr(condition), error = eval_error)

      # keys present somewhere in the collection but missing from (or null in)
      # a given record are exposed as NA, so ragged records simply don't match
      collection_keys <- unique(unlist(lapply(records, names)))

      matches <- vapply(records, function(record) {
        missing_keys <- setdiff(collection_keys, names(record))
        null_keys <- names(record)[vapply(record, is.null, logical(1))]
        record[c(missing_keys, null_keys)] <- NA
        result <- tryCatch(
          rlang::eval_tidy(expr, data = record, env = env),
          error = eval_error
        )
        isTRUE(result)
      }, logical(1))

      which(matches)
    },

    # order records by one or several keys. Records missing a key
    # (or holding a non scalar value) are placed last.
    .sort_records = function(records, sort_by, decreasing) {
      if (length(records) < 2) {
        return(records)
      }

      sort_values <- lapply(sort_by, function(key) {
        unlist(lapply(records, function(record) {
          value <- record[[key]]
          if (is.null(value) || is.list(value) || length(value) != 1) NA else value
        }))
      })

      ordering <- do.call(
        order,
        c(
          unname(sort_values),
          list(decreasing = decreasing, na.last = TRUE, method = "radix")
        )
      )

      records[ordering]
    }
  )
)

