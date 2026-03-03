-- =============================================================
--  Vista 7: vw_reporte_pagos_pendientes
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_reporte_pagos_pendientes AS
SELECT
    rp.ID_REPORTE,
    rp.Periodo,
    rp.ID_CONTRATO,
    rp.Nombre_Cliente,
    rp.Direccion,
    rp.Cuotas_Pendientes,
    rp.Deuda_Total,
    rp.Fecha_Reporte
FROM   REPORTE_PAGOS rp
WHERE  rp.Periodo = (
    SELECT MAX(Periodo)
    FROM   REPORTE_PAGOS
)
ORDER  BY rp.Deuda_Total DESC;

-- Prueba
SELECT * FROM vw_reporte_pagos_pendientes;