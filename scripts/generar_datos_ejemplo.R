# ==============================================================================
# Genera tres bases de ejemplo con errores típicos de captura, para probar el flujo.
# Todos los nombres y cédulas son FICTICIOS.
# Uso:  Rscript scripts/generar_datos_ejemplo.R
# ==============================================================================
set.seed(42)
nombres   <- c("ANA", "LUIS", "MARIA", "CARLOS", "SOFIA", "JORGE", "LAURA", "ANDRES", "PAOLA",
               "DIEGO", "VALENTINA", "JUAN", "CAMILA", "FELIPE", "DIANA", "SEBASTIAN")
apellidos <- c("GOMEZ", "RODRIGUEZ", "MARTINEZ", "LOPEZ", "GARCIA", "PEREZ", "SANCHEZ",
               "RAMIREZ", "TORRES", "MOSQUERA", "VALENCIA", "CAICEDO", "RIASCOS", "OROBIO")

n <- 400
personas <- data.frame(
  Identificacion = as.character(sample(1000000000:1199999999, n)),
  Nombre = paste(sample(nombres, n, TRUE), sample(apellidos, n, TRUE), sample(apellidos, n, TRUE))
)

# Cada persona participa en 1, 2 o 3 programas
programas <- c("programa_emprendimiento.xlsx", "programa_formacion_digital.xlsx", "programa_liderazgo.xlsx")
asignar <- lapply(seq_len(n), function(i) sample(programas, sample(1:3, 1, prob = c(.6, .3, .1))))
bases <- lapply(programas, function(p) personas[vapply(asignar, function(a) p %in% a, logical(1)), ])
names(bases) <- programas

# Errores típicos de captura
digito <- function(id, pos) { substr(id, pos, pos) <- as.character((as.integer(substr(id, pos, pos)) + 1) %% 10); id }
b <- bases[[2]]
b$Identificacion[1:6]  <- vapply(b$Identificacion[1:6], digito, character(1), pos = 7)      # un dígito cambiado
b$Identificacion[7:8]  <- paste0(substr(b$Identificacion[7:8], 1, 9), "")                  # un dígito de menos
b$Identificacion[9]    <- format(as.numeric(b$Identificacion[9]), big.mark = ".", decimal.mark = ",")           # con puntos: se limpia solo
b$Nombre[10:12]        <- tolower(paste0(" ", b$Nombre[10:12], "  "))                       # minúsculas y espacios
b$Identificacion[13:15] <- c(NA, "", "0")                                                  # sin cédula
bases[[2]] <- b
b <- bases[[3]]
b$Identificacion[1:2]  <- bases[[1]]$Identificacion[1:2]                                    # cédula de otra persona
b$Identificacion[3]    <- "123"; b$Identificacion[4] <- "CC1061"                          # inválidas
bases[[3]] <- b

dir.create("data/ejemplo", showWarnings = FALSE, recursive = TRUE)
for (p in programas) writexl::write_xlsx(bases[[p]], file.path("data/ejemplo", p))
cat("Bases de ejemplo guardadas en data/ejemplo/:", paste(programas, collapse = ", "), "\n")
