# Carga todas las funciones del proyecto
for (f in c("ingesta.R", "calidad.R", "correcciones.R", "conteo.R"))
  source(file.path("R", f), encoding = "UTF-8")
