# ==============================================================================
# Calidad de datos: estandarización y detección de casos sospechosos
# ==============================================================================

# Mayúsculas, sin tildes y sin espacios sobrantes en el nombre; la cédula queda solo
# con dígitos (se quitan puntos, comas y espacios: "1.061.234.567" -> "1061234567").
estandarizar <- function(base) {
  base |>
    dplyr::mutate(
      Nombre = stringr::str_squish(toupper(stringi::stri_trans_general(Nombre, "Latin-ASCII"))),
      Identificacion = stringr::str_remove_all(stringr::str_trim(Identificacion), "[.,\\s]")
    )
}

# TRUE si la cédula está vacía, no es numérica o es demasiado corta
es_id_invalido <- function(id, largo_minimo = 5) {
  is.na(id) | id == "" | id == "0" | toupper(id) == "NA" |
    !grepl("^[0-9]+$", id) | nchar(id) < largo_minimo
}

# Una fila por cédula válida, con los nombres y programas asociados
resumir_ids <- function(base, largo_minimo = 5) {
  base |>
    dplyr::filter(!es_id_invalido(Identificacion, largo_minimo)) |>
    dplyr::group_by(Identificacion) |>
    dplyr::summarise(Veces_Aparece     = dplyr::n(),
                     Cantidad_Nombres  = dplyr::n_distinct(Nombre),
                     Nombres_Asociados = paste(sort(unique(Nombre)), collapse = " | "),
                     Programas         = paste(sort(unique(Programa)), collapse = ", "),
                     .groups = "drop")
}

# Posibles errores de digitación: pares de cédulas distintas a <= max_dist cambios
# (distancia de Levenshtein). Se compara cada cédula que aparece una sola vez contra
# todas las demás, solo dentro de longitudes parecidas para no hacer comparaciones inútiles.
detectar_errores_digitacion <- function(ids, max_dist = 2) {
  vacio <- dplyr::tibble(ID_1 = character(), ID_2 = character(), Nombres_ID_1 = character(),
                         Nombres_ID_2 = character(), Distancia = integer(),
                         Similitud_Nombres = numeric())
  if (nrow(ids) < 2) return(vacio)

  unicos <- ids[ids$Veces_Aparece == 1, ]
  pares <- lapply(split(unicos, nchar(unicos$Identificacion)), function(grupo) {
    largo <- nchar(grupo$Identificacion[1])
    candidatos <- ids[abs(nchar(ids$Identificacion) - largo) <= max_dist, ]
    d <- stringdist::stringdistmatrix(grupo$Identificacion, candidatos$Identificacion, method = "lv")
    idx <- which(d > 0 & d <= max_dist, arr.ind = TRUE)
    if (length(idx) == 0) return(NULL)
    dplyr::tibble(a = grupo$Identificacion[idx[, 1]], b = candidatos$Identificacion[idx[, 2]],
                  Distancia = as.integer(d[idx]))
  })
  pares <- dplyr::bind_rows(pares)
  if (nrow(pares) == 0) return(vacio)

  nombres <- stats::setNames(ids$Nombres_Asociados, ids$Identificacion)
  pares |>
    dplyr::transmute(ID_1 = pmin(a, b), ID_2 = pmax(a, b), Distancia) |>   # A-B y B-A son el mismo par
    dplyr::distinct() |>
    dplyr::mutate(Nombres_ID_1 = unname(nombres[ID_1]), Nombres_ID_2 = unname(nombres[ID_2]),
                  .before = Distancia) |>
    # Similitud de nombres (Jaro-Winkler, 0 a 1): cerca de 1 sugiere que es la misma persona
    dplyr::mutate(Similitud_Nombres = round(1 - stringdist::stringdist(Nombres_ID_1, Nombres_ID_2,
                                                                         method = "jw", p = 0.1), 2)) |>
    dplyr::arrange(dplyr::desc(Similitud_Nombres), Distancia)
}

# Cédulas usadas por más de una persona (por ejemplo, hermanos con el mismo documento)
detectar_ids_compartidos <- function(ids) {
  ids |>
    dplyr::filter(Cantidad_Nombres > 1) |>
    dplyr::transmute(ID_1 = Identificacion, ID_2 = Identificacion,
                     Nombres_ID_1 = Nombres_Asociados, Nombres_ID_2 = Nombres_Asociados,
                     Distancia = 0L, Similitud_Nombres = NA_real_)
}

# Tabla única de alertas para revisión humana, con las columnas que llena el analista
construir_alertas <- function(base, max_dist = 2, largo_minimo = 5) {
  ids <- resumir_ids(base, largo_minimo)
  dplyr::bind_rows(
    detectar_errores_digitacion(ids, max_dist) |> dplyr::mutate(Tipo_Alerta = "Posible error de digitación"),
    detectar_ids_compartidos(ids)               |> dplyr::mutate(Tipo_Alerta = "Cédula compartida")
  ) |>
    dplyr::mutate(Decision_Analista = NA_character_, Comentarios = NA_character_)
}

# Registros que el equipo de campo debe completar
detectar_ids_invalidos <- function(base, largo_minimo = 5) {
  base |>
    dplyr::filter(es_id_invalido(Identificacion, largo_minimo)) |>
    dplyr::mutate(Identificacion_Corregida = NA_character_)
}
