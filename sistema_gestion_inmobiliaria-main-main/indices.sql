
USE proyecto_inmobiliaria;


-- =============================================================
--  BLOQUE 1 — CREACIÓN DE ÍNDICES
-- =============================================================

-- PROPIEDAD — consultada frecuentemente por estado, tipo y barrio
CREATE INDEX idx_propiedad_estado_tipo ON PROPIEDAD (ID_ESTADO, ID_TIPO, Activo);
CREATE INDEX idx_propiedad_barrio      ON PROPIEDAD (ID_BARRIO);

-- CONTRATO — filtrado por tipo, estado, cliente, agente y propiedad
CREATE INDEX idx_contrato_tipo_estado  ON CONTRATO (ID_TIPO_CONTRATO, ID_ESTADO_CON);
CREATE INDEX idx_contrato_cliente      ON CONTRATO (ID_CLIENTE);
CREATE INDEX idx_contrato_agente       ON CONTRATO (ID_AGENTE);
CREATE INDEX idx_contrato_propiedad    ON CONTRATO (ID_PROPIEDAD);

-- CUOTA_ARRIENDO — filtrada por contrato, estado y fecha de vencimiento
CREATE INDEX idx_cuota_contrato_estado ON CUOTA_ARRIENDO (ID_CONTRATO, ID_ESTADO_CUO);
CREATE INDEX idx_cuota_vencimiento     ON CUOTA_ARRIENDO (Fecha_Vencimiento);

-- PAGO — filtrado por contrato y fecha para informes financieros
CREATE INDEX idx_pago_contrato         ON PAGO (ID_CONTRATO);
CREATE INDEX idx_pago_fecha            ON PAGO (Fecha_Pago);

-- PERSONA — búsqueda por documento y nombre
CREATE INDEX idx_persona_documento     ON PERSONA (ID_TIPO_DOC, Num_Documento);
CREATE INDEX idx_persona_nombre        ON PERSONA (Primer_Apellido, Primer_Nombre);

-- REPORTE_PAGOS — consultada por período y contrato
CREATE INDEX idx_reporte_periodo       ON REPORTE_PAGOS (Periodo);
CREATE INDEX idx_reporte_contrato      ON REPORTE_PAGOS (ID_CONTRATO);

-- HISTORIAL_CAMBIOS — consultada por tabla y fecha en auditorías
CREATE INDEX idx_historial_tabla_fecha ON HISTORIAL_CAMBIOS (Nombre_Tabla, Fecha_Cambio);


-- =============================================================
--  BLOQUE 2 — CONSULTAS OPTIMIZADAS
-- =============================================================

-- ------------------------------------------------------------
-- Consulta 1: Propiedades disponibles con tipo y ubicación
-- ------------------------------------------------------------
SELECT
    p.ID_PROPIEDAD,
    p.Direccion,
    tp.Tipo_Propiedad,
    b.Barrio_Vereda,
    b.Estrato,
    p.Area_m2,
    p.Precio_Venta,
    p.Precio_Arriendo
FROM       PROPIEDAD        p
INNER JOIN TIPO_PROPIEDAD   tp ON p.ID_TIPO    = tp.ID_TIPO
INNER JOIN BARRIO           b  ON p.ID_BARRIO  = b.ID_BARRIO
INNER JOIN ESTADO_PROPIEDAD ep ON p.ID_ESTADO  = ep.ID_ESTADO
WHERE  p.ID_ESTADO = 1
  AND  p.Activo   = 1
ORDER  BY tp.Tipo_Propiedad, b.Estrato;


-- ------------------------------------------------------------
-- Consulta 2: Contratos de arriendo vigentes con deuda
-- ------------------------------------------------------------
SELECT
    c.ID_CONTRATO,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido) AS Cliente,
    per.Telefono,
    pr.Direccion                                         AS Propiedad,
    c.Fecha_Inicio,
    c.Fecha_Fin,
    c.Valor_Mensual,
    fn_deuda_pendiente(c.ID_CONTRATO)                   AS Deuda_Pendiente
FROM       CONTRATO  c
INNER JOIN CLIENTE   cl  ON c.ID_CLIENTE   = cl.ID_CLIENTE
INNER JOIN PERSONA   per ON cl.ID_PERSONA  = per.ID_PERSONA
INNER JOIN PROPIEDAD pr  ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
WHERE  c.ID_TIPO_CONTRATO = 1
  AND  c.ID_ESTADO_CON   = 1
ORDER  BY Deuda_Pendiente DESC;


-- ------------------------------------------------------------
-- Consulta 3: Comisiones por agente en ventas
-- ------------------------------------------------------------
SELECT
    a.ID_AGENTE,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido) AS Agente,
    COUNT(c.ID_CONTRATO)                                AS Total_Ventas,
    SUM(c.Valor_Total)                                  AS Valor_Total_Ventas,
    SUM(fn_calcular_comision(c.ID_CONTRATO))            AS Total_Comisiones
FROM       CONTRATO c
INNER JOIN AGENTE   a   ON c.ID_AGENTE  = a.ID_AGENTE
INNER JOIN PERSONA  per ON a.ID_PERSONA = per.ID_PERSONA
WHERE  c.ID_TIPO_CONTRATO = 2
GROUP  BY a.ID_AGENTE, per.Primer_Nombre, per.Primer_Apellido
ORDER  BY Total_Comisiones DESC;


-- ------------------------------------------------------------
-- Consulta 4: Cuotas vencidas con datos del cliente
-- ------------------------------------------------------------
SELECT
    ca.ID_CUOTA,
    c.ID_CONTRATO,
    CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido) AS Cliente,
    per.Telefono,
    pr.Direccion                                        AS Propiedad,
    ca.Fecha_Vencimiento,
    ca.Valor_Cuota,
    ec.Estado_Cuota
FROM       CUOTA_ARRIENDO ca
INNER JOIN CONTRATO       c   ON ca.ID_CONTRATO   = c.ID_CONTRATO
INNER JOIN CLIENTE        cl  ON c.ID_CLIENTE     = cl.ID_CLIENTE
INNER JOIN PERSONA        per ON cl.ID_PERSONA    = per.ID_PERSONA
INNER JOIN PROPIEDAD      pr  ON c.ID_PROPIEDAD   = pr.ID_PROPIEDAD
INNER JOIN ESTADO_CUOTA   ec  ON ca.ID_ESTADO_CUO = ec.ID_ESTADO_CUO
WHERE  ca.ID_ESTADO_CUO = 3
ORDER  BY ca.Fecha_Vencimiento ASC;


-- ------------------------------------------------------------
-- Consulta 5: Reporte mensual de pagos pendientes
-- ------------------------------------------------------------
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
WHERE  rp.Periodo = DATE_FORMAT(NOW(), '%Y-%m')
ORDER  BY rp.Deuda_Total DESC;


-- =============================================================
--  BLOQUE 3 — VERIFICAR ÍNDICES
-- =============================================================

SHOW INDEX FROM PROPIEDAD;
SHOW INDEX FROM CONTRATO;
SHOW INDEX FROM CUOTA_ARRIENDO;
SHOW INDEX FROM PAGO;
SHOW INDEX FROM PERSONA;
SHOW INDEX FROM REPORTE_PAGOS;
SHOW INDEX FROM HISTORIAL_CAMBIOS;