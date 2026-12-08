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
