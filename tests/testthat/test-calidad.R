base_prueba <- function() {
  dplyr::tibble(
    Identificacion = c("1061234567", "1061234568", "1.061.999.000", "1061999000", "", "CC12", "1070000000", "1070000000"),
    Nombre         = c("Ana Gómez", "ANA GOMEZ", "Luis  Pérez", "LUIS PEREZ", "Sin Cedula", "Otro", "MARIA RUIZ", "PEDRO RUIZ"),
    Programa       = c("A", "B", "A", "B", "A", "B", "A", "B")
  ) |> estandarizar()
}

test_that("estandarizar quita tildes, espacios y puntos de la cédula", {
  b <- base_prueba()
  expect_equal(b$Nombre[1], "ANA GOMEZ")
  expect_equal(b$Nombre[3], "LUIS PEREZ")
  expect_equal(b$Identificacion[3], "1061999000")
})

test_that("es_id_invalido detecta vacíos, letras y cédulas cortas", {
  expect_equal(es_id_invalido(c("1061234567", "", NA, "0", "CC12", "123", "NA")),
               c(FALSE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE))
})

test_that("detecta el error de digitación y no compara una cédula consigo misma", {
  ids <- resumir_ids(base_prueba())
  e <- detectar_errores_digitacion(ids, max_dist = 1)
  expect_equal(nrow(e), 1)
  expect_equal(c(e$ID_1, e$ID_2), c("1061234567", "1061234568"))
  expect_equal(e$Similitud_Nombres, 1)
})

test_that("un par sospechoso aparece una sola vez (A-B y B-A)", {
  ids <- resumir_ids(dplyr::tibble(Identificacion = c("1111111111", "1111111112"),
                                   Nombre = c("X", "Y"), Programa = "A"))
  expect_equal(nrow(detectar_errores_digitacion(ids, 2)), 1)
})

test_that("detecta cédulas compartidas por personas distintas", {
  comp <- detectar_ids_compartidos(resumir_ids(base_prueba()))
  expect_equal(comp$ID_1, "1070000000")
})

test_that("los registros sin cédula válida van al archivo de campo", {
  expect_equal(nrow(detectar_ids_invalidos(base_prueba())), 2)
})
