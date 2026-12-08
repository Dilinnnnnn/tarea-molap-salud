<div align="center">

# INFORME DE PRÁCTICA — TAREA MOLAP

**Escuela Politécnica Nacional**  
**Asignatura:** Business Intelligence  
**Paralelo:** GR2  
**Integrantes:** Dilan Real · Marco Rios · Carlos Guallichico · Axel Manotoa  
**Fecha:** 8 de diciembre de 2026

</div>

---

## Índice

1. [Introducción](#s1)
2. [Modelo estrella](#s2)
   - [2.1 Tabla de hechos y dimensiones](#s21)
3. [Vista de datos materializada y cubo MOLAP](#s3)
4. [Consultas MOLAP y resultados](#s4)
   - [4.1 Costo total por especialidad, ciudad y mes](#s41)
   - [4.2 Ciudades con más emergencias por mes y género](#s42)
   - [4.3 Costo promedio por diagnóstico y tipo de seguro](#s43)
5. [Conclusiones](#s5)
6. [Referencias bibliográficas](#s6)
7. [Declaración de porcentaje de uso de IA](#s7)

<a id="s1"></a>

## 1. Introducción

El presente informe documenta la implementación de un modelo analítico multidimensional (MOLAP) a partir del dataset `salud.csv`, que contiene 100 atenciones médicas registradas entre el 5 de enero y el 3 de marzo de 2023. El trabajo busca responder tres preguntas de negocio: el costo total de atención por especialidad, ciudad y mes; las ciudades con mayor número de emergencias por mes y género; y el costo promedio por visita según diagnóstico y tipo de seguro, identificando la ciudad donde ese promedio es más alto.

Para ello se construyó un modelo estrella con una tabla de hechos y diez dimensiones, una vista de datos materializada que persiste el star-join y un cubo preagregado mediante `GROUPING SETS`. Las consultas emplean `ROLLUP`, `CUBE` y funciones de ventana para respetar empates. Todo el código se encuentra en el directorio [`sql/`](sql/) y los resultados exportados en [`resultados/`](resultados/).

<a id="s2"></a>

## 2. Modelo estrella

El grano de la tabla de hechos es **una visita médica**. Se eligió este nivel porque cada fila del CSV representa una atención concreta y permite agregar costos, días de estadía y emergencias sin pérdida de información. Las dimensiones son conformadas y utilizan claves sustitutas generadas con `ROW_NUMBER()`, lo que aísla el modelo de cambios en los valores naturales.

<a id="s21"></a>

### 2.1 Tabla de hechos y dimensiones

**Figura 1. Modelo estrella del dataset de atenciones médicas**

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
        int is_emergency
        decimal total_cost
    }
```

La Figura 1 muestra la tabla central `fact_visits` rodeada por sus diez dimensiones. Cada relación es de uno a muchos: un miembro de una dimensión puede aparecer en varias visitas, mientras que cada visita referencia exactamente un miembro por dimensión. Las medidas aditivas son `total_cost`, `cost_medicine`, `cost_procedure`, `length_of_stay_days` e `is_emergency`.

**Tabla 1. Inventario de objetos del modelo**

| Objeto | Tipo | Registros | Función |
|---|---|---:|---|
| `stg_visits` | Staging | 100 | Espejo del CSV original |
| `dim_date` | Dimensión | 55 | Fecha, año, trimestre, mes y día |
| `dim_city` | Dimensión | 5 | Ciudad de atención |
| `dim_patient` | Dimensión | 100 | Identificador, género, edad y grupo etario |
| `dim_doctor` | Dimensión | 51 | Médico tratante |
| `dim_specialty` | Dimensión | 6 | Especialidad |
| `dim_department` | Dimensión | 5 | Departamento hospitalario |
| `dim_diagnosis` | Dimensión | 7 | Grupo diagnóstico |
| `dim_procedure` | Dimensión | 5 | Tipo de procedimiento |
| `dim_insurance` | Dimensión | 4 | Tipo de seguro |
| `dim_outcome` | Dimensión | 4 | Resultado de la atención |
| `fact_visits` | Hechos | 100 | Grano: una visita |
| `mv_olap_visits` | Vista materializada | 100 | Star-join desnormalizado |
| `mv_cubo_molap` | Cubo materializado | 133 | Agregados precalculados |

La Tabla 1 cuantifica cada objeto del pipeline. La coincidencia de 100 registros entre staging, hechos y vista materializada confirma que no se perdieron ni duplicaron visitas durante la carga; las 133 filas del cubo son la suma de los cuatro niveles de agregación (48 + 26 + 58 + 1).

<a id="s3"></a>

## 3. Vista de datos materializada y cubo MOLAP

Se implementaron dos estructuras persistidas. `mv_olap_visits` es una vista materializada que une la tabla de hechos con sus diez dimensiones y expone columnas listas para análisis (`mes_label`, `city`, `specialty`, `diagnosis`, `insurance`, `gender`, `is_emergency`, `total_cost`). `mv_cubo_molap` aplica `GROUPING SETS` sobre esa vista para precomputar tres rutas de agregación —una por cada pregunta— más el total general, y etiqueta cada fila con la columna `nivel`.

**Figura 2. Flujo de datos desde el CSV hasta las consultas MOLAP**

```mermaid
flowchart LR
    A[salud.csv] --> B[stg_visits]
    B --> C[Dimensiones]
    B --> D[fact_visits]
    C --> D
    D --> E[mv_olap_visits]
    E --> F[mv_cubo_molap]
    E --> G[Consultas ROLLUP / CUBE]
    F --> H[Consultas sobre cubo]
```

La Figura 2 describe el orden de ejecución obligatorio: el staging debe cargarse antes de generar las dimensiones; después se puebla la tabla de hechos, se materializa el join y, finalmente, se calcula el cubo. En PostgreSQL se utiliza `CREATE MATERIALIZED VIEW` y `REFRESH MATERIALIZED VIEW`; en el entorno local de verificación se empleó DuckDB, donde el equivalente físico es `CREATE TABLE AS SELECT`.

<a id="s4"></a>

## 4. Consultas MOLAP y resultados

Las tres consultas principales se muestran a continuación en forma resumida; el código completo, incluidas las verificaciones del cubo, está en [`sql/06_consultas_molap.sql`](sql/06_consultas_molap.sql).

<a id="s41"></a>

### 4.1 Costo total por especialidad, ciudad y mes

Se aplica `ROLLUP(specialty, city, month)` para obtener el detalle y los subtotales jerárquicos en una sola pasada:

```sql
SELECT specialty, city, mes_label AS month,
       ROUND(SUM(total_cost), 2) AS costo_total, COUNT(*) AS num_visitas
FROM mv_olap_visits
GROUP BY ROLLUP (specialty, city, month)
ORDER BY GROUPING(specialty), specialty, GROUPING(city), city, GROUPING(month), month;
```

**Tabla 2. Diez combinaciones de mayor costo por especialidad, ciudad y mes**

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

La Tabla 2 presenta el ranking de las 48 combinaciones existentes. La combinación Traumatología–Ambato–febrero concentra el mayor costo ($16,001.00). El costo total general del periodo es **$99,128.05**.

**Tabla 3. Costo total agregado por especialidad**

| Especialidad | Costo total | Visitas |
|---|---:|---:|
| Traumatología | 58,263.75 | 26 |
| Oncología | 14,766.00 | 8 |
| Medicina General | 14,952.70 | 33 |
| Neumología | 4,711.40 | 11 |
| Ginecología | 3,365.00 | 7 |
| Cardiología | 3,069.20 | 15 |

La Tabla 3 evidencia que Traumatología aporta cerca del 59 % del costo total, impulsada por procedimientos quirúrgicos de mayor valor. El detalle completo de las 48 combinaciones se entrega en [`resultados/q1_costo_especialidad_ciudad_mes.csv`](resultados/q1_costo_especialidad_ciudad_mes.csv).

<a id="s42"></a>

### 4.2 Ciudades con más emergencias por mes y género

Se calcula un cubo `CUBE(gender, city)` dentro de cada mes y se aplica `DENSE_RANK()` sobre el conteo de emergencias para conservar todos los empates:

```sql
WITH cubo AS (
    SELECT mes_label AS month, gender, city,
           GROUPING(gender) AS g_gender, GROUPING(city) AS g_city,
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
FROM detalle WHERE rnk = 1
ORDER BY month, gender, city;
```

**Tabla 4. Ciudad(es) con el mayor número de emergencias por mes y género**

| Mes | Género | Ciudad(es) | Emergencias |
|---|---|---|---:|
| 2023-01 | F | Guayaquil | 3 |
| 2023-01 | M | Loja | 3 |
| 2023-02 | F | Ambato y Quito (empate) | 3 |
| 2023-02 | M | Quito | 5 |
| 2023-03 | F | Quito | 1 |
| 2023-03 | M | Ambato | 1 |

La Tabla 4 responde la pregunta para los seis grupos mes–género. El valor máximo absoluto lo alcanza Quito en febrero, género masculino, con 5 emergencias. En febrero–femenino se produce un empate entre Ambato y Quito, resuelto con `DENSE_RANK()` en lugar de descartar una de las dos ciudades.

<a id="s43"></a>

### 4.3 Costo promedio por diagnóstico y tipo de seguro

Se calcula `AVG(total_cost)` con `CUBE(diagnosis, insurance, city)` y se selecciona la ciudad o ciudades con promedio máximo dentro de cada par diagnóstico–seguro:

```sql
WITH cubo AS (
    SELECT diagnosis, insurance, city,
           GROUPING(diagnosis) AS g_diag,
           GROUPING(insurance) AS g_ins,
           GROUPING(city) AS g_city,
           AVG(total_cost) AS costo_promedio,
           COUNT(*) AS num_visitas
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
FROM detalle WHERE rnk = 1
ORDER BY diagnosis, insurance, city;
```

**Tabla 5. Ciudad con el costo promedio por visita más alto según diagnóstico y seguro**

| Diagnóstico | Seguro | Ciudad(es) | Promedio | Visitas |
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
| Embarazo | Privado | Ambato y Loja (empate) | 218.00 | 1 c/u |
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

La Tabla 5 contiene los 23 pares diagnóstico–seguro presentes en los datos. Los promedios más elevados corresponden a Cáncer/Mixto en Ambato ($4,350.00) y Fractura/Privado en Quito ($3,610.00). Dado que varios cruces disponen de una sola visita, la columna "Visitas" permite relativizar cada promedio. El promedio global por diagnóstico y seguro, sin desglose de ciudad, se entrega en [`resultados/q3_promedio_por_diagnostico_seguro.csv`](resultados/q3_promedio_por_diagnostico_seguro.csv).

<a id="s5"></a>

## 5. Conclusiones

La implementación del modelo estrella permitió responder las tres preguntas con una sola estructura de hechos y dimensiones reutilizable. La preagregación en `mv_cubo_molap` evita recalcular los `GROUPING SETS` en cada consulta y sus resultados coinciden exactamente con los obtenidos directamente sobre la vista materializada. Se verificó la integridad del pipeline: 100 filas en staging, 100 en hechos, 100 en la vista y 100 cubiertas por cada nivel del cubo, sin claves huérfanas. Como limitación, el tamaño de la muestra (100 visitas en tres meses) produce celdas con una sola observación, por lo que los promedios por ciudad se presentan como valores descriptivos y no como evidencia de diferencias estadísticas.

<a id="s6"></a>

## 6. Referencias bibliográficas

Codd, E. F. (1970). A relational model of data for large shared data banks. *Communications of the ACM, 13*(6), 377–387. https://doi.org/10.1145/362384.362685

Date, C. J. (2003). *An introduction to database systems* (8.ª ed.). Addison-Wesley.

DuckDB. (2026). *DuckDB documentation*. https://duckdb.org/docs/

Kimball, R., & Ross, M. (2013). *The data warehouse toolkit: The definitive guide to dimensional modeling* (3.ª ed.). Wiley.

PostgreSQL Global Development Group. (2026). *PostgreSQL 17 documentation*. https://www.postgresql.org/docs/

Escuela Politécnica Nacional. (2026). *Dataset de atenciones médicas: salud.csv* [Archivo de datos]. Material de práctica de la asignatura Business Intelligence.

<a id="s7"></a>

## 7. Declaración de porcentaje de uso de IA

Se declara un uso del **30 % de herramientas de inteligencia artificial** (WorkBuddy AI) como apoyo para comprender y orientar la construcción de las consultas MOLAP (`GROUPING SETS`, `CUBE` y `ROLLUP`), el funcionamiento de las vistas materializadas y la organización de los datos en el modelo estrella. El 70 % restante —revisión de los cálculos, validación de resultados y redacción final— fue realizado por Dilan Real, Marco Rios, Carlos Guallichico y Axel Manotoa.
