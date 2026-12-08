# create a database, optionally from existing JSON, deleted when the test ends
local_db <- function(json = NULL, ..., env = parent.frame()) {
  path <- tempfile(fileext = ".json")
  if (!is.null(json)) writeLines(json, path)
  do.call(on.exit, list(substitute(unlink(path), list(path = path)), add = TRUE), envir = env)
  list(db = rlowdb$new(path, ...), path = path)
}

read_raw <- function(path) paste(readLines(path, warn = FALSE), collapse = "")

# ---- JSON round trip ---------------------------------------------------------

test_that("existing JSON is written back unchanged", {
  json <- paste0(
    '{"u":[{"id":1,"null":null,"arr1":["a"],"num1":[1],"arr":["a","b"],',
    '"empty":[],"obj":{},"nested":{"x":null,"y":[null],"z":[true]}}]}'
  )
  x <- local_db(json)

  x$db$commit()
  expect_equal(read_raw(x$path), json)

  # and it is stable over several read/write cycles
  x$db$reload()$commit()
  expect_equal(read_raw(x$path), json)
})

test_that("NA and NULL values are stored as null and survive a reload", {
  x <- local_db()
  x$db$insert("u", list(id = 1L, a = NA, b = NULL, c = NA_character_))
  expected <- '{"u":[{"id":1,"a":null,"b":null,"c":null}]}'

  expect_equal(read_raw(x$path), expected)
  x$db$reload()$commit()
  expect_equal(read_raw(x$path), expected)
})

test_that("backup and restore preserve nulls and single element arrays", {
  json <- '{"u":[{"id":1,"x":null,"tags":["a"]}]}'
  x <- local_db(json)
  backup <- tempfile(fileext = ".json")
  on.exit(unlink(backup), add = TRUE)

  x$db$backup(backup)
  expect_equal(read_raw(backup), json)

  x$db$drop_all()
  x$db$restore(backup)
  expect_equal(read_raw(x$path), json)
})

test_that("list-based classes can be stored next to null values", {
  x <- local_db()
  x$db$insert("u", list(
    id = 1L,
    df = data.frame(a = 1:2),
    at = as.POSIXlt("2024-01-02 03:04:05", tz = "UTC"),
    none = NULL
  ))

  record <- x$db$reload()$get_data_collection("u")[[1]]
  expect_equal(record$df, list(list(a = 1L), list(a = 2L)))
  expect_true("none" %in% names(record))
  expect_null(record$none)
})

test_that("single element arrays behave like regular values", {
  x <- local_db('{"u":[{"id":1,"tags":["a"]},{"id":2,"tags":["b"]}]}')
  db <- x$db
  db$set_schema("u", list(tags = "character"))

  expect_length(db$find("u", "tags", "a"), 1)
  expect_length(db$query("u", "tags == 'b'"), 1)
  expect_length(db$search("u", "tags", "a"), 1)
  expect_no_error(db$update("u", "id", 1, list(name = "Alice")))

  db$set_schema("u", list(tags = "numeric"))
  expect_error(db$update("u", "id", 1, list(name = "Bob")), "got 'character'")
})

test_that("null values are treated as NA by query()", {
  x <- local_db('{"u":[{"id":1,"age":null},{"id":2,"age":30},{"id":3}]}')

  ids <- function(records) vapply(records, function(r) r$id, integer(1))
  expect_equal(ids(x$db$query("u", "is.na(age)")), c(1L, 3L))
  expect_equal(ids(x$db$query("u", "age > 20")), 2L)
  # the returned records themselves are not altered
  expect_null(x$db$query("u", "id == 1")[[1]]$age)
})

test_that("a JSON file that is not an object of collections is rejected", {
  expect_error(local_db("[1, 2]"), "not a valid database")
  expect_error(local_db('"text"'), "not a valid database")

  # an empty array is what an empty database used to be written as
  expect_length(local_db("[]")$db$get_data(), 0)

  # an invalid backup must not wipe the current database
  x <- local_db('{"u":[{"id":1}]}')
  backup <- tempfile(fileext = ".json")
  on.exit(unlink(backup), add = TRUE)
  writeLines("[1, 2]", backup)

  expect_error(x$db$restore(backup), "not a valid database")
  expect_equal(x$db$count("u"), 1)
  expect_equal(read_raw(x$path), '{"u":[{"id":1}]}')
})

# ---- merging -----------------------------------------------------------------

test_that("update replaces unnamed lists and merges named lists", {
  x <- local_db()
  db <- x$db
  db$insert("u", list(
    id = 1,
    tags = list("a", "b"),
    address = list(city = "Algiers", zip = "16000")
  ))

  db$update("u", "id", 1, list(tags = list("c")))
  db$update_where("u", "id == 1", list(address = list(city = "Hamburg")))

  record <- db$find("u", "id", 1)[[1]]
  expect_equal(record$tags, list("c"))
  expect_equal(record$address, list(city = "Hamburg", zip = "16000"))

  # an empty list empties the array, NULL removes the key
  db$update("u", "id", 1, list(tags = list(), address = NULL))
  record <- db$find("u", "id", 1)[[1]]
  expect_equal(record$tags, list())
  expect_named(record, c("id", "tags"))
})

test_that("default values are not mixed with the arrays of a record", {
  x <- local_db(default_values = list(u = list(tags = list("x", "y"), opt = list(a = 1, b = 2))))
  x$db$insert("u", list(tags = list("z"), opt = list(a = 9)))

  record <- x$db$get_data_collection("u")[[1]]
  expect_equal(record$tags, list("z"))
  expect_equal(record$opt, list(a = 9, b = 2))
})

test_that("insert_default_values handles arrays and respects the schema", {
  x <- local_db()
  db <- x$db
  db$bulk_insert("u", list(list(id = 1, tags = list("a", "b")), list(id = 2)))

  db$insert_default_values("u", list(tags = list("d")))
  expect_equal(db$get_data_key("u", "tags"), list(list("a", "b"), list("d")))

  db$insert_default_values("u", list(tags = list("e")), replace_existing = TRUE)
  expect_equal(db$find("u", "id", 1)[[1]]$tags, list("e"))

  db$set_schema("u", list(id = "numeric"))
  before <- db$get_data()
  expect_error(
    db$insert_default_values("u", list(id = "one"), replace_existing = TRUE),
    "Key 'id' must be type 'numeric'"
  )
  expect_equal(db$get_data(), before)
})

# ---- upsert and find ---------------------------------------------------------

test_that("upsert does not duplicate the key when new_data contains it", {
  x <- local_db()
  x$db$insert("u", list(id = 1L))
  x$db$upsert("u", "id", 2L, list(id = 2L, name = "Bob"))

  expect_equal(read_raw(x$path), '{"u":[{"id":1},{"id":2,"name":"Bob"}]}')
})

test_that("upsert updates, inserts, and works on an empty collection", {
  x <- local_db()
  db <- x$db
  expect_error(db$upsert("u", "id", 1, list(name = "A")), "Collection 'u' does not exist")

  db$insert("u", list(id = 99))
  db$clear("u")

  db$upsert("u", "id", 1, list(name = "Alice"))
  expect_equal(db$get_data_collection("u"), list(list(id = 1, name = "Alice")))
  db$upsert("u", "id", 1, list(name = "Alicia"))
  expect_equal(db$get_data_collection("u"), list(list(id = 1, name = "Alicia")))

  # an unknown key is still an error in a non-empty collection
  expect_error(db$upsert("u", "idd", 1, list(name = "B")), "Key 'idd' does not exist")
})

test_that("find does not evaluate the searched value as code", {
  x <- local_db()
  x$db$insert("u", list(name = "Alice"))

  expect_message(
    res <- x$db$find("u", "name", "{stop('evaluated')}"),
    "{stop('evaluated')}",
    fixed = TRUE
  )
  expect_equal(res, list())
})

# ---- schema ------------------------------------------------------------------

