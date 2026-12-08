# Tarea MOLAP (grupal) — Modelo estrella sobre atenciones médicas

**Informe formal para entrega (encabezado, índice, figuras y tablas numeradas, referencias APA y declaración de uso de IA):** [informe.md](informe.md)

Trabajo práctico de BI/OLAP construido a partir de `data/salud.csv` (100 visitas médicas entre el 2023-01-05 y el 2023-03-03). Se implementa un **modelo estrella**, una **vista de datos materializada** (data mart desnormalizado + cubo preagregado) y **consultas MOLAP** que responden las tres preguntas planteadas.

## Contenido del repositorio

| Ruta | Descripción |
|---|---|
| `data/salud.csv` | Dataset original (18 columnas, 100 registros) |
| `sql/01_staging.sql` | Tabla `stg_visits`, espejo del CSV |
| `sql/02_load_staging.sql` | Carga del CSV al staging |
| `sql/03_star_schema.sql` | 10 dimensiones + tabla de hechos `fact_visits` |
| `sql/04_load_fact.sql` | Resolución de claves y carga de hechos |
| `sql/05_materialized_view.sql` | `mv_olap_visits` y `mv_cubo_molap` |
| `sql/06_consultas_molap.sql` | Consultas con `ROLLUP`, `CUBE`, `GROUPING SETS` y `DENSE_RANK()` |
| `scripts/run_duckdb.py` | Ejecuta todo el pipeline localmente y exporta resultados |
| `resultados/` | Resultados de cada consulta en Markdown y CSV |

## 1. Modelo estrella

El grano de la tabla de hechos es **una visita médica**. Las medidas son `total_cost`, `cost_medicine`, `cost_procedure`, `length_of_stay_days` e `is_emergency` (bandera aditiva para contar emergencias). Las dimensiones son conformadas y usan claves sustitutas generadas con `ROW_NUMBER()`.

```mermaid
erDiagram
    dim_date        ||--o{ fact_visits : date_key
    dim_city        ||--o{ fact_visits : city_key
    dim_patient     ||--o{ fact_visits : patient_key
    dim_doctor      ||--o{ fact_visits : doctor_key
    dim_specialty   ||--o{ fact_visits : specialty_key
    dim_department  ||--o{ fact_visits : department_key
    dim_diagnosis   ||--o{ fact_visits : diagnosis_key
    dim_procedure   ||--o{ fact_visits : procedure_key
    dim_insurance   ||--o{ fact_visits : insurance_key
    dim_outcome     ||--o{ fact_visits : outcome_key

    fact_visits {
        int visit_id PK
        int date_key FK
        int city_key FK
        int patient_key FK
        int specialty_key FK
        int diagnosis_key FK
        int insurance_key FK
        int is_emergency
        decimal total_cost
    }
```

- `dim_date`: fecha completa, año, trimestre, mes, etiqueta `YYYY-MM`, día.
- `dim_city`: 5 ciudades (Quito, Guayaquil, Cuenca, Loja, Ambato).
- `dim_patient`: `patient_id`, género, edad y grupo etario. La edad se modela como snapshot de la visita (hay pacientes con edades distintas en visitas diferentes).
- `dim_doctor`, `dim_specialty`, `dim_department`, `dim_diagnosis`, `dim_procedure`, `dim_insurance`, `dim_outcome`: atributos descriptivos usados como ejes de análisis.

## 2. Vista de datos materializada

- **`mv_olap_visits`**: star-join desnormalizado y persistido (100 filas). Reúne fecha, ciudad, especialidad, diagnóstico, seguro, género, bandera de emergencia y costos. Es la "vista de datos" sobre la que se consulta.
- **`mv_cubo_molap`**: cubo preagregado con `GROUPING SETS` para tres rutas de agregación (pregunta 1, pregunta 2, pregunta 3) más el total general. Genera 133 filas: 48 + 26 + 58 + 1. Cada ruta cubre las 100 visitas, verificable con `cubo_resumen_niveles`.

En PostgreSQL se usa `CREATE MATERIALIZED VIEW` y `REFRESH MATERIALIZED VIEW` tras cargar datos nuevos. DuckDB no implementa vistas materializadas, por lo que `scripts/run_duckdb.py` las convierte a `CREATE TABLE AS SELECT`, que es físicamente equivalente (resultado persistido).

## 3. Cómo ejecutar

### Opción A: DuckDB (local, sin servidor)

```bash
python -m pip install duckdb
python scripts/run_duckdb.py
```

Los scripts de `sql/` están escritos en sintaxis PostgreSQL; el runner realiza dos sustituciones automáticas: `CREATE MATERIALIZED VIEW` → `CREATE TABLE AS` y `TO_CHAR(fecha,...)` → `STRFTIME(fecha,...)`.

### Opción B: PostgreSQL

```bash
createdb olap_salud
psql -d olap_salud -f sql/01_staging.sql
# Cargar el CSV al staging (desde el cliente psql):
# \copy stg_visits FROM 'data/salud.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
psql -d olap_salud -f sql/03_star_schema.sql
psql -d olap_salud -f sql/04_load_fact.sql
psql -d olap_salud -f sql/05_materialized_view.sql
psql -d olap_salud -f sql/06_consultas_molap.sql
```

En PostgreSQL, en lugar de `sql/02_load_staging.sql` (que usa `read_csv_auto` de DuckDB), ejecutar el `\copy` indicado arriba. Para actualizar las vistas: `REFRESH MATERIALIZED VIEW mv_olap_visits; REFRESH MATERIALIZED VIEW mv_cubo_molap;`.

## 4. Código SQL

### 4.1 Staging

```sql
-- =====================================================================
-- Paso 1: tabla de staging, espejo del CSV de 18 columnas.
-- Debe ejecutarse ANTES de crear las dimensiones.
-- =====================================================================
CREATE TABLE stg_visits (
    visit_id            INTEGER,
    visit_date          DATE,
    patient_id          INTEGER,
    patient_age         INTEGER,
    patient_gender      VARCHAR(10),
    city                VARCHAR(50),
    hospital_department VARCHAR(50),
    doctor_id           INTEGER,
    specialty           VARCHAR(50),
    diagnosis_group     VARCHAR(50),
    procedure_type      VARCHAR(50),
    insurance_type      VARCHAR(50),
    is_emergency        INTEGER,
    length_of_stay_days INTEGER,
    cost_medicine       DECIMAL(10,2),
    cost_procedure      DECIMAL(10,2),
    total_cost          DECIMAL(10,2),
    outcome             VARCHAR(50)
);
```

### 4.2 Carga del CSV al staging

```sql
-- =====================================================================
-- Paso 2: carga del CSV en la tabla de staging
-- =====================================================================

-- PostgreSQL (desde psql, archivo en el cliente):
--   \copy stg_visits FROM 'data/salud.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
-- PostgreSQL (desde el servidor, ruta absoluta):
--   COPY stg_visits FROM '/ruta/absoluta/salud.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- DuckDB: lectura directa del CSV (maneja automáticamente el BOM UTF-8)
INSERT INTO stg_visits
SELECT
    CAST(visit_id AS INTEGER),
    CAST(visit_date AS DATE),
    CAST(patient_id AS INTEGER),
    CAST(patient_age AS INTEGER),
    CAST(patient_gender AS VARCHAR),
    CAST(city AS VARCHAR),
    CAST(hospital_department AS VARCHAR),
    CAST(doctor_id AS INTEGER),
    CAST(specialty AS VARCHAR),
    CAST(diagnosis_group AS VARCHAR),
    CAST(procedure_type AS VARCHAR),
    CAST(insurance_type AS VARCHAR),
    CAST(is_emergency AS INTEGER),
    CAST(length_of_stay_days AS INTEGER),
    CAST(cost_medicine AS DECIMAL(10,2)),
    CAST(cost_procedure AS DECIMAL(10,2)),
    CAST(total_cost AS DECIMAL(10,2)),
    CAST(outcome AS VARCHAR)
FROM read_csv_auto('data/salud.csv', header = true);
```

### 4.3 Modelo estrella

```sql
-- =====================================================================
-- Tarea MOLAP Grupal | Paso 3: modelo estrella para salud.csv
-- Motor destino: PostgreSQL 14+ (también ejecutable en DuckDB 2.x)
-- Convención: tabla de hechos fact_visits + 10 dimensiones conformadas
-- Requiere: 01_staging.sql y 02_load_data.sql ya ejecutados
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Dimensiones (claves sustitutas generadas con ROW_NUMBER)
-- ---------------------------------------------------------------------
CREATE TABLE dim_date AS
SELECT
    CAST(TO_CHAR(visit_date, 'YYYYMMDD') AS INTEGER) AS date_key,
    visit_date                                      AS full_date,
    CAST(EXTRACT(YEAR    FROM visit_date) AS INTEGER) AS anio,
    CAST(EXTRACT(QUARTER FROM visit_date) AS INTEGER) AS trimestre,
    CAST(EXTRACT(MONTH   FROM visit_date) AS INTEGER) AS mes,
    TO_CHAR(visit_date, 'YYYY-MM')                  AS mes_label,
    TRIM(TO_CHAR(visit_date, 'Month'))              AS nombre_mes,
    CAST(EXTRACT(DAY     FROM visit_date) AS INTEGER) AS dia
FROM (SELECT DISTINCT visit_date FROM stg_visits) d;
ALTER TABLE dim_date ADD CONSTRAINT pk_dim_date PRIMARY KEY (date_key);

CREATE TABLE dim_city AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY city) AS INTEGER) AS city_key, city
FROM (SELECT DISTINCT city FROM stg_visits) d;
ALTER TABLE dim_city ADD CONSTRAINT pk_dim_city PRIMARY KEY (city_key);

CREATE TABLE dim_patient AS
SELECT
    CAST(ROW_NUMBER() OVER (ORDER BY patient_id, patient_age, patient_gender) AS INTEGER) AS patient_key,
    patient_id,
    patient_gender AS gender,
    patient_age    AS age,
    CASE
        WHEN patient_age < 18 THEN '0-17'
        WHEN patient_age < 30 THEN '18-29'
        WHEN patient_age < 45 THEN '30-44'
        WHEN patient_age < 60 THEN '45-59'
        WHEN patient_age < 75 THEN '60-74'
        ELSE '75+'
    END AS age_group
FROM (SELECT DISTINCT patient_id, patient_age, patient_gender FROM stg_visits) d;
ALTER TABLE dim_patient ADD CONSTRAINT pk_dim_patient PRIMARY KEY (patient_key);

CREATE TABLE dim_doctor AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY doctor_id) AS INTEGER) AS doctor_key, doctor_id
FROM (SELECT DISTINCT doctor_id FROM stg_visits) d;
ALTER TABLE dim_doctor ADD CONSTRAINT pk_dim_doctor PRIMARY KEY (doctor_key);

CREATE TABLE dim_specialty AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY specialty) AS INTEGER) AS specialty_key, specialty
FROM (SELECT DISTINCT specialty FROM stg_visits) d;
ALTER TABLE dim_specialty ADD CONSTRAINT pk_dim_specialty PRIMARY KEY (specialty_key);

CREATE TABLE dim_department AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY hospital_department) AS INTEGER) AS department_key,
       hospital_department AS department
FROM (SELECT DISTINCT hospital_department FROM stg_visits) d;
ALTER TABLE dim_department ADD CONSTRAINT pk_dim_department PRIMARY KEY (department_key);

CREATE TABLE dim_diagnosis AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY diagnosis_group) AS INTEGER) AS diagnosis_key,
       diagnosis_group AS diagnosis
FROM (SELECT DISTINCT diagnosis_group FROM stg_visits) d;
ALTER TABLE dim_diagnosis ADD CONSTRAINT pk_dim_diagnosis PRIMARY KEY (diagnosis_key);

CREATE TABLE dim_procedure AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY procedure_type) AS INTEGER) AS procedure_key,
       procedure_type AS procedure
FROM (SELECT DISTINCT procedure_type FROM stg_visits) d;
ALTER TABLE dim_procedure ADD CONSTRAINT pk_dim_procedure PRIMARY KEY (procedure_key);

CREATE TABLE dim_insurance AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY insurance_type) AS INTEGER) AS insurance_key,
       insurance_type AS insurance
FROM (SELECT DISTINCT insurance_type FROM stg_visits) d;
ALTER TABLE dim_insurance ADD CONSTRAINT pk_dim_insurance PRIMARY KEY (insurance_key);

CREATE TABLE dim_outcome AS
SELECT CAST(ROW_NUMBER() OVER (ORDER BY outcome) AS INTEGER) AS outcome_key, outcome
FROM (SELECT DISTINCT outcome FROM stg_visits) d;
ALTER TABLE dim_outcome ADD CONSTRAINT pk_dim_outcome PRIMARY KEY (outcome_key);

-- ---------------------------------------------------------------------
-- 2. Tabla de hechos: grano = una visita médica
--    Medidas aditivas: total_cost, cost_medicine, cost_procedure,
--                      length_of_stay_days, is_emergency
-- ---------------------------------------------------------------------
CREATE TABLE fact_visits (
    visit_id            INTEGER PRIMARY KEY,
    date_key            INTEGER NOT NULL REFERENCES dim_date(date_key),
    patient_key         INTEGER NOT NULL REFERENCES dim_patient(patient_key),
    doctor_key          INTEGER NOT NULL REFERENCES dim_doctor(doctor_key),
    specialty_key       INTEGER NOT NULL REFERENCES dim_specialty(specialty_key),
    department_key      INTEGER NOT NULL REFERENCES dim_department(department_key),
    diagnosis_key       INTEGER NOT NULL REFERENCES dim_diagnosis(diagnosis_key),
    procedure_key       INTEGER NOT NULL REFERENCES dim_procedure(procedure_key),
    insurance_key       INTEGER NOT NULL REFERENCES dim_insurance(insurance_key),
    outcome_key         INTEGER NOT NULL REFERENCES dim_outcome(outcome_key),
    city_key            INTEGER NOT NULL REFERENCES dim_city(city_key),
    is_emergency        INTEGER NOT NULL,
    length_of_stay_days INTEGER NOT NULL,
    cost_medicine       DECIMAL(10,2) NOT NULL,
    cost_procedure      DECIMAL(10,2) NOT NULL,
    total_cost          DECIMAL(10,2) NOT NULL
);
```

### 4.4 Carga de la tabla de hechos

```sql
-- =====================================================================
-- Paso 4: carga de la tabla de hechos resolviendo claves naturales a
-- claves sustitutas. Debe ejecutarse después de 03_star_schema.sql.
-- =====================================================================

INSERT INTO fact_visits (
    visit_id, date_key, patient_key, doctor_key, specialty_key,
    department_key, diagnosis_key, procedure_key, insurance_key,
    outcome_key, city_key, is_emergency, length_of_stay_days,
    cost_medicine, cost_procedure, total_cost
)
SELECT
    s.visit_id,
    dt.date_key,
    p.patient_key,
    dc.doctor_key,
    sp.specialty_key,
    dp.department_key,
    dg.diagnosis_key,
    pr.procedure_key,
    ins.insurance_key,
    o.outcome_key,
    ct.city_key,
    s.is_emergency,
    s.length_of_stay_days,
    s.cost_medicine,
    s.cost_procedure,
    s.total_cost
FROM stg_visits s
JOIN dim_date       dt  ON dt.full_date           = s.visit_date
JOIN dim_patient    p   ON p.patient_id           = s.patient_id
                       AND p.gender               = s.patient_gender
                       AND p.age                  = s.patient_age
JOIN dim_doctor     dc  ON dc.doctor_id           = s.doctor_id
JOIN dim_specialty  sp  ON sp.specialty           = s.specialty
JOIN dim_department dp  ON dp.department          = s.hospital_department
JOIN dim_diagnosis  dg  ON dg.diagnosis           = s.diagnosis_group
JOIN dim_procedure  pr  ON pr.procedure           = s.procedure_type
JOIN dim_insurance  ins ON ins.insurance          = s.insurance_type
JOIN dim_outcome    o   ON o.outcome              = s.outcome
JOIN dim_city       ct  ON ct.city                = s.city;

-- Verificación de integridad: 100 visitas, ninguna huérfana
-- SELECT COUNT(*) AS visitas FROM fact_visits;  -- 100
-- SELECT COUNT(*) FROM fact_visits f LEFT JOIN dim_city c ON f.city_key=c.city_key WHERE c.city_key IS NULL; -- 0
```

### 4.5 Vista de datos materializada y cubo

```sql
-- =====================================================================
-- Vista de datos materializada (capa MOLAP)
--   mv_olap_visits : star-join desnormalizado persistido (data mart)
--   mv_cubo_molap  : cubo preagregado con GROUPING SETS (3 rutas de
--                    agregación + total general)
-- PostgreSQL: CREATE MATERIALIZED VIEW ...; luego CREATE INDEX y
-- REFRESH MATERIALIZED VIEW cuando cambien los datos.
-- DuckDB: el runner convierte estas sentencias a CREATE TABLE AS SELECT.
-- =====================================================================

CREATE MATERIALIZED VIEW mv_olap_visits AS
SELECT
    f.visit_id,
    d.full_date,
    d.anio,
    d.trimestre,
    d.mes,
    d.mes_label,
    d.nombre_mes,
    c.city,
    s.specialty,
    dep.department,
    dg.diagnosis,
    pr.procedure,
    ins.insurance,
    p.gender,
    p.age,
    p.age_group,
    dc.doctor_id,
    o.outcome,
    f.is_emergency,
    f.length_of_stay_days,
    f.cost_medicine,
    f.cost_procedure,
    f.total_cost
FROM fact_visits f
JOIN dim_date       d   ON f.date_key       = d.date_key
JOIN dim_city       c   ON f.city_key       = c.city_key
JOIN dim_specialty  s   ON f.specialty_key  = s.specialty_key
JOIN dim_department dep ON f.department_key = dep.department_key
JOIN dim_diagnosis  dg  ON f.diagnosis_key  = dg.diagnosis_key
JOIN dim_procedure  pr  ON f.procedure_key  = pr.procedure_key
JOIN dim_insurance  ins ON f.insurance_key  = ins.insurance_key
JOIN dim_patient    p   ON f.patient_key    = p.patient_key
JOIN dim_doctor     dc  ON f.doctor_key     = dc.doctor_key
JOIN dim_outcome    o   ON f.outcome_key    = o.outcome_key;

CREATE MATERIALIZED VIEW mv_cubo_molap AS
SELECT
    CASE
        WHEN GROUPING(specialty) = 0 AND GROUPING(city) = 0 AND GROUPING(mes_label) = 0
            THEN 'Q1_especialidad_ciudad_mes'
        WHEN GROUPING(gender) = 0 AND GROUPING(city) = 0 AND GROUPING(mes_label) = 0
            THEN 'Q2_ciudad_mes_genero'
        WHEN GROUPING(diagnosis) = 0 AND GROUPING(insurance) = 0 AND GROUPING(city) = 0
            THEN 'Q3_diagnostico_seguro_ciudad'
        ELSE 'TOTAL'
    END AS nivel,
    specialty,
    city,
    mes_label        AS month,
    gender,
    diagnosis,
    insurance,
    COUNT(*)                          AS num_visitas,
    SUM(is_emergency)                 AS num_emergencias,
    SUM(total_cost)                   AS costo_total,
    AVG(total_cost)                   AS costo_promedio
FROM mv_olap_visits
GROUP BY GROUPING SETS (
    (specialty, city, mes_label),       -- pregunta 1
    (city, mes_label, gender),          -- pregunta 2
    (diagnosis, insurance, city),       -- pregunta 3
    ()                                  -- total general
);

-- Índices de apoyo en PostgreSQL (DuckDB no los necesita para este volumen)
-- CREATE INDEX idx_mv_visits_mes   ON mv_olap_visits (mes_label);
-- CREATE INDEX idx_mv_visits_city  ON mv_olap_visits (city);
-- CREATE INDEX idx_mv_visits_diag  ON mv_olap_visits (diagnosis, insurance);
-- CREATE INDEX idx_cubo_nivel      ON mv_cubo_molap (nivel);
```

### 4.6 Consultas MOLAP

