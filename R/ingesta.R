# ==============================================================================
# Ingesta: lee la configuración y carga todas las bases en una sola tabla
# ==============================================================================

leer_config <- function(ruta = "config.yml") {
  if (!file.exists(ruta)) stop("No se encontró el archivo de configuración: ", ruta)
  yaml::read_yaml(ruta)
}

# Devuelve la ruta local de cada fuente. Si el origen es Google Drive, descarga
# cada archivo a una carpeta temporal (se autentica solo en ese caso).
rutas_fuentes <- function(cfg) {
  archivos <- vapply(cfg$fuentes, `[[`, character(1), "archivo")

  if (identical(cfg$origen, "local")) {
    rutas <- file.path(cfg$carpeta_local, archivos)
    faltan <- rutas[!file.exists(rutas)]
    if (length(faltan) > 0) stop("No se encontraron: ", paste(faltan, collapse = ", "))
    return(rutas)
  }

  if (identical(cfg$origen, "drive")) {
    if (!requireNamespace("googledrive", quietly = TRUE))
      stop("Para leer desde Drive instala el paquete 'googledrive'.")
    googledrive::drive_auth()
    return(vapply(archivos, function(a) {
      encontrado <- googledrive::drive_find(pattern = paste0("^", a, "$"))
      if (nrow(encontrado) == 0) stop("No se encontró en Drive: ", a)
      googledrive::drive_download(encontrado[1, ], path = tempfile(fileext = ".xlsx"),
                                  overwrite = TRUE)$local_path
    }, character(1), USE.NAMES = FALSE))
  }

  stop("'origen' debe ser 'local' o 'drive'.")
}

# Une verticalmente todas las fuentes, con una columna 'Programa' que indica el origen
# de cada registro. Admite cualquier número de bases.
cargar_fuentes <- function(cfg) {
  rutas <- rutas_fuentes(cfg)
  col_id <- cfg$columnas$id
  col_nombre <- cfg$columnas$nombre

  bases <- lapply(seq_along(rutas), function(i) {
    d <- readxl::read_excel(rutas[i], col_types = "text")
    faltan <- setdiff(c(col_id, col_nombre), names(d))
    if (length(faltan) > 0)
      stop("La base '", cfg$fuentes[[i]]$archivo, "' no tiene las columnas: ",
           paste(faltan, collapse = ", "))
    dplyr::tibble(Identificacion = d[[col_id]],
                  Nombre         = d[[col_nombre]],
                  Programa       = cfg$fuentes[[i]]$programa)
  })

  dplyr::bind_rows(bases)
}