test_that("the 'numeric' type accepts integers", {
  x <- local_db('{"u":[{"id":1,"name":"a"}]}')
  db <- x$db
  db$set_schema("u", list(id = "numeric"))

  db$update("u", "id", 1, list(name = "b"))
  db$insert("u", list(id = 2L))
  db$insert("u", list(id = 3.5))
  expect_equal(db$count("u"), 3)

  # the opposite is not true
  db$set_schema("u", list(id = "integer"))
  expect_error(db$insert("u", list(id = 1.5)), "must be type 'integer'")
})

test_that("allowed values work with NULL, vectors and a single allowed value", {
  x <- local_db()
  db <- x$db
  db$set_schema("u", list(role = c("admin", "guest")))

  db$insert("u", list(role = "admin"))
  db$insert("u", list(role = c("admin", "guest")))
  expect_error(db$insert("u", list(role = "other")), "must be one of: admin, guest")
  expect_error(db$insert("u", list(role = NULL)), "must be one of: admin, guest")
  expect_error(db$insert("u", list(role = c("admin", "other"))), "must be one of")
  expect_equal(db$count("u"), 2)

  db$set_schema("v", list(version = 1))
  db$insert("v", list(version = 1))
  expect_error(db$insert("v", list(version = 2)), "must be one of: 1")
})

test_that("rename_collection carries the schema and default values over", {
  x <- local_db(default_values = list(u = list(active = TRUE)))
  db <- x$db
  db$set_schema("u", list(id = "numeric"))
  db$insert("u", list(id = 1))

  db$rename_collection("u", "v")

  expect_null(db$get_schema("u"))
  expect_error(db$insert("v", list(id = "bad")), "must be type 'numeric'")
  db$insert("v", list(id = 2))
  expect_true(db$find("v", "id", 2)[[1]]$active)
})

# ---- transactions ------------------------------------------------------------

test_that("a failed transaction rolls back the schema and default values", {
  x <- local_db(default_values = list(u = list(active = TRUE)))
  db <- x$db
  db$set_schema("u", list(id = "numeric"))
  db$insert("u", list(id = 1))

  expect_error(db$transaction(function() {
    db$rename_key("u", "id", "key")
    db$remove_key("u", "active")
    stop("boom")
  }), "boom")

  expect_named(db$get_schema("u"), "id")
  db$insert("u", list(id = 2))
  expect_true(db$find("u", "id", 2)[[1]]$active)
})

test_that("commit() within a transaction is deferred until it succeeds", {
  x <- suppressMessages(local_db('{"u":[{"id":1}]}', auto_commit = FALSE))
  db <- x$db

  expect_error(db$transaction(function() {
    db$insert("u", list(id = 2L))
    db$commit()
    stop("boom")
  }), "boom")
  expect_equal(read_raw(x$path), '{"u":[{"id":1}]}')

  # the aborted commit must not leak into the next transaction
  db$transaction(function() db$insert("u", list(id = 3L)))
  expect_equal(read_raw(x$path), '{"u":[{"id":1}]}')

  db$transaction(function() {
    db$commit()
    db$insert("u", list(id = 4L))
  })
  expect_equal(read_raw(x$path), '{"u":[{"id":1},{"id":3},{"id":4}]}')
})

test_that("nested transactions are written by the outermost one", {
  x <- local_db('{"u":[{"id":1}]}')
  db <- x$db

  expect_error(db$transaction(function() {
    db$transaction(function() db$insert("u", list(id = 2L)))
    stop("outer")
  }), "outer")
  expect_equal(db$count("u"), 1)
  expect_equal(read_raw(x$path), '{"u":[{"id":1}]}')

  db$transaction(function() {
    db$insert("u", list(id = 3L))
    try(db$transaction(function() {
      db$insert("u", list(id = 4L))
      stop("inner")
    }), silent = TRUE)
  })
  expect_equal(read_raw(x$path), '{"u":[{"id":1},{"id":3}]}')
})

test_that("an interrupted transaction is rolled back", {
  x <- local_db('{"u":[{"id":1}]}')
  db <- x$db

  interrupted <- tryCatch(
    db$transaction(function() {
      db$insert("u", list(id = 2L))
      stop(structure(class = c("interrupt", "condition"), list(message = "", call = NULL)))
    }),
    interrupt = function(e) TRUE
  )

  expect_true(interrupted)
  expect_equal(db$count("u"), 1)

  # writes are enabled again
  db$insert("u", list(id = 3L))
  expect_equal(read_raw(x$path), '{"u":[{"id":1},{"id":3}]}')
})

test_that("a transaction that can't be written is rolled back", {
  db <- rlowdb$new(file.path(tempfile("missing_dir"), "db.json"))

  expect_error(db$transaction(function() db$insert("u", list(id = 1))))
  expect_false(db$exists_collection("u"))
})

# ---- other methods -----------------------------------------------------------

test_that("count_values handles nulls and rejects non scalar values", {
  x <- local_db('{"u":[{"a":"x","b":[1,2]},{"a":null,"b":1},{"a":"x","b":1}]}')

  expect_equal(as.vector(x$db$count_values("u", "a")), c(2L, 1L))
  expect_error(x$db$count_values("u", "b"), "non scalar values")
})

test_that("sample_records validates n and handles empty collections", {
  x <- local_db('{"u":[{"id":1},{"id":2}],"empty":[]}')
  db <- x$db

  for (n in list(0, 2.5, NA_real_, Inf, c(1, 2), "1")) {
    expect_error(db$sample_records("u", n), "'n' must be a positive integer")
  }
  expect_equal(db$sample_records("empty", 2, replace = TRUE), list())
  expect_warning(res <- db$sample_records("empty", 2), "Returning all records")
  expect_equal(res, list())
})

test_that("sample_records with a seed leaves the session's RNG untouched", {
  x <- local_db('{"u":[{"id":1},{"id":2}]}')

  set.seed(1)
  expected <- runif(1)
  set.seed(1)
  x$db$sample_records("u", 1, seed = 42)
  expect_equal(runif(1), expected)
})

test_that("commit and setters validate their input and can be chained", {
  x <- local_db()
  db <- x$db

  expect_identical(suppressMessages(db$set_verbose(TRUE)$set_verbose(FALSE)), db)
  db$set_auto_commit(FALSE)$insert("u", list(id = 1L))
  expect_false(file.exists(x$path))
  expect_identical(db$commit(), db)
  expect_true(file.exists(x$path))

  expect_error(db$set_auto_commit("yes"), "'auto_commit' must be TRUE or FALSE")
  expect_error(db$set_verbose(NA), "'verbose' must be TRUE or FALSE")
})

test_that("find accepts several values", {
  x <- local_db('{"u":[{"id":1},{"id":2},{"id":3},{"name":"no id"}]}')
  db <- x$db

  # in the order of the collection, without duplicates
  expect_equal(db$find("u", "id", c(3, 1, 1, 99)), list(list(id = 1L), list(id = 3L)))
  expect_message(res <- db$find("u", "id", c(98, 99)), "No record found")
  expect_equal(res, list())
  expect_message(res <- db$find("u", "id", NULL), "No record found")
  expect_equal(res, list())
  expect_error(db$find("u", "nope", c(1, 2)), "Key 'nope' does not exist")
})

# ---- large integers ----------------------------------------------------------

test_that("large integers are read as numbers when they can be exact", {
  x <- local_db(paste0(
    '{"u":[{"id":1,"ts":1700000000000,"txt":"1700000000000","arr":[1,1700000000000]},',
    '{"id":2,"ts":999999999999,"one":[1700000000000],"none":null}]}'
  ))
  db <- x$db

  first <- db$get_data_collection("u")[[1]]
  expect_identical(first$id, 1L)
  expect_identical(first$ts, 1700000000000)
  expect_identical(first$txt, "1700000000000")
  expect_equal(first$arr, c(1, 1700000000000))
  expect_length(db$query("u", "ts > 1000000000000"), 1)

  # nothing else is affected
  second <- db$get_data_collection("u")[[2]]
  expect_named(second, c("id", "ts", "one", "none"))
  expect_null(second$none)
  db$commit()
  expect_match(read_raw(x$path), '"one":[1700000000000.0],"none":null', fixed = TRUE)
})

test_that("integers that can't be exact are kept as strings", {
  x <- local_db('{"u":[{"a":9007199254740993,"b":[1700000000000,9007199254740993],"c":9007199254740991}]}')

  record <- x$db$get_data_collection("u")[[1]]
  expect_identical(record$a, "9007199254740993")
  expect_identical(record$b, c("1700000000000", "9007199254740993"))
  expect_identical(record$c, 9007199254740991)
})

# ---- file handling -----------------------------------------------------------

local_dir <- function(env = parent.frame()) {
  dir <- tempfile("rlowdb")
  dir.create(dir)
  do.call(
    on.exit,
    list(substitute(unlink(dir, recursive = TRUE), list(dir = dir)), add = TRUE),
    envir = env
  )
  normalizePath(dir)
}

test_that("changing the working directory does not move the database", {
  dir <- local_dir()
  dir.create(file.path(dir, "other"))
  old <- setwd(dir)
  on.exit(setwd(old), add = TRUE, after = FALSE)

  db <- rlowdb$new("db.json")
  later <- rlowdb$new(file.path("later", "db.json"))
  setwd("other")
  db$insert("u", list(id = 1L))

  expect_true(file.exists(file.path(dir, "db.json")))
  expect_length(list.files(file.path(dir, "other")), 0)
  expect_equal(db$reload()$count("u"), 1)

  # also when the directory is created after the object
  dir.create(file.path(dir, "later"))
  later$insert("u", list(id = 1L))
  expect_true(file.exists(file.path(dir, "later", "db.json")))
})

test_that("writing leaves no temporary file behind", {
  dir <- local_dir()
  db <- rlowdb$new(file.path(dir, "db.json"))
  db$insert("u", list(id = 1L))
  db$insert("u", list(id = 2L))
  db$backup(file.path(dir, "backup.json"))

  expect_setequal(
    list.files(dir, all.files = TRUE, no.. = TRUE),
    c("db.json", "backup.json")
  )
})

test_that("a failed write leaves the existing file intact", {
  dir <- local_dir()
  path <- file.path(dir, "db.json")
  db <- rlowdb$new(path)
  db$insert("u", list(id = 1L))

  # simulate a crash halfway through the write
  local_mocked_bindings(
    write_json_file = function(x, filename, ...) {
      cat('{"u":[{"id"', file = filename)
      stop("disk full")
    },
    .package = "yyjsonr"
  )
  expect_error(db$insert("u", list(id = 2L)), "disk full")

  expect_equal(read_raw(path), '{"u":[{"id":1}]}')
  expect_equal(list.files(dir, all.files = TRUE, no.. = TRUE), "db.json")
})

test_that("permissions and symbolic links are preserved", {
  skip_on_os("windows")
  dir <- local_dir()
  path <- file.path(dir, "db.json")
  link <- file.path(dir, "link.json")
  writeLines('{"u":[{"id":1}]}', path)
  Sys.chmod(path, "600")
  file.symlink(path, link)

  rlowdb$new(link)$insert("u", list(id = 2L))

  expect_equal(Sys.readlink(link), path)
  expect_equal(read_raw(path), '{"u":[{"id":1},{"id":2}]}')
  expect_equal(format(file.mode(path)), "600")

  # a link whose target does not exist yet
  dangling <- file.path(dir, "dangling.json")
  file.symlink(file.path(dir, "new.json"), dangling)
  rlowdb$new(dangling)$insert("u", list(id = 1L))
  expect_equal(Sys.readlink(dangling), file.path(dir, "new.json"))
  expect_true(file.exists(file.path(dir, "new.json")))
})

test_that("a read-only file is not replaced", {
  skip_on_os("windows")
  dir <- local_dir()
  path <- file.path(dir, "db.json")
  writeLines('{"u":[{"id":1}]}', path)
  Sys.chmod(path, "444")
  skip_if(file.access(path, 2) == 0, "running as a privileged user")

  expect_error(rlowdb$new(path)$insert("u", list(id = 2L)))
  expect_equal(read_raw(path), '{"u":[{"id":1}]}')
})
