

USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Registrar una nueva propiedad
-- =====================================================
CREATE PROCEDURE sp_crear_propiedad(
    IN p_id_tipo INT,
    IN p_id_barrio INT,
    IN p_direccion VARCHAR(200),
    IN p_area_m2 DECIMAL(10,2),
    IN p_habitaciones TINYINT,
    IN p_banos TINYINT,
    IN p_garajes TINYINT,
    IN p_piso TINYINT,
    IN p_anio_construccion SMALLINT,
    IN p_precio_venta BIGINT,
    IN p_precio_arriendo BIGINT,
    IN p_id_estado INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo registrar la propiedad';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_propiedad', 'tabla propiedad', 'Error al insertar propiedad');
    END;

    IF NOT EXISTS (SELECT 1 FROM tipo_propiedad WHERE ID_TIPO = p_id_tipo) THEN
        SET p_resultado = 'ERROR: El tipo de propiedad no existe';

    ELSEIF NOT EXISTS (SELECT 1 FROM barrio WHERE ID_BARRIO = p_id_barrio) THEN
        SET p_resultado = 'ERROR: El barrio no existe';

    ELSEIF p_area_m2 <= 0 THEN
        SET p_resultado = 'ERROR: El área debe ser mayor a 0';

    ELSE
        INSERT INTO propiedad (
            ID_TIPO, ID_BARRIO, Direccion, Area_m2, Habitaciones,
            Banos, Garajes, Piso, Anio_Construccion, Precio_Venta,
            Precio_Arriendo, ID_ESTADO, Activo
        ) VALUES (
            p_id_tipo, p_id_barrio, p_direccion, p_area_m2, p_habitaciones,
            p_banos, p_garajes, p_piso, p_anio_construccion, p_precio_venta,
            p_precio_arriendo, p_id_estado, 1
        );

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_propiedad', 'tabla propiedad',
                CONCAT('Nueva propiedad registrada en: ', p_direccion,
                       ' | Tipo ID: ', p_id_tipo,
                       ' | Precio arriendo: ', p_precio_arriendo));

        SET p_resultado = CONCAT('OK: Propiedad creada con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar todas las propiedades activas
-- =====================================================
CREATE PROCEDURE sp_leer_propiedades()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_propiedades', 'tabla propiedad', 'Error al consultar propiedades');
    END;

    SELECT 
        p.ID_PROPIEDAD,
        tp.Tipo_Propiedad,
        b.Barrio_Vereda AS Barrio,
        p.Direccion,
        p.Area_m2,
        p.Habitaciones,
        p.Banos,
        p.Garajes,
        p.Piso,
        p.Anio_Construccion,
        p.Precio_Venta,
        p.Precio_Arriendo,
        ep.Estado AS Estado_Propiedad
    FROM propiedad p
    INNER JOIN tipo_propiedad tp ON p.ID_TIPO = tp.ID_TIPO
    INNER JOIN barrio b ON p.ID_BARRIO = b.ID_BARRIO
    INNER JOIN estado_propiedad ep ON p.ID_ESTADO = ep.ID_ESTADO
    WHERE p.Activo = 1
    ORDER BY p.ID_PROPIEDAD;
END$$

-- =====================================================
-- READ - Filtrar propiedades por tipo y estado
-- Pasar 0 para no filtrar por ese campo
-- =====================================================
CREATE PROCEDURE sp_buscar_propiedad_filtro(
    IN p_id_tipo INT,
    IN p_id_estado INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_buscar_propiedad_filtro', 'tabla propiedad', 'Error al filtrar propiedades');
    END;

    SELECT 
        p.ID_PROPIEDAD,
        tp.Tipo_Propiedad,
        b.Barrio_Vereda AS Barrio,
        p.Direccion,
        p.Area_m2,
        p.Habitaciones,
        p.Banos,
        p.Precio_Venta,
        p.Precio_Arriendo,
        ep.Estado AS Estado_Propiedad
    FROM propiedad p
    INNER JOIN tipo_propiedad tp ON p.ID_TIPO = tp.ID_TIPO
    INNER JOIN barrio b ON p.ID_BARRIO = b.ID_BARRIO
    INNER JOIN estado_propiedad ep ON p.ID_ESTADO = ep.ID_ESTADO
    WHERE p.Activo = 1
      AND (p_id_tipo   = 0 OR p.ID_TIPO   = p_id_tipo)
      AND (p_id_estado = 0 OR p.ID_ESTADO = p_id_estado)
    ORDER BY p.Precio_Arriendo;
END$$

-- =====================================================
-- UPDATE - Actualizar precios y estado de la propiedad
-- =====================================================
CREATE PROCEDURE sp_actualizar_propiedad(
    IN p_id_propiedad INT,
    IN p_precio_venta BIGINT,
    IN p_precio_arriendo BIGINT,
    IN p_id_estado INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_precio_venta_anterior BIGINT;
    DECLARE v_precio_arriendo_anterior BIGINT;
    DECLARE v_estado_anterior INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar la propiedad';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_propiedad', 'tabla propiedad',
                CONCAT('Error al actualizar propiedad ID: ', p_id_propiedad));
    END;

    IF NOT EXISTS (SELECT 1 FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad AND Activo = 1) THEN
        SET p_resultado = 'ERROR: Propiedad no encontrada o inactiva';

    ELSEIF NOT EXISTS (SELECT 1 FROM estado_propiedad WHERE ID_ESTADO = p_id_estado) THEN
        SET p_resultado = 'ERROR: Estado de propiedad no válido';

    ELSE
        -- Guardar valores anteriores para el log
        SELECT Precio_Venta, Precio_Arriendo, ID_ESTADO
        INTO v_precio_venta_anterior, v_precio_arriendo_anterior, v_estado_anterior
        FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad;

        UPDATE propiedad
        SET Precio_Venta    = p_precio_venta,
            Precio_Arriendo = p_precio_arriendo,
            ID_ESTADO       = p_id_estado
        WHERE ID_PROPIEDAD = p_id_propiedad;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_propiedad', 'tabla propiedad',
                CONCAT('Propiedad ID ', p_id_propiedad,
                       ' | Precio venta: ', v_precio_venta_anterior, ' -> ', p_precio_venta,
                       ' | Precio arriendo: ', v_precio_arriendo_anterior, ' -> ', p_precio_arriendo,
                       ' | Estado: ', v_estado_anterior, ' -> ', p_id_estado));

        SET p_resultado = CONCAT('OK: Propiedad ID ', p_id_propiedad, ' actualizada');
    END IF;
END$$

-- =====================================================
-- DELETE - Baja lógica de la propiedad
-- =====================================================
CREATE PROCEDURE sp_eliminar_propiedad(
    IN p_id_propiedad INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_direccion VARCHAR(200);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo eliminar la propiedad';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_eliminar_propiedad', 'tabla propiedad',
                CONCAT('Error al desactivar propiedad ID: ', p_id_propiedad));
    END;

    IF NOT EXISTS (SELECT 1 FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad AND Activo = 1) THEN
        SET p_resultado = 'ERROR: Propiedad no encontrada o ya inactiva';

    ELSEIF EXISTS (
        SELECT 1 FROM contrato WHERE ID_PROPIEDAD = p_id_propiedad AND ID_ESTADO_CON = 1
    ) THEN
        SET p_resultado = 'ERROR: La propiedad tiene un contrato activo, no se puede eliminar';

    ELSE
        SELECT Direccion INTO v_direccion FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad;

        UPDATE propiedad SET Activo = 0 WHERE ID_PROPIEDAD = p_id_propiedad;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_eliminar_propiedad', 'tabla propiedad',
                CONCAT('Propiedad ID ', p_id_propiedad, ' (', v_direccion, ') desactivada'));

        SET p_resultado = CONCAT('OK: Propiedad ID ', p_id_propiedad, ' desactivada');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_propiedad(1, 1, 'Calle 50 # 30-20', 120.50, 3, 2, 1, 2,
    2010, 350000000, 1800000, 1, @resultado);
SELECT @resultado;

CALL sp_leer_propiedades();

CALL sp_buscar_propiedad_filtro(1, 1);  -- Casas disponibles
CALL sp_buscar_propiedad_filtro(0, 0);  -- Todas

CALL sp_actualizar_propiedad(1, 360000000, 1900000, 2, @resultado);
SELECT @resultado;

CALL sp_eliminar_propiedad(1, @resultado);
SELECT @resultado;
