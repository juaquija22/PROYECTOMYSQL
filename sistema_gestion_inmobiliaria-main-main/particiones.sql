
USE proyecto_inmobiliaria;


-- =============================================================
--  PASO 1 — RESPALDAR DATOS EXISTENTES
-- =============================================================

CREATE TABLE IF NOT EXISTS REPORTE_PAGOS_BACKUP
SELECT * FROM REPORTE_PAGOS;


-- =============================================================
--  PASO 2 — ELIMINAR TABLA ORIGINAL
-- =============================================================

DROP TABLE IF EXISTS REPORTE_PAGOS;


-- =============================================================
--  PASO 3 — RECREAR CON PARTICIÓN RANGE POR AÑO
-- =============================================================

CREATE TABLE REPORTE_PAGOS (
    ID_REPORTE        INT           NOT NULL AUTO_INCREMENT,
    Periodo           VARCHAR(7)    NOT NULL,
    ID_CONTRATO       INT           NOT NULL,
    Nombre_Cliente    VARCHAR(200)  NOT NULL,
    Direccion         VARCHAR(200)  NOT NULL,
    Cuotas_Pendientes INT           NOT NULL DEFAULT 0,
    Deuda_Total       BIGINT        NOT NULL DEFAULT 0,
    Fecha_Reporte     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

   
    CONSTRAINT PK_REPORTE_PAGOS PRIMARY KEY (ID_REPORTE, Fecha_Reporte)
)
ENGINE = InnoDB

-- -------------------------------------------------------
-- PARTITION BY RANGE
-- Divide la tabla en segmentos físicos por año.
-- -------------------------------------------------------
PARTITION BY RANGE ( YEAR(Fecha_Reporte) ) (

    -- Reportes generados en 2024
    PARTITION p2024 VALUES LESS THAN (2025),

    -- Reportes generados en 2025
    PARTITION p2025 VALUES LESS THAN (2026),

    -- Reportes generados en 2026
    PARTITION p2026 VALUES LESS THAN (2027),

    -- Reportes generados en 2027
    PARTITION p2027 VALUES LESS THAN (2028),

    -- MAXVALUE captura cualquier año futuro no previsto
 
    PARTITION p_futuros VALUES LESS THAN MAXVALUE
);


-- =============================================================
--  PASO 4 — RESTAURAR DATOS DEL RESPALDO
-- =============================================================

INSERT INTO REPORTE_PAGOS (
    ID_REPORTE,
    Periodo,
    ID_CONTRATO,
    Nombre_Cliente,
    Direccion,
    Cuotas_Pendientes,
    Deuda_Total,
    Fecha_Reporte
)
SELECT
    ID_REPORTE,
    Periodo,
    ID_CONTRATO,
    Nombre_Cliente,
    Direccion,
    Cuotas_Pendientes,
    Deuda_Total,
    Fecha_Reporte
FROM REPORTE_PAGOS_BACKUP;


-- =============================================================
--  PASO 5 — ELIMINAR TABLA DE RESPALDO
-- =============================================================

DROP TABLE IF EXISTS REPORTE_PAGOS_BACKUP;


-- =============================================================
--  VERIFICACIÓN
-- =============================================================

-- Ver las particiones creadas y cuántas filas tiene cada una
SELECT
    PARTITION_NAME,
    PARTITION_DESCRIPTION   AS Hasta_Año,
    TABLE_ROWS              AS Filas_Estimadas
FROM   information_schema.PARTITIONS
WHERE  TABLE_SCHEMA = 'proyecto_inmobiliaria'
  AND  TABLE_NAME   = 'REPORTE_PAGOS'
ORDER  BY PARTITION_ORDINAL_POSITION;

-- Ver estructura completa de la tabla con sus particiones
SHOW CREATE TABLE REPORTE_PAGOS;

-- Prueba: consultar solo la partición de 2025
SELECT *
FROM   REPORTE_PAGOS PARTITION (p2025);

-- Consulta normal
SELECT *
FROM   REPORTE_PAGOS
WHERE  Periodo = '2025-03'
ORDER  BY Deuda_Total DESC;