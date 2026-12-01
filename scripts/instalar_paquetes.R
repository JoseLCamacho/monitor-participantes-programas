# Instala los paquetes necesarios (solo los que falten)
paquetes <- c("dplyr", "tidyr", "stringr", "stringi", "stringdist", "readxl", "writexl", "yaml", "testthat")
opcionales <- c("googledrive")   # solo si las bases están en Google Drive
faltan <- setdiff(paquetes, rownames(installed.packages()))
if (length(faltan) > 0) install.packages(faltan)
cat("Paquetes listos. Para leer desde Drive instala también:", opcionales, "\n")
