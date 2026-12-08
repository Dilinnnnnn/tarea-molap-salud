# Resultados de las consultas MOLAP

Generados automáticamente por `scripts/run_duckdb.py` sobre `data/salud.csv`.

## q1_costo_especialidad_ciudad_mes

| specialty | city | month | costo_total | num_visitas | nivel |
|---|---|---|---|---|---|
| Cardiología | Ambato | 2023-02 | 454.00 | 2 | detalle |
| Cardiología | Ambato | TOTAL | 454.00 | 2 | subtotal especialidad-ciudad |
| Cardiología | Cuenca | 2023-01 | 855.50 | 5 | detalle |
| Cardiología | Cuenca | 2023-02 | 384.00 | 2 | detalle |
| Cardiología | Cuenca | TOTAL | 1239.50 | 7 | subtotal especialidad-ciudad |
| Cardiología | Guayaquil | 2023-02 | 222.00 | 1 | detalle |
| Cardiología | Guayaquil | TOTAL | 222.00 | 1 | subtotal especialidad-ciudad |
| Cardiología | Loja | 2023-02 | 196.00 | 1 | detalle |
| Cardiología | Loja | 2023-03 | 218.00 | 1 | detalle |
| Cardiología | Loja | TOTAL | 414.00 | 2 | subtotal especialidad-ciudad |
| Cardiología | Quito | 2023-01 | 539.70 | 2 | detalle |
| Cardiología | Quito | 2023-02 | 200.00 | 1 | detalle |
| Cardiología | Quito | TOTAL | 739.70 | 3 | subtotal especialidad-ciudad |
| Cardiología | TOTAL | TOTAL | 3069.20 | 15 | subtotal especialidad |
| Ginecología | Ambato | 2023-01 | 214.00 | 1 | detalle |
| Ginecología | Ambato | 2023-02 | 218.00 | 1 | detalle |
| Ginecología | Ambato | TOTAL | 432.00 | 2 | subtotal especialidad-ciudad |
| Ginecología | Guayaquil | 2023-01 | 1170.00 | 1 | detalle |
| Ginecología | Guayaquil | TOTAL | 1170.00 | 1 | subtotal especialidad-ciudad |
| Ginecología | Loja | 2023-02 | 648.00 | 3 | detalle |
| Ginecología | Loja | TOTAL | 648.00 | 3 | subtotal especialidad-ciudad |
| Ginecología | Quito | 2023-01 | 1115.00 | 1 | detalle |
| Ginecología | Quito | TOTAL | 1115.00 | 1 | subtotal especialidad-ciudad |
| Ginecología | TOTAL | TOTAL | 3365.00 | 7 | subtotal especialidad |
| Medicina General | Ambato | 2023-01 | 1076.00 | 3 | detalle |
| Medicina General | Ambato | 2023-02 | 284.00 | 1 | detalle |
| Medicina General | Ambato | TOTAL | 1360.00 | 4 | subtotal especialidad-ciudad |
| Medicina General | Cuenca | 2023-01 | 1580.50 | 1 | detalle |
| Medicina General | Cuenca | 2023-02 | 979.00 | 4 | detalle |
| Medicina General | Cuenca | TOTAL | 2559.50 | 5 | subtotal especialidad-ciudad |
| Medicina General | Guayaquil | 2023-01 | 1286.30 | 4 | detalle |
| Medicina General | Guayaquil | 2023-02 | 2418.00 | 5 | detalle |
| Medicina General | Guayaquil | TOTAL | 3704.30 | 9 | subtotal especialidad-ciudad |
| Medicina General | Loja | 2023-01 | 1854.00 | 2 | detalle |
| Medicina General | Loja | 2023-02 | 803.00 | 4 | detalle |
| Medicina General | Loja | 2023-03 | 206.00 | 1 | detalle |
| Medicina General | Loja | TOTAL | 2863.00 | 7 | subtotal especialidad-ciudad |
| Medicina General | Quito | 2023-01 | 448.90 | 2 | detalle |
| Medicina General | Quito | 2023-02 | 3737.00 | 5 | detalle |
| Medicina General | Quito | 2023-03 | 280.00 | 1 | detalle |
| Medicina General | Quito | TOTAL | 4465.90 | 8 | subtotal especialidad-ciudad |
| Medicina General | TOTAL | TOTAL | 14952.70 | 33 | subtotal especialidad |
| Neumología | Ambato | 2023-01 | 250.00 | 1 | detalle |
| Neumología | Ambato | 2023-02 | 238.00 | 1 | detalle |
| Neumología | Ambato | TOTAL | 488.00 | 2 | subtotal especialidad-ciudad |
| Neumología | Cuenca | 2023-02 | 250.00 | 1 | detalle |
| Neumología | Cuenca | TOTAL | 250.00 | 1 | subtotal especialidad-ciudad |
| Neumología | Guayaquil | 2023-02 | 490.00 | 2 | detalle |
| Neumología | Guayaquil | 2023-03 | 222.00 | 1 | detalle |
| Neumología | Guayaquil | TOTAL | 712.00 | 3 | subtotal especialidad-ciudad |
| Neumología | Loja | 2023-01 | 202.00 | 1 | detalle |
| Neumología | Loja | 2023-02 | 1585.00 | 1 | detalle |
| Neumología | Loja | TOTAL | 1787.00 | 2 | subtotal especialidad-ciudad |
| Neumología | Quito | 2023-01 | 1010.40 | 1 | detalle |
| Neumología | Quito | 2023-02 | 464.00 | 2 | detalle |
| Neumología | Quito | TOTAL | 1474.40 | 3 | subtotal especialidad-ciudad |
| Neumología | TOTAL | TOTAL | 4711.40 | 11 | subtotal especialidad |
| Oncología | Ambato | 2023-01 | 4350.00 | 1 | detalle |
| Oncología | Ambato | TOTAL | 4350.00 | 1 | subtotal especialidad-ciudad |
| Oncología | Guayaquil | 2023-01 | 280.00 | 1 | detalle |
| Oncología | Guayaquil | TOTAL | 280.00 | 1 | subtotal especialidad-ciudad |
| Oncología | Loja | 2023-01 | 8920.00 | 4 | detalle |
| Oncología | Loja | 2023-02 | 1216.00 | 2 | detalle |
| Oncología | Loja | TOTAL | 10136.00 | 6 | subtotal especialidad-ciudad |
| Oncología | TOTAL | TOTAL | 14766.00 | 8 | subtotal especialidad |
| Traumatología | Ambato | 2023-01 | 826.00 | 1 | detalle |
| Traumatología | Ambato | 2023-02 | 16001.00 | 6 | detalle |
| Traumatología | Ambato | 2023-03 | 3620.00 | 1 | detalle |
| Traumatología | Ambato | TOTAL | 20447.00 | 8 | subtotal especialidad-ciudad |
| Traumatología | Cuenca | 2023-01 | 3810.00 | 1 | detalle |
| Traumatología | Cuenca | 2023-02 | 9820.00 | 5 | detalle |
| Traumatología | Cuenca | 2023-03 | 884.00 | 1 | detalle |
| Traumatología | Cuenca | TOTAL | 14514.00 | 7 | subtotal especialidad-ciudad |
| Traumatología | Guayaquil | 2023-01 | 4568.75 | 2 | detalle |
| Traumatología | Guayaquil | 2023-02 | 2684.00 | 3 | detalle |
| Traumatología | Guayaquil | TOTAL | 7252.75 | 5 | subtotal especialidad-ciudad |
| Traumatología | Quito | 2023-01 | 4910.00 | 3 | detalle |
| Traumatología | Quito | 2023-02 | 11140.00 | 3 | detalle |
| Traumatología | Quito | TOTAL | 16050.00 | 6 | subtotal especialidad-ciudad |
| Traumatología | TOTAL | TOTAL | 58263.75 | 26 | subtotal especialidad |
| TOTAL | TOTAL | TOTAL | 99128.05 | 100 | total general |

