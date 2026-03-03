-- =============================================================
--  Vista 1: vw_propiedades
-- =============================================================

USE proyecto_inmobiliaria;

CREATE OR REPLACE VIEW vw_propiedades AS
SELECT
    p.ID_PROPIEDAD,
    tp.Tipo_Propiedad,
    p.Direccion,
    b.Barrio_Vereda,
    b.Estrato,
    c.Ciudad,
    d.Departamento,
    p.Area_m2,
    p.Habitaciones,
    p.Banos,
    p.Garajes,
    p.Piso,
    p.Anio_Construccion,
    p.Precio_Venta,
    p.Precio_Arriendo,
    ep.Estado                   AS Estado_Propiedad,
    p.Activo
FROM       PROPIEDAD        p
INNER JOIN TIPO_PROPIEDAD   tp ON p.ID_TIPO         = tp.ID_TIPO
INNER JOIN BARRIO           b  ON p.ID_BARRIO        = b.ID_BARRIO
INNER JOIN CIUDAD           c  ON b.ID_CIUDAD        = c.ID_CIUDAD
INNER JOIN DEPARTAMENTO     d  ON c.ID_DEPARTAMENTO  = d.ID_DEPARTAMENTO
INNER JOIN ESTADO_PROPIEDAD ep ON p.ID_ESTADO        = ep.ID_ESTADO;

-- Prueba
SELECT * FROM vw_propiedades;