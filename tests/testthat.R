# Corre todas las pruebas:  Rscript tests/testthat.R   (desde la raíz del proyecto)
library(testthat)
source("R/cargar.R", encoding = "UTF-8")
test_dir("tests/testthat", reporter = "summary", stop_on_failure = TRUE)
