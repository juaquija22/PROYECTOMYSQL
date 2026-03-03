-- =============================================================
--  Vista 3: vw_contratos_vigentes
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_contratos_vigentes AS
SELECT
    c.ID_CONTRATO,
    tc.Tipo_Contrato,
    pr.Direccion                                         AS Propiedad,
    tp.Tipo_Propiedad,
    CONCAT(pcl.Primer_Nombre, ' ', pcl.Primer_Apellido) AS Cliente,
    pcl.Telefono                                         AS Telefono_Cliente,
    pcl.Email                                            AS Email_Cliente,
    CONCAT(pag.Primer_Nombre, ' ', pag.Primer_Apellido) AS Agente,
    c.Fecha_Inicio,
    c.Fecha_Fin,
    c.Valor_Mensual,
    c.Valor_Total,
    ec.Estado_Contrato
FROM       CONTRATO        c
INNER JOIN TIPO_CONTRATO   tc  ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
INNER JOIN PROPIEDAD       pr  ON c.ID_PROPIEDAD     = pr.ID_PROPIEDAD
INNER JOIN TIPO_PROPIEDAD  tp  ON pr.ID_TIPO         = tp.ID_TIPO
INNER JOIN CLIENTE         cl  ON c.ID_CLIENTE       = cl.ID_CLIENTE
INNER JOIN PERSONA         pcl ON cl.ID_PERSONA      = pcl.ID_PERSONA
INNER JOIN AGENTE          a   ON c.ID_AGENTE        = a.ID_AGENTE
INNER JOIN PERSONA         pag ON a.ID_PERSONA       = pag.ID_PERSONA
INNER JOIN ESTADO_CONTRATO ec  ON c.ID_ESTADO_CON    = ec.ID_ESTADO_CON
WHERE  c.ID_ESTADO_CON = 1;

-- Prueba
SELECT * FROM vw_contratos_vigentes;