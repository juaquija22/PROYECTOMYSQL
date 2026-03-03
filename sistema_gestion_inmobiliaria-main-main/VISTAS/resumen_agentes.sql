-- =============================================================
--  Vista 6: vw_resumen_agentes
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_resumen_agentes AS
SELECT
    a.ID_AGENTE,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido)     AS Agente,
    per.Email,
    COUNT(c.ID_CONTRATO)                                    AS Total_Contratos,
    SUM(CASE WHEN c.ID_TIPO_CONTRATO = 1
             THEN 1 ELSE 0 END)                             AS Contratos_Arriendo,
    SUM(CASE WHEN c.ID_TIPO_CONTRATO = 2
             THEN 1 ELSE 0 END)                             AS Contratos_Venta,
    COALESCE(SUM(c.Valor_Total), 0)                         AS Valor_Total_Gestionado,
    -- Comisión del 5% solo sobre contratos de Venta
    COALESCE(SUM(
        CASE WHEN c.ID_TIPO_CONTRATO = 2
             THEN ROUND(c.Valor_Total * 5 / 100, 2)
             ELSE 0
        END
    ), 0)                                                   AS Total_Comisiones
FROM       AGENTE   a
INNER JOIN PERSONA  per ON a.ID_PERSONA = per.ID_PERSONA
LEFT  JOIN CONTRATO c   ON a.ID_AGENTE  = c.ID_AGENTE
GROUP  BY a.ID_AGENTE, per.Primer_Nombre, per.Primer_Apellido, per.Email;

-- Prueba
SELECT * FROM vw_resumen_agentes;