setup_users <- function() {
  path <- tempfile(fileext = ".json")
  db <- rlowdb$new(path)
  db$bulk_insert("users", list(
    list(id = 1, name = "Alice", age = 30, city = "Algiers"),
    list(id = 2, name = "Bob", age = 25, city = "Hamburg"),
    list(id = 3, name = "Charlie", age = 35, city = "Algiers"),
    list(id = 4, name = "Dina", city = "Tokyo")
  ))
  list(db = db, path = path)
}

ids <- function(records) {
  vapply(records, function(r) r$id, numeric(1))
}

test_that("query supports sort_by, decreasing, limit and select", {
  x <- setup_users()
  db <- x$db

  # missing sort keys go last
  expect_equal(ids(db$query("users", sort_by = "age")), c(2, 1, 3, 4))
  expect_equal(ids(db$query("users", sort_by = "age", decreasing = TRUE)), c(3, 1, 2, 4))

  expect_equal(ids(db$query("users", "age > 20", sort_by = "age", limit = 2)), c(2, 1))
  expect_length(db$query("users", limit = 0), 0)

  # multiple sort keys with per-key direction
  expect_equal(
    ids(db$query("users", sort_by = c("city", "age"), decreasing = c(FALSE, TRUE))),
    c(3, 1, 2, 4)
  )

  res <- db$query("users", "id == 1", select = c("name", "id"))
  expect_equal(res[[1]], list(name = "Alice", id = 1))

  # unknown selected keys are ignored
  res <- db$query("users", "id == 4", select = c("name", "age"))
  expect_equal(res[[1]], list(name = "Dina"))

  expect_error(db$query("users", limit = -1), "'limit' must be")
  expect_error(db$query("users", sort_by = 1), "'sort_by' must be")
  expect_error(db$query("users", sort_by = "age", decreasing = c(TRUE, FALSE)), "'decreasing' must be")

  unlink(x$path)
})

test_that("query conditions can reference variables from the calling environment", {
  x <- setup_users()
  db <- x$db

  min_age <- 28
  expect_equal(ids(db$query("users", "age >= min_age")), c(1, 3))

  f <- function(threshold) db$query("users", "age > threshold")
  expect_equal(ids(f(30)), 3)

  # a key missing from a record behaves as NA
  expect_equal(ids(db$query("users", "is.na(age)")), 4)
  # a key missing from the whole collection is still an error
  expect_error(db$query("users", "nope > 1"), "Error in evaluating condition")

  unlink(x$path)
})

test_that("update_where updates every matching record", {
  x <- setup_users()
  db <- x$db

  db$update_where("users", "city == 'Algiers'", list(country = "Algeria"))
  res <- db$query("users", "country == 'Algeria'")
  expect_equal(ids(res), c(1, 3))

  # persisted
  db$reload()
  expect_equal(ids(db$query("users", "country == 'Algeria'")), c(1, 3))

  # no match: nothing happens
  expect_message(db$update_where("users", "age > 100", list(old = TRUE)), "nothing updated")
  expect_false(db$exists_key("users", "old"))

  expect_error(db$update_where("users", "age > 1", list(1)), "'new_data' must be a named list")
  expect_error(db$update_where("nope", "age > 1", list(a = 1)), "Collection 'nope' does not exist")

  unlink(x$path)
})

test_that("update_where respects the schema (all-or-nothing)", {
  x <- setup_users()
  db <- x$db
  db$set_schema("users", list(age = function(x) is.null(x) || x < 40))

  expect_error(db$update_where("users", "id <= 2", list(age = 50)), "failed validation")
  expect_equal(db$find("users", "id", 1)[[1]]$age, 30)

  unlink(x$path)
})

test_that("delete_where deletes every matching record", {
  x <- setup_users()
  db <- x$db

  db$delete_where("users", "age >= 30")
  expect_equal(ids(db$get_data_collection("users")), c(2, 4))

  expect_message(db$delete_where("users", "age > 100"), "nothing deleted")
  expect_equal(db$count("users"), 2)

  expect_error(db$delete_where("users", ""), "Use 'clear\\(\\)'")
  expect_error(db$delete_where("users", NULL), "Use 'clear\\(\\)'")

  unlink(x$path)
})

