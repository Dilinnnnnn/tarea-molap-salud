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