```sql
-- =====================================================================
-- Consultas MOLAP sobre la vista materializada
-- Técnicas utilizadas: ROLLUP, CUBE, GROUPING SETS, GROUPING(), DENSE_RANK()
-- Los prefijos "-- @QUERY nombre" son usados por el runner para exportar
-- cada resultado a resultados/resultados_consultas.md
-- =====================================================================

-- ---------------------------------------------------------------------
-- PREGUNTA 1: costo total de atención por especialidad, ciudad y mes.
-- ROLLUP agrega los subtotales: especialidad-ciudad, especialidad y total.
-- ---------------------------------------------------------------------
-- @QUERY q1_costo_especialidad_ciudad_mes
SELECT
    COALESCE(specialty, 'TOTAL') AS specialty,
    COALESCE(city, 'TOTAL')      AS city,
    COALESCE(month, 'TOTAL')     AS month,
    ROUND(SUM(total_cost), 2)    AS costo_total,
    COUNT(*)                     AS num_visitas,
    CASE
        WHEN GROUPING(specialty) = 0 AND GROUPING(city) = 0 AND GROUPING(month) = 0 THEN 'detalle'
        WHEN GROUPING(specialty) = 0 AND GROUPING(city) = 0 THEN 'subtotal especialidad-ciudad'
        WHEN GROUPING(specialty) = 0 THEN 'subtotal especialidad'
        ELSE 'total general'
    END AS nivel
FROM (SELECT specialty, city, mes_label AS month, total_cost FROM mv_olap_visits) v
GROUP BY ROLLUP (specialty, city, month)
ORDER BY GROUPING(specialty), specialty, GROUPING(city), city, GROUPING(month), month;

-- @QUERY q1_top10_combinaciones
SELECT specialty, city, mes_label AS month,
       ROUND(SUM(total_cost), 2) AS costo_total, COUNT(*) AS num_visitas
FROM mv_olap_visits
GROUP BY specialty, city, mes_label
ORDER BY SUM(total_cost) DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- PREGUNTA 2: ciudad(es) con más emergencias por mes y género.
-- CUBE(gender, city) calcula el detalle y todos los subtotales;
-- se conserva sólo el nivel (gender, city) y se empata con DENSE_RANK()
-- para incluir todas las ciudades empatadas en el primer lugar.
-- ---------------------------------------------------------------------
-- @QUERY q2_ciudades_mas_emergencias
WITH cubo AS (
    SELECT mes_label AS month, gender, city,
           GROUPING(gender) AS g_gender,
           GROUPING(city)   AS g_city,
           SUM(is_emergency) AS num_emergencias
    FROM mv_olap_visits
    GROUP BY mes_label, CUBE (gender, city)
), detalle AS (
    SELECT month, gender, city, num_emergencias,
           DENSE_RANK() OVER (PARTITION BY month, gender
                              ORDER BY num_emergencias DESC) AS rnk
    FROM cubo
    WHERE g_gender = 0 AND g_city = 0 AND num_emergencias > 0
)
SELECT month, gender, city, num_emergencias
FROM detalle
WHERE rnk = 1
ORDER BY month, gender, city;

-- @QUERY q2_detalle_emergencias
SELECT mes_label AS month, gender, city,
       SUM(is_emergency) AS num_emergencias
FROM mv_olap_visits
WHERE is_emergency = 1
GROUP BY mes_label, gender, city
ORDER BY month, gender, num_emergencias DESC, city;

-- ---------------------------------------------------------------------
-- PREGUNTA 3: costo promedio por visita según diagnóstico y seguro,
-- y ciudad(es) donde ese promedio es más alto.
-- CUBE(diagnosis, insurance, city) calcula promedios en todos los niveles;
-- DENSE_RANK() respeta empates entre ciudades.
-- ---------------------------------------------------------------------
-- @QUERY q3_ciudades_costo_promedio_mas_alto
WITH cubo AS (
    SELECT diagnosis, insurance, city,
           GROUPING(diagnosis) AS g_diag,
           GROUPING(insurance) AS g_ins,
           GROUPING(city)      AS g_city,
           AVG(total_cost)     AS costo_promedio,
           COUNT(*)            AS num_visitas
    FROM mv_olap_visits
    GROUP BY CUBE (diagnosis, insurance, city)
), detalle AS (
    SELECT diagnosis, insurance, city, costo_promedio, num_visitas,
           DENSE_RANK() OVER (PARTITION BY diagnosis, insurance
                              ORDER BY costo_promedio DESC) AS rnk
    FROM cubo
    WHERE g_diag = 0 AND g_ins = 0 AND g_city = 0
)
SELECT diagnosis, insurance, city,
       ROUND(costo_promedio, 2) AS costo_promedio, num_visitas
FROM detalle
WHERE rnk = 1
ORDER BY diagnosis, insurance, city;

-- @QUERY q3_promedio_por_diagnostico_seguro
SELECT diagnosis, insurance,
       ROUND(AVG(total_cost), 2) AS costo_promedio,
       COUNT(*) AS num_visitas
FROM mv_olap_visits
GROUP BY diagnosis, insurance
ORDER BY diagnosis, insurance;

-- ---------------------------------------------------------------------
-- Verificación del cubo materializado: las mismas respuestas salen de
-- mv_cubo_molap sin recalcular los GROUPING SETS en cada consulta.
-- ---------------------------------------------------------------------
-- @QUERY cubo_resumen_niveles
SELECT nivel, COUNT(*) AS filas_cubo, SUM(num_visitas) AS visitas_agregadas
FROM mv_cubo_molap
GROUP BY nivel
ORDER BY nivel;

-- @QUERY cubo_q1_desde_materializada
SELECT specialty, city, month, ROUND(costo_total, 2) AS costo_total, num_visitas
FROM mv_cubo_molap
WHERE nivel = 'Q1_especialidad_ciudad_mes'
ORDER BY costo_total DESC
LIMIT 10;

-- @QUERY cubo_q2_desde_materializada
SELECT month, gender, city, num_emergencias
FROM mv_cubo_molap
WHERE nivel = 'Q2_ciudad_mes_genero' AND num_emergencias > 0
ORDER BY month, gender, num_emergencias DESC, city
LIMIT 15;

-- @QUERY cubo_q3_desde_materializada
WITH detalle AS (
    SELECT diagnosis, insurance, city, costo_promedio, num_visitas,
           DENSE_RANK() OVER (PARTITION BY diagnosis, insurance
                              ORDER BY costo_promedio DESC) AS rnk
    FROM mv_cubo_molap
    WHERE nivel = 'Q3_diagnostico_seguro_ciudad'
)
SELECT diagnosis, insurance, city,
       ROUND(costo_promedio, 2) AS costo_promedio, num_visitas
FROM detalle
WHERE rnk = 1
ORDER BY diagnosis, insurance, city;
```

## 5. Respuestas

### Pregunta 1 — ¿Cuál es el costo total de atención por especialidad, ciudad y mes?

Se calcula `SUM(total_cost)` con `ROLLUP(specialty, city, month)`, que entrega el detalle y los subtotales por especialidad-ciudad, por especialidad y el total general.

**Total general: $ 99,128.05 en 100 visitas.**

Top 10 de combinaciones especialidad–ciudad–mes:

| Especialidad | Ciudad | Mes | Costo total | Visitas |
|---|---|---|---:|---:|
| Traumatología | Ambato | 2023-02 | 16,001.00 | 6 |
| Traumatología | Quito | 2023-02 | 11,140.00 | 3 |
| Traumatología | Cuenca | 2023-02 | 9,820.00 | 5 |
| Oncología | Loja | 2023-01 | 8,920.00 | 4 |
| Traumatología | Quito | 2023-01 | 4,910.00 | 3 |
| Traumatología | Guayaquil | 2023-01 | 4,568.75 | 2 |
| Oncología | Ambato | 2023-01 | 4,350.00 | 1 |
| Traumatología | Cuenca | 2023-01 | 3,810.00 | 1 |
| Medicina General | Quito | 2023-02 | 3,737.00 | 5 |
| Traumatología | Ambato | 2023-03 | 3,620.00 | 1 |

Costo total por especialidad:

| Especialidad | Costo total | Visitas |
|---|---:|---:|
| Traumatología | 58,263.75 | 26 |
| Oncología | 14,766.00 | 8 |
| Medicina General | 14,952.70 | 33 |
| Neumología | 4,711.40 | 11 |
| Ginecología | 3,365.00 | 7 |
| Cardiología | 3,069.20 | 15 |

La combinación **Traumatología – Ambato – febrero 2023** concentra el mayor costo ($16,001.00). La tabla completa de 48 combinaciones está en `resultados/q1_costo_especialidad_ciudad_mes.csv`.

### Pregunta 2 — ¿Qué ciudad(es) tuvieron el mayor número de emergencias por mes y género?

Se usa `CUBE(gender, city)` dentro de cada mes y `DENSE_RANK()` para respetar empates. Las ciudades ganadoras por mes y género son:

| Mes | Género | Ciudad(es) | Emergencias |
|---|---|---|---:|
| 2023-01 | F | Guayaquil | 3 |
| 2023-01 | M | Loja | 3 |
| 2023-02 | F | **Ambato y Quito (empate)** | 3 |
| 2023-02 | M | Quito | 5 |
| 2023-03 | F | Quito | 1 |
| 2023-03 | M | Ambato | 1 |

Febrero concentra el mayor volumen de emergencias (Quito, género M, con 5). Marzo sólo tiene cinco registros en el dataset, por eso sus máximos son 1.

### Pregunta 3 — Costo promedio por visita según diagnóstico y tipo de seguro, y ciudad(es) donde es más alto

Se calcula `AVG(total_cost)` con `CUBE(diagnosis, insurance, city)` y se rankean las ciudades dentro de cada par diagnóstico–seguro (`DENSE_RANK()`). Resultado completo:

| Diagnóstico | Seguro | Ciudad(es) con promedio más alto | Costo promedio | Visitas |
|---|---|---|---:|---:|
| Covid-19 | Mixto | Quito | 280.00 | 1 |
| Covid-19 | Publico | Cuenca | 1,580.50 | 1 |
| Covid-19 | Sin seguro | Guayaquil | 282.00 | 1 |
| Cáncer | Mixto | Ambato | 4,350.00 | 1 |
| Cáncer | Privado | Loja | 2,393.75 | 4 |
| Cáncer | Publico | Loja | 235.00 | 1 |
| Cáncer | Sin seguro | Loja | 326.00 | 1 |
| Diabetes | Privado | Guayaquil | 228.30 | 1 |
| Diabetes | Publico | Cuenca | 200.50 | 2 |
| Embarazo | Privado | **Ambato y Loja (empate)** | 218.00 | 1 c/u |
| Embarazo | Publico | Guayaquil | 1,170.00 | 1 |
| Fractura | Mixto | Quito | 2,526.67 | 3 |
| Fractura | Privado | Quito | 3,610.00 | 1 |
| Fractura | Publico | Ambato | 2,680.33 | 3 |
| Fractura | Sin seguro | Guayaquil | 568.00 | 2 |
| Hipertensión | Mixto | Guayaquil | 222.00 | 1 |
| Hipertensión | Privado | Ambato | 232.00 | 1 |
| Hipertensión | Publico | Guayaquil | 328.00 | 1 |
| Hipertensión | Sin seguro | Loja | 218.00 | 1 |
| Neumonía | Mixto | Quito | 1,385.00 | 1 |
| Neumonía | Privado | Ambato | 244.00 | 2 |
| Neumonía | Publico | Loja | 1,124.00 | 3 |
| Neumonía | Sin seguro | Guayaquil | 341.00 | 2 |

Los promedios más altos del conjunto son **Cáncer/Mixto en Ambato ($4,350.00)** y **Fractura/Privado en Quito ($3,610.00)**. El promedio global por diagnóstico y seguro (sin desglose de ciudad) está en `resultados/q3_promedio_por_diagnostico_seguro.csv`; por ejemplo, Fractura/Publico promedia $2,329.44 en 9 visitas.

## 6. Notas metodológicas

- **MOLAP:** las agregaciones multidimensionales se precalculan en `mv_cubo_molap` (`GROUPING SETS`) y las consultas también demuestran `ROLLUP`/`CUBE` sobre la vista materializada. Las tres respuestas obtenidas desde el cubo coinciden con las consultas directas.
- **Empates:** se usa `DENSE_RANK()` en lugar de `ROW_NUMBER()` para no descartar ciudades empatadas en el primer lugar.
- **Tamaño muestral:** muchos cruces diagnóstico × seguro × ciudad tienen una sola visita; el promedio es descriptivo de la muestra y no debe interpretarse como una diferencia estadística entre ciudades. La columna `num_visitas` permite evaluar cada promedio.
- **Integridad:** 100 filas en staging, 100 en hechos, 100 en la vista materializada y 100 cubiertas por cada nivel del cubo; no hay claves huérfanas.
- **Moneda:** los costos se expresan en dólares, tal como aparecen en el CSV original.
