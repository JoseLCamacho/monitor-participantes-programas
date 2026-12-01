base_prueba <- function() {
  dplyr::tibble(
    Identificacion = c("1061234567", "1061234568", "1061999000", NA),
    Nombre         = c("ANA GOMEZ", "ANA GOMEZ", "LUIS PEREZ", "SIN CEDULA"),
    Programa       = c("A", "B", "A", "B"))
}

test_that("Mantener_ID1 reemplaza la cédula errónea y une a la persona", {
  dec <- dplyr::tibble(ID_1 = "1061234567", ID_2 = "1061234568", Decision_Analista = "Mantener_ID1")
  b <- aplicar_decisiones(base_prueba(), dec)
  expect_equal(sum(b$Identificacion == "1061234567", na.rm = TRUE), 2)
  conteo <- contar_participantes(b)
  expect_equal(nrow(conteo), 3)
  expect_equal(conteo$Cantidad_Programas[which(conteo$Identificacion == "1061234567")], 2)
})

test_that("Personas_Distintas no cambia nada", {
  dec <- dplyr::tibble(ID_1 = "1061234567", ID_2 = "1061234568", Decision_Analista = "Personas_Distintas")
  expect_equal(aplicar_decisiones(base_prueba(), dec), base_prueba())
})

test_that("una decisión mal escrita detiene el proceso", {
  dec <- dplyr::tibble(ID_1 = "1", ID_2 = "2", Decision_Analista = "mantener id 1")
  expect_error(aplicar_decisiones(base_prueba(), dec), "no reconocidas")
})

test_that("las cédulas completadas por campo se cruzan por nombre y programa", {
  corr <- dplyr::tibble(Nombre = "SIN CEDULA", Programa = "B", Identificacion_Corregida = "1.099.888.777")
  b <- actualizar_ids_faltantes(base_prueba(), corr)
  expect_equal(b$Identificacion[4], "1099888777")
})

test_that("el semáforo marca revisión y pendientes", {
  conteo <- contar_participantes(base_prueba(), ids_en_revision = "1061234568")
  estados <- setNames(conteo$Estado_Verificacion, conteo$Nombre_Principal)
  expect_equal(sum(conteo$Estado_Verificacion == "En_Revision"), 1)
  expect_equal(unname(estados["SIN CEDULA"]), "Pendiente_Verificacion")
})

test_that("dos personas sin cédula no se cuentan como una sola", {
  b <- dplyr::tibble(Identificacion = c(NA, NA), Nombre = c("X", "Y"), Programa = "A")
  expect_equal(nrow(contar_participantes(b)), 2)
})
