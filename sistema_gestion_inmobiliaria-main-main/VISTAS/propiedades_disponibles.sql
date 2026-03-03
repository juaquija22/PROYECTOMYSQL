-- =============================================================
--  Vista 2: vw_propiedades_disponibles
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_propiedades_disponibles AS
SELECT
    p.ID_PROPIEDAD,
    tp.Tipo_Propiedad,
    p.Direccion,
    b.Barrio_Vereda,
    b.Estrato,
    c.Ciudad,
    p.Area_m2,
    p.Habitaciones,
    p.Banos,
    p.Garajes,
    p.Precio_Venta,
    p.Precio_Arriendo
FROM       PROPIEDAD      p
INNER JOIN TIPO_PROPIEDAD tp ON p.ID_TIPO   = tp.ID_TIPO
INNER JOIN BARRIO         b  ON p.ID_BARRIO = b.ID_BARRIO
INNER JOIN CIUDAD         c  ON b.ID_CIUDAD = c.ID_CIUDAD
WHERE  p.ID_ESTADO = 1
  AND  p.Activo   = 1;

-- Prueba
SELECT * FROM vw_propiedades_disponibles;