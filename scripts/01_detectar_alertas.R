# ==============================================================================
# PASO 1. Une las bases, estandariza y exporta los casos sospechosos para revisión
# Uso (desde la raíz del proyecto):  Rscript scripts/01_detectar_alertas.R
# ==============================================================================
suppressPackageStartupMessages(source("R/cargar.R"))

cfg  <- leer_config()
base <- cargar_fuentes(cfg) |> estandarizar()

alertas   <- construir_alertas(base, cfg$deteccion$max_distancia, cfg$deteccion$largo_minimo_id)
invalidos <- detectar_ids_invalidos(base, cfg$deteccion$largo_minimo_id)

carpeta <- file.path(cfg$salida, "revision")
dir.create(carpeta, showWarnings = FALSE, recursive = TRUE)
writexl::write_xlsx(alertas,   file.path(carpeta, "alertas_para_revision.xlsx"))
writexl::write_xlsx(invalidos, file.path(carpeta, "registros_sin_id.xlsx"))

cat("\n=== Paso 1 terminado ===\n")
cat("Registros leídos:              ", nrow(base), "de", length(cfg$fuentes), "bases\n")
cat("Posibles errores de digitación:", sum(alertas$Tipo_Alerta == "Posible error de digitación"), "\n")
cat("Cédulas compartidas:           ", sum(alertas$Tipo_Alerta == "Cédula compartida"), "\n")
cat("Registros sin cédula válida:   ", nrow(invalidos), "\n\n")
cat("Siguiente paso:\n")
cat(" 1. En", file.path(carpeta, "alertas_para_revision.xlsx"), "llena 'Decision_Analista' con\n")
cat("    Mantener_ID1, Mantener_ID2 o Personas_Distintas.\n")
cat(" 2. En", file.path(carpeta, "registros_sin_id.xlsx"), "llena 'Identificacion_Corregida'.\n")
cat(" 3. Corre scripts/02_conteo_final.R\n")
