# ==============================================================================
# PASO 2. Aplica la revisión humana (si existe) y genera el conteo final
# Uso (desde la raíz del proyecto):  Rscript scripts/02_conteo_final.R
# Si todavía no se revisaron los archivos, el conteo sale igual, con esos casos
# marcados como "En revisión".
# ==============================================================================
suppressPackageStartupMessages(source("R/cargar.R"))

cfg     <- leer_config()
largo   <- cfg$deteccion$largo_minimo_id
carpeta <- file.path(cfg$salida, "revision")
base    <- cargar_fuentes(cfg) |> estandarizar()
n_registros <- nrow(base)

# 1. Cédulas completadas por el equipo de campo
archivo_sin_id <- file.path(carpeta, "registros_sin_id.xlsx")
if (file.exists(archivo_sin_id)) {
  corregidos <- readxl::read_excel(archivo_sin_id, col_types = "text")
  base <- actualizar_ids_faltantes(base, corregidos)
  cat("Cédulas completadas por campo:", sum(!is.na(corregidos$Identificacion_Corregida)), "\n")
}

# 2. Decisiones del analista sobre las alertas
archivo_alertas <- file.path(carpeta, "alertas_para_revision.xlsx")
if (file.exists(archivo_alertas)) {
  alertas <- readxl::read_excel(archivo_alertas, col_types = "text")
  base <- aplicar_decisiones(base, alertas)
  pendientes <- alertas[is.na(alertas$Decision_Analista), ]
  ids_en_revision <- unique(c(pendientes$ID_1, pendientes$ID_2))
  cat("Alertas decididas:", sum(!is.na(alertas$Decision_Analista)), "de", nrow(alertas), "\n")
} else {
  ids_en_revision <- character()
  cat("No hay archivo de alertas: corre primero scripts/01_detectar_alertas.R\n")
}

# 3. Conteo y reportes
conteo   <- contar_participantes(base, ids_en_revision, largo)
resumen  <- resumen_ejecutivo(conteo, n_registros)
programa <- participantes_por_programa(conteo)

carpeta_rep <- file.path(cfg$salida, "reportes")
dir.create(carpeta_rep, showWarnings = FALSE, recursive = TRUE)
writexl::write_xlsx(list(Resumen = resumen, Por_programa = programa, Participantes = conteo,
                         Multiples_programas = conteo[conteo$Cantidad_Programas > 1, ]),
                    file.path(carpeta_rep, "conteo_participantes.xlsx"))

cat("\n=== Conteo final ===\n"); print(as.data.frame(resumen), row.names = FALSE)
cat("\nReporte guardado en", file.path(carpeta_rep, "conteo_participantes.xlsx"), "\n")
