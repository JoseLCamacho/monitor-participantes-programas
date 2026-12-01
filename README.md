# Monitor de participantes de programas sociales

**Consolidación, limpieza y conteo de participantes únicos a partir de varias bases de datos, con revisión humana de los casos dudosos.**

![R](https://img.shields.io/badge/R-4.x-276DC3?logo=r&logoColor=white)
![Pruebas](https://img.shields.io/badge/pruebas-testthat-brightgreen)
![Licencia](https://img.shields.io/badge/licencia-MIT-green)

> **English summary.** R pipeline that merges participant lists from several social programs,
> detects ID typos with fuzzy matching (Levenshtein distance + name similarity), shared IDs and
> invalid records, exports only the suspicious cases for human review, applies the analyst's
> decisions and produces a deduplicated participant count with a data-quality status for each
> person. Configurable via YAML, tested with `testthat`, ships with fictitious sample data.

---

## El problema

Cuando una organización reporta cuántas personas atendió, suele sumar las listas de cada
programa. Ese número casi siempre está inflado o mal:

- **La misma persona aparece con dos cédulas** por un error de digitación (`1071927011` vs. `1071928011`) y se cuenta dos veces.
- **Dos personas distintas comparten una cédula** (por ejemplo, hermanos inscritos con el mismo documento).
- **Hay registros sin cédula o con cédulas inválidas** (`0`, `CC1061`, vacías).
- **Un `distinct()` no resuelve nada de esto** y unir solo por nombre fusiona a homónimos.

## La solución

Un flujo con el **humano en el bucle**: el código hace el trabajo pesado y le muestra al analista
solo los casos que necesitan criterio.

```
 Bases de cada programa (Excel, local o Google Drive)
              │
              ▼
 1. Unir + estandarizar ─── nombres sin tildes ni espacios, cédulas solo con dígitos
              │
              ▼
 2. Detectar ─── errores de digitación (Levenshtein ≤ 2, ordenados por similitud de nombres)
              │   cédulas compartidas · registros sin cédula válida
              ▼
 3. Revisión humana ─── el analista decide en Excel; campo completa cédulas faltantes
              │
              ▼
 4. Conteo final ─── participantes únicos, cruce entre programas y semáforo de calidad
```

Cada participante sale con un estado: **Confirmado**, **En revisión** (alerta sin decidir) o
**Pendiente de verificación** (sin cédula válida). Así la organización sabe qué tan confiable es
la cifra que reporta.

## Resultado con los datos de ejemplo

| Métrica | Antes de la revisión | Después de la revisión |
|---|---:|---:|
| Registros en las tres bases | 603 | 603 |
| Participantes únicos | 404 | 402 |
| Confirmados | 389 | 396 |
| En revisión | 10 | 2 |
| Pendientes de verificación | 5 | 4 |

De 603 registros, el flujo encontró 4 pares de cédulas sospechosas, 2 cédulas compartidas y 5
registros sin cédula válida. El analista solo tuvo que revisar 11 casos, no 603 filas. En la
columna "después", el analista unió los 2 errores de digitación reales, descartó los 2 pares que
eran personas distintas y dejó pendientes las cédulas compartidas; el equipo de campo completó
una cédula faltante.

## Cómo usarlo

**Requisitos:** R 4.1 o superior.

```r
source("scripts/instalar_paquetes.R")     # una sola vez
```

```bash
Rscript scripts/01_detectar_alertas.R     # genera los archivos para revisión
#   → output/revision/alertas_para_revision.xlsx
#   → output/revision/registros_sin_id.xlsx
Rscript scripts/02_conteo_final.R         # aplica la revisión y genera el conteo
#   → output/reportes/conteo_participantes.xlsx
```

**Revisión humana.** En `alertas_para_revision.xlsx`, columna `Decision_Analista`:

| Decisión | Efecto |
|---|---|
| `Mantener_ID1` | `ID_2` era un error: se reemplaza por `ID_1` |
| `Mantener_ID2` | `ID_1` era un error: se reemplaza por `ID_2` |
| `Personas_Distintas` | No se cambia nada |
| *(vacío)* | El caso queda **En revisión** en el conteo |

En `registros_sin_id.xlsx`, el equipo de campo llena `Identificacion_Corregida`. El cruce se hace
por nombre **y** programa para no fusionar a dos "Juan Pérez" distintos.

El paso 2 se puede correr en cualquier momento: si la revisión no ha terminado, los casos
pendientes salen marcados y el conteo no se detiene.

## Usarlo con tus bases

Todo se configura en [`config.yml`](config.yml), sin tocar el código: el origen (`local` o
`drive`), la lista de bases (cualquier cantidad), los nombres de las columnas de cédula y nombre,
y las reglas de detección.

## Estructura

```
├── config.yml                      # fuentes, columnas y reglas
├── R/
│   ├── ingesta.R                   # lectura local o desde Google Drive
│   ├── calidad.R                   # estandarización y detección de alertas
│   ├── correcciones.R              # aplica decisiones del analista y de campo
│   └── conteo.R                    # conteo final, semáforo y reportes
├── scripts/
│   ├── 01_detectar_alertas.R
│   ├── 02_conteo_final.R
│   ├── generar_datos_ejemplo.R     # bases ficticias con errores típicos de captura
│   └── instalar_paquetes.R
├── data/ejemplo/                   # tres bases de ejemplo (datos ficticios)
└── tests/                          # pruebas con testthat
```

## Pruebas

```bash
Rscript tests/testthat.R
```

Cubren la estandarización, la detección de errores y cédulas compartidas, la aplicación de
decisiones (incluido el rechazo de decisiones mal escritas) y el semáforo de calidad.

## Privacidad

Este repositorio **no contiene datos reales**: las bases de `data/ejemplo/` son ficticias y la
carpeta `output/` está excluida de Git. Nunca subas bases con cédulas o nombres de participantes.

## Contexto

Es la versión abierta y generalizada de la lógica de calidad de datos que desarrollé para
consolidar bases de más de 20 organizaciones aliadas en un programa de desarrollo territorial.

**José Luis Camacho Mazabuel**. Economista, analista de datos y M&E.
[LinkedIn](https://linkedin.com/in/jose-camacho-933141272) · [GitHub](https://github.com/JoseLCamacho)
