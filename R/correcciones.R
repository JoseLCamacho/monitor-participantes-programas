# ==============================================================================
# Correcciones: aplica lo que decidió el analista y lo que completó el equipo de campo
# ==============================================================================

DECISIONES_VALIDAS <- c("Mantener_ID1", "Mantener_ID2", "Personas_Distintas")

# Aplica las decisiones del archivo de alertas revisado:
#   Mantener_ID1        -> la cédula ID_2 era un error y se reemplaza por ID_1
#   Mantener_ID2        -> la cédula ID_1 era un error y se reemplaza por ID_2
#   Personas_Distintas  -> no se cambia nada (son dos personas reales)
aplicar_decisiones <- function(base, decisiones) {
  decisiones <- decisiones[!is.na(decisiones$Decision_Analista), ]
  if (nrow(decisiones) == 0) return(base)

  invalidas <- setdiff(unique(decisiones$Decision_Analista), DECISIONES_VALIDAS)
  if (length(invalidas) > 0)
    stop("Decisiones no reconocidas: ", paste(invalidas, collapse = ", "),
         ". Usa: ", paste(DECISIONES_VALIDAS, collapse = ", "))

  reemplazos <- dplyr::bind_rows(
    decisiones |> dplyr::filter(Decision_Analista == "Mantener_ID1") |>
      dplyr::transmute(Erroneo = ID_2, Correcto = ID_1),
    decisiones |> dplyr::filter(Decision_Analista == "Mantener_ID2") |>
      dplyr::transmute(Erroneo = ID_1, Correcto = ID_2)
  ) |>
    dplyr::filter(Erroneo != Correcto) |>
    dplyr::distinct()

  conflictos <- reemplazos$Erroneo[duplicated(reemplazos$Erroneo)]
  if (length(conflictos) > 0)
    stop("Una misma cédula tiene dos correcciones distintas: ", paste(unique(conflictos), collapse = ", "))

  base |>
    dplyr::left_join(reemplazos, by = c("Identificacion" = "Erroneo")) |>
    dplyr::mutate(Identificacion = dplyr::coalesce(Correcto, Identificacion)) |>
    dplyr::select(-Correcto)
}

# Completa cédulas faltantes con el archivo devuelto por el equipo de campo.
# El cruce se hace por Nombre Y Programa para no fusionar a dos "JUAN PEREZ" distintos.
actualizar_ids_faltantes <- function(base, corregidos) {
  corregidos <- corregidos |>
    dplyr::filter(!is.na(Identificacion_Corregida), Identificacion_Corregida != "") |>
    dplyr::transmute(Nombre, Programa,
                     Nueva = stringr::str_remove_all(Identificacion_Corregida, "[.,\\s]")) |>
    dplyr::distinct(Nombre, Programa, .keep_all = TRUE)

  base |>
    dplyr::left_join(corregidos, by = c("Nombre", "Programa")) |>
    dplyr::mutate(Identificacion = dplyr::coalesce(Nueva, Identificacion)) |>
    dplyr::select(-Nueva)
}
