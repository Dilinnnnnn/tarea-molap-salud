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
