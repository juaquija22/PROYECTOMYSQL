-- =============================================================
--  Vista 4: vw_cuotas_pendientes
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_cuotas_pendientes AS
SELECT
    ca.ID_CUOTA,
    c.ID_CONTRATO,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido) AS Cliente,
    per.Telefono,
    per.Email,
    pr.Direccion                                        AS Propiedad,
    ca.Fecha_Vencimiento,
    ca.Valor_Cuota,
    ec.Estado_Cuota,
    ca.Fecha_Pago_Real
FROM       CUOTA_ARRIENDO ca
INNER JOIN CONTRATO       c   ON ca.ID_CONTRATO   = c.ID_CONTRATO
INNER JOIN CLIENTE        cl  ON c.ID_CLIENTE     = cl.ID_CLIENTE
INNER JOIN PERSONA        per ON cl.ID_PERSONA    = per.ID_PERSONA
INNER JOIN PROPIEDAD      pr  ON c.ID_PROPIEDAD   = pr.ID_PROPIEDAD
INNER JOIN ESTADO_CUOTA   ec  ON ca.ID_ESTADO_CUO = ec.ID_ESTADO_CUO
WHERE  ca.ID_ESTADO_CUO IN (1, 3)
ORDER  BY ca.Fecha_Vencimiento ASC;

-- Prueba
SELECT * FROM vw_cuotas_pendientes;