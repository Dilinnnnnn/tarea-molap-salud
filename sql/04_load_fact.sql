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