## q1_top10_combinaciones

| specialty | city | month | costo_total | num_visitas |
|---|---|---|---|---|
| Traumatología | Ambato | 2023-02 | 16001.00 | 6 |
| Traumatología | Quito | 2023-02 | 11140.00 | 3 |
| Traumatología | Cuenca | 2023-02 | 9820.00 | 5 |
| Oncología | Loja | 2023-01 | 8920.00 | 4 |
| Traumatología | Quito | 2023-01 | 4910.00 | 3 |
| Traumatología | Guayaquil | 2023-01 | 4568.75 | 2 |
| Oncología | Ambato | 2023-01 | 4350.00 | 1 |
| Traumatología | Cuenca | 2023-01 | 3810.00 | 1 |
| Medicina General | Quito | 2023-02 | 3737.00 | 5 |
| Traumatología | Ambato | 2023-03 | 3620.00 | 1 |

## q2_ciudades_mas_emergencias

| month | gender | city | num_emergencias |
|---|---|---|---|
| 2023-01 | F | Guayaquil | 3 |
| 2023-01 | M | Loja | 3 |
| 2023-02 | F | Ambato | 3 |
| 2023-02 | F | Quito | 3 |
| 2023-02 | M | Quito | 5 |
| 2023-03 | F | Quito | 1 |
| 2023-03 | M | Ambato | 1 |

