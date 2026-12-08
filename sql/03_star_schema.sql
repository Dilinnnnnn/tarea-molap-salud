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
