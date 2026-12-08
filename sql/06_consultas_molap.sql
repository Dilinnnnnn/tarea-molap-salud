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