## q2_detalle_emergencias

| month | gender | city | num_emergencias |
|---|---|---|---|
| 2023-01 | F | Guayaquil | 3 |
| 2023-01 | F | Ambato | 2 |
| 2023-01 | F | Cuenca | 2 |
| 2023-01 | F | Quito | 1 |
| 2023-01 | M | Loja | 3 |
| 2023-01 | M | Ambato | 2 |
| 2023-01 | M | Guayaquil | 1 |
| 2023-01 | M | Quito | 1 |
| 2023-02 | F | Ambato | 3 |
| 2023-02 | F | Quito | 3 |
| 2023-02 | F | Cuenca | 1 |
| 2023-02 | F | Guayaquil | 1 |
| 2023-02 | M | Quito | 5 |
| 2023-02 | M | Cuenca | 3 |
| 2023-02 | M | Guayaquil | 3 |
| 2023-02 | M | Ambato | 2 |
| 2023-02 | M | Loja | 1 |
| 2023-03 | F | Quito | 1 |
| 2023-03 | M | Ambato | 1 |

## q3_ciudades_costo_promedio_mas_alto

| diagnosis | insurance | city | costo_promedio | num_visitas |
|---|---|---|---|---|
| Covid-19 | Mixto | Quito | 280.0 | 1 |
| Covid-19 | Publico | Cuenca | 1580.5 | 1 |
| Covid-19 | Sin seguro | Guayaquil | 282.0 | 1 |
| Cáncer | Mixto | Ambato | 4350.0 | 1 |
| Cáncer | Privado | Loja | 2393.75 | 4 |
| Cáncer | Publico | Loja | 235.0 | 1 |
| Cáncer | Sin seguro | Loja | 326.0 | 1 |
| Diabetes | Privado | Guayaquil | 228.3 | 1 |
| Diabetes | Publico | Cuenca | 200.5 | 2 |
| Embarazo | Privado | Ambato | 218.0 | 1 |
| Embarazo | Privado | Loja | 218.0 | 1 |
| Embarazo | Publico | Guayaquil | 1170.0 | 1 |
| Fractura | Mixto | Quito | 2526.67 | 3 |
| Fractura | Privado | Quito | 3610.0 | 1 |
| Fractura | Publico | Ambato | 2680.33 | 3 |
| Fractura | Sin seguro | Guayaquil | 568.0 | 2 |
| Hipertensión | Mixto | Guayaquil | 222.0 | 1 |
| Hipertensión | Privado | Ambato | 232.0 | 1 |
| Hipertensión | Publico | Guayaquil | 328.0 | 1 |
| Hipertensión | Sin seguro | Loja | 218.0 | 1 |
| Neumonía | Mixto | Quito | 1385.0 | 1 |
| Neumonía | Privado | Ambato | 244.0 | 2 |
| Neumonía | Publico | Loja | 1124.0 | 3 |
| Neumonía | Sin seguro | Guayaquil | 341.0 | 2 |

## q3_promedio_por_diagnostico_seguro

| diagnosis | insurance | costo_promedio | num_visitas |
|---|---|---|---|
| Covid-19 | Mixto | 280.0 | 1 |
| Covid-19 | Publico | 500.25 | 6 |
| Covid-19 | Sin seguro | 282.0 | 1 |
| Cáncer | Mixto | 2315.0 | 2 |
| Cáncer | Privado | 2393.75 | 4 |
| Cáncer | Publico | 235.0 | 1 |
| Cáncer | Sin seguro | 326.0 | 1 |
| Diabetes | Privado | 216.07 | 4 |
| Diabetes | Publico | 194.8 | 5 |
| Embarazo | Privado | 218.0 | 2 |
| Embarazo | Publico | 585.8 | 5 |
| Fractura | Mixto | 1536.8 | 10 |
| Fractura | Privado | 2216.68 | 10 |
| Fractura | Publico | 2329.44 | 9 |
| Fractura | Sin seguro | 461.63 | 3 |
| Hipertensión | Mixto | 222.0 | 1 |
| Hipertensión | Privado | 208.0 | 3 |
| Hipertensión | Publico | 215.12 | 10 |
| Hipertensión | Sin seguro | 218.0 | 1 |
| Neumonía | Mixto | 836.25 | 4 |
| Neumonía | Privado | 231.0 | 4 |
| Neumonía | Publico | 726.04 | 10 |
| Neumonía | Sin seguro | 322.0 | 3 |

## cubo_resumen_niveles

| nivel | filas_cubo | visitas_agregadas |
|---|---|---|
| Q1_especialidad_ciudad_mes | 48 | 100 |
| Q2_ciudad_mes_genero | 26 | 100 |
| Q3_diagnostico_seguro_ciudad | 58 | 100 |
| TOTAL | 1 | 100 |

## cubo_q1_desde_materializada

| specialty | city | month | costo_total | num_visitas |
|---|---|---|---|---|
| Traumatología | Ambato | 2023-02 | 16001.00 | 6 |
| Traumatología | Quito | 2023-02 | 11140.00 | 3 |
| Traumatología | Cuenca | 2023-02 | 9820.00 | 5 |
| Oncología | Loja | 2023-01 | 8920.00 | 4 |
| Traumatología | Quito | 2023-01 | 4910.00 | 3 |
| Traumatología | Guayaquil | 2023-01 | 4568.75 | 2 |
| Oncología | Ambato | 2023-01 | 4350.00 | 1 |
| Traumatología | Cuenca | 2023-01 | 3810.00 | 1 |
| Medicina General | Quito | 2023-02 | 3737.00 | 5 |
| Traumatología | Ambato | 2023-03 | 3620.00 | 1 |

## cubo_q2_desde_materializada

| month | gender | city | num_emergencias |
|---|---|---|---|
| 2023-01 | F | Guayaquil | 3 |
| 2023-01 | F | Ambato | 2 |
| 2023-01 | F | Cuenca | 2 |
| 2023-01 | F | Quito | 1 |
| 2023-01 | M | Loja | 3 |
| 2023-01 | M | Ambato | 2 |
| 2023-01 | M | Guayaquil | 1 |
| 2023-01 | M | Quito | 1 |
| 2023-02 | F | Ambato | 3 |
| 2023-02 | F | Quito | 3 |
| 2023-02 | F | Cuenca | 1 |
| 2023-02 | F | Guayaquil | 1 |
| 2023-02 | M | Quito | 5 |
| 2023-02 | M | Cuenca | 3 |
| 2023-02 | M | Guayaquil | 3 |

## cubo_q3_desde_materializada

| diagnosis | insurance | city | costo_promedio | num_visitas |
|---|---|---|---|---|
| Covid-19 | Mixto | Quito | 280.0 | 1 |
| Covid-19 | Publico | Cuenca | 1580.5 | 1 |
| Covid-19 | Sin seguro | Guayaquil | 282.0 | 1 |
| Cáncer | Mixto | Ambato | 4350.0 | 1 |
| Cáncer | Privado | Loja | 2393.75 | 4 |
| Cáncer | Publico | Loja | 235.0 | 1 |
| Cáncer | Sin seguro | Loja | 326.0 | 1 |
| Diabetes | Privado | Guayaquil | 228.3 | 1 |
| Diabetes | Publico | Cuenca | 200.5 | 2 |
| Embarazo | Privado | Ambato | 218.0 | 1 |
| Embarazo | Privado | Loja | 218.0 | 1 |
| Embarazo | Publico | Guayaquil | 1170.0 | 1 |
| Fractura | Mixto | Quito | 2526.67 | 3 |
| Fractura | Privado | Quito | 3610.0 | 1 |
| Fractura | Publico | Ambato | 2680.33 | 3 |
| Fractura | Sin seguro | Guayaquil | 568.0 | 2 |
| Hipertensión | Mixto | Guayaquil | 222.0 | 1 |
| Hipertensión | Privado | Ambato | 232.0 | 1 |
| Hipertensión | Publico | Guayaquil | 328.0 | 1 |
| Hipertensión | Sin seguro | Loja | 218.0 | 1 |
| Neumonía | Mixto | Quito | 1385.0 | 1 |
| Neumonía | Privado | Ambato | 244.0 | 2 |
| Neumonía | Publico | Loja | 1124.0 | 3 |
| Neumonía | Sin seguro | Guayaquil | 341.0 | 2 |
