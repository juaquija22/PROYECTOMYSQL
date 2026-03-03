-- =============================================================
--  Vista 5: vw_historial_pagos
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_historial_pagos AS
SELECT
    pg.ID_PAGO,
    c.ID_CONTRATO,
    tc.Tipo_Contrato,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido) AS Cliente,
    pr.Direccion                                        AS Propiedad,
    pg.Fecha_Pago,
    pg.Valor_Pagado,
    mp.Medio_Pago,
    pg.Referencia,
    pg.Observaciones
FROM       PAGO          pg
INNER JOIN CONTRATO      c   ON pg.ID_CONTRATO     = c.ID_CONTRATO
INNER JOIN TIPO_CONTRATO tc  ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
INNER JOIN CLIENTE       cl  ON c.ID_CLIENTE       = cl.ID_CLIENTE
INNER JOIN PERSONA       per ON cl.ID_PERSONA      = per.ID_PERSONA
INNER JOIN PROPIEDAD     pr  ON c.ID_PROPIEDAD     = pr.ID_PROPIEDAD
INNER JOIN MEDIO_PAGO    mp  ON pg.ID_MEDIO        = mp.ID_MEDIO
ORDER  BY pg.Fecha_Pago DESC;

-- Prueba
SELECT * FROM vw_historial_pagos;