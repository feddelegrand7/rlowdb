new_db <- function(...) {
  path <- tempfile(fileext = ".json")
  list(db = rlowdb$new(path, ...), path = path)
}

read_file <- function(path) {
  yyjsonr::read_json_file(
    path,
    opts = list(obj_of_arrs_to_df = FALSE, arr_of_objs_to_df = FALSE)
  )
}

test_that("search respects ignore.case and supports fixed", {
  x <- new_db()
  db <- x$db
  db$bulk_insert("users", list(
    list(id = 1, name = "Alice"),
    list(id = 2, name = "alice"),
    list(id = 3, name = "A.B")
  ))

  expect_length(db$search("users", "name", "Alice"), 1)
  expect_length(db$search("users", "name", "alice", ignore.case = TRUE), 2)

  # regex: "A." matches "Alice" and "A.B"
  expect_length(db$search("users", "name", "A."), 2)
  # literal: only "A.B"
  res <- db$search("users", "name", "A.", fixed = TRUE)
  expect_length(res, 1)
  expect_equal(res[[1]]$id, 3)
  # literal + case insensitive
  expect_length(db$search("users", "name", "a.b", fixed = TRUE, ignore.case = TRUE), 1)

  unlink(x$path)
})

test_that("search, find, exists_value and update tolerate records missing the key", {
  x <- new_db()
  db <- x$db
  db$bulk_insert("users", list(
    list(id = 1, name = "Alice"),
    list(id = 2),
    list(id = 3, name = "Bob")
  ))

  expect_length(db$search("users", "name", "Bob"), 1)
  expect_length(db$find("users", "name", "Alice"), 1)
  expect_true(db$exists_value("users", "name", "Bob"))
  expect_false(db$exists_value("users", "name", "Nobody"))

  db$update("users", "name", "Bob", list(age = 40))
  expect_equal(db$find("users", "id", 3)[[1]]$age, 40)

  db$delete("users", "name", "Alice")
  expect_equal(db$count("users"), 2)

  unlink(x$path)
})

test_that("exists_key works on an empty collection", {
  x <- new_db()
  db <- x$db
  db$insert("users", list(id = 1))
  db$clear("users")

  expect_false(db$exists_key("users", "id"))
  expect_error(db$find("users", "id", 1), "Key 'id' does not exist")

  unlink(x$path)
})

test_that("a failed transaction leaves the JSON file untouched", {
  x <- new_db()
  db <- x$db
  db$insert("users", list(id = 1))

  expect_error(
    db$transaction(function() {
      db$insert("users", list(id = 2))
      db$insert("users", list(id = 3))
      stop("boom")
    }),
    "Transaction failed: boom"
  )

  expect_equal(db$count("users"), 1)
  expect_length(read_file(x$path)$users, 1)

  # auto_commit is restored after the transaction
  db$insert("users", list(id = 4))
  expect_length(read_file(x$path)$users, 2)

  # a successful transaction is written to the file
  db$transaction(function() {
    db$insert("users", list(id = 5))
    db$insert("users", list(id = 6))
  })
  expect_length(read_file(x$path)$users, 4)

  unlink(x$path)
})

test_that("a transaction does not commit when auto_commit is FALSE", {
  x <- suppressMessages(new_db(auto_commit = FALSE))
  db <- x$db

  db$transaction(function() {
    db$insert("users", list(id = 1))
  })

  expect_equal(db$count("users"), 1)
  expect_false(file.exists(x$path))

  db$commit()
  expect_length(read_file(x$path)$users, 1)

  unlink(x$path)
})

test_that("update validates the merged record against the schema", {
  x <- new_db()
  db <- x$db
  db$set_schema("users", list(
    id = "numeric",
    name = function(x) is.character(x) && nchar(x) > 0
  ))
  db$insert("users", list(id = 1, name = "Alice"))

  # partial update of a valid field is allowed
  db$update("users", "id", 1, list(name = "Alicia"))
  expect_equal(db$find("users", "id", 1)[[1]]$name, "Alicia")

  # invalid update is rejected and nothing changes
  expect_error(db$update("users", "id", 1, list(name = "")), "Key 'name' failed validation")
  expect_equal(db$find("users", "id", 1)[[1]]$name, "Alicia")

  unlink(x$path)
})

test_that("bulk_insert validates every record against the schema (all-or-nothing)", {
  x <- new_db()
  db <- x$db
  db$set_schema("users", list(id = "numeric"))

  expect_error(
    db$bulk_insert("users", list(list(id = 1), list(id = "two"))),
    "Key 'id' must be type 'numeric'"
  )
  expect_false(db$exists_collection("users"))

  db$bulk_insert("users", list(list(id = 1), list(id = 2)))
  expect_equal(db$count("users"), 2)

  unlink(x$path)
})

test_that("bulk_insert applies default values", {
  x <- new_db(default_values = list(users = list(active = TRUE)))
  db <- x$db

  db$bulk_insert("users", list(list(id = 1), list(id = 2, active = FALSE)))

  users <- db$get_data_collection("users")
  expect_true(users[[1]]$active)
  expect_false(users[[2]]$active)

  unlink(x$path)
})

test_that("default values can satisfy required schema fields", {
  x <- new_db(default_values = list(users = list(role = "guest")))
  db <- x$db
  db$set_schema("users", list(role = "character"))

  db$insert("users", list(id = 1))
  expect_equal(db$get_data_collection("users")[[1]]$role, "guest")

  unlink(x$path)
})

test_that("bulk_insert keeps the collection a JSON array with named input", {
  x <- new_db()
  db <- x$db
  db$bulk_insert("users", list(a = list(id = 1), b = list(id = 2)))

  expect_null(names(db$get_data_collection("users")))
  db$reload()
  expect_equal(db$count("users"), 2)

  unlink(x$path)
})

test_that("get_schema works before the collection exists", {
  x <- new_db()
  db <- x$db

  expect_null(db$get_schema("cars"))
  db$set_schema("cars", list(brand = "character"))
  expect_equal(names(db$get_schema("cars")), "brand")

  unlink(x$path)
})

test_that("clone_collection does not overwrite unless asked", {
  x <- new_db()
  db <- x$db
  db$insert("users", list(id = 1))
  db$insert("archive", list(id = 99))

  expect_error(db$clone_collection("users", "archive"), "already exists")
  expect_equal(db$get_data_collection("archive")[[1]]$id, 99)

  db$clone_collection("users", "archive", overwrite = TRUE)
  expect_equal(db$get_data_collection("archive")[[1]]$id, 1)

  unlink(x$path)
})