test_that("to_data_frame converts a collection, filling missing keys with NA", {
  x <- setup_users()
  db <- x$db

  df <- db$to_data_frame("users")
  expect_s3_class(df, "data.frame")
  expect_equal(dim(df), c(4, 4))
  expect_equal(names(df), c("id", "name", "age", "city"))
  expect_equal(df$age, c(30, 25, 35, NA))

  db$clear("users")
  expect_equal(nrow(db$to_data_frame("users")), 0)

  expect_error(db$to_data_frame("nope"), "Collection 'nope' does not exist")

  unlink(x$path)
})

test_that("bulk_insert accepts a data.frame", {
  path <- tempfile(fileext = ".json")
  db <- rlowdb$new(path)

  df <- data.frame(
    id = 1:3,
    species = factor(c("a", "b", "a")),
    value = c(1.5, NA, 3),
    stringsAsFactors = FALSE
  )

  db$bulk_insert("obs", df)

  records <- db$get_data_collection("obs")
  expect_length(records, 3)
  expect_equal(records[[2]]$species, "b")
  expect_type(records[[1]]$species, "character")

  # round trip
  back <- db$to_data_frame("obs")
  expect_equal(back$id, c(1, 2, 3))
  expect_equal(back$species, c("a", "b", "a"))

  expect_error(db$bulk_insert("obs", data.frame()), "non-empty")

  unlink(path)
})

test_that("distinct_values returns unique values, ignoring missing keys", {
  x <- setup_users()
  db <- x$db

  expect_equal(db$distinct_values("users", "city"), c("Algiers", "Hamburg", "Tokyo"))
  expect_equal(db$distinct_values("users", "age"), c(30, 25, 35))

  expect_error(db$distinct_values("users", "nope"), "Key 'nope' does not exist")

  unlink(x$path)
})

test_that("rename_key renames a key in every record", {
  x <- setup_users()
  db <- x$db

  db$rename_key("users", "city", "town")
  expect_false(db$exists_key("users", "city"))
  expect_equal(db$get_data_key("users", "town"), c("Algiers", "Hamburg", "Algiers", "Tokyo"))

  # records missing the key are left alone
  db$rename_key("users", "age", "years")
  expect_null(db$find("users", "id", 4)[[1]]$years)

  expect_error(db$rename_key("users", "name", "id"), "Key 'id' already exists")
  expect_error(db$rename_key("users", "nope", "x"), "Key 'nope' does not exist")

  db$reload()
  expect_true(db$exists_key("users", "town"))

  unlink(x$path)
})

test_that("remove_key removes a key from every record", {
  x <- setup_users()
  db <- x$db

  db$remove_key("users", "city")
  expect_equal(db$list_keys("users"), c("id", "name", "age"))

  db$reload()
  expect_false(db$exists_key("users", "city"))

  expect_error(db$remove_key("users", "city"), "Key 'city' does not exist")

  unlink(x$path)
})

test_that("rename_key and remove_key keep the schema and default values in sync", {
  path <- tempfile(fileext = ".json")
  db <- rlowdb$new(path, default_values = list(users = list(role = "guest")))
  db$set_schema("users", list(nm = "character"))
  db$insert("users", list(nm = "Alice"))

  db$rename_key("users", "nm", "name")
  expect_equal(names(db$get_schema("users")), "name")
  db$insert("users", list(name = "Bob"))
  expect_error(db$insert("users", list(name = 1)), "Key 'name' must be type 'character'")

  db$rename_key("users", "role", "profile")
  db$insert("users", list(name = "Charlie"))
  expect_equal(db$find("users", "name", "Charlie")[[1]]$profile, "guest")

  db$remove_key("users", "profile")
  db$insert("users", list(name = "Dina"))
  expect_false(db$exists_key("users", "profile"))

  db$remove_key("users", "name")
  expect_length(db$get_schema("users"), 0)

  unlink(path)
})
