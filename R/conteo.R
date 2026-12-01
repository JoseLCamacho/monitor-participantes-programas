# ==============================================================================
# Conteo final de participantes únicos y semáforo de calidad
# ==============================================================================

# Una fila por participante, con su estado de verificación:
#   Confirmado              -> cédula válida y sin alertas pendientes
#   En_Revision             -> la cédula está en una alerta que el analista aún no decidió
#   Pendiente_Verificacion  -> cédula vacía o inválida
contar_participantes <- function(base, ids_en_revision = character(), largo_minimo = 5) {
  base |>
    dplyr::mutate(clave = ifelse(es_id_invalido(Identificacion, largo_minimo),
                                 paste0("SIN_ID::", Nombre, "::", Programa), Identificacion)) |>
    dplyr::group_by(clave) |>
    dplyr::summarise(Identificacion     = dplyr::first(Identificacion),
                     Nombre_Principal   = dplyr::first(Nombre),
                     Registros          = dplyr::n(),
                     Programas          = paste(sort(unique(Programa)), collapse = ", "),
                     Cantidad_Programas = dplyr::n_distinct(Programa),
                     .groups = "drop") |>
    dplyr::mutate(Estado_Verificacion = dplyr::case_when(
      es_id_invalido(Identificacion, largo_minimo) ~ "Pendiente_Verificacion",
      Identificacion %in% ids_en_revision          ~ "En_Revision",
      TRUE                                         ~ "Confirmado")) |>
    dplyr::select(-clave)
}

resumen_ejecutivo <- function(conteo, n_registros) {
  n <- nrow(conteo)
  estado <- function(e) sum(conteo$Estado_Verificacion == e)
  dplyr::tibble(
    Metrica = c("Registros en las bases", "Participantes únicos", "En más de un programa",
                "En un solo programa", "Confirmados", "En revisión", "Pendientes de verificación"),
    Cantidad = c(n_registros, n, sum(conteo$Cantidad_Programas > 1), sum(conteo$Cantidad_Programas == 1),
                 estado("Confirmado"), estado("En_Revision"), estado("Pendiente_Verificacion"))
  ) |>
    dplyr::mutate(Porcentaje = ifelse(dplyr::row_number() == 1, NA, round(100 * Cantidad / n, 1)))
}

participantes_por_programa <- function(conteo) {
  conteo |>
    tidyr::separate_rows(Programas, sep = ", ") |>
    dplyr::count(Programa = Programas, name = "Participantes_Unicos") |>
    dplyr::arrange(dplyr::desc(Participantes_Unicos))
}
