

USE proyecto_inmobiliaria;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_propiedad_cambio_estado$$

CREATE TRIGGER trg_propiedad_cambio_estado
AFTER UPDATE ON PROPIEDAD
FOR EACH ROW
BEGIN
    -- -------------------------------------------------------
    -- Variables locales
    -- -------------------------------------------------------
    DECLARE v_estado_anterior VARCHAR(50)  DEFAULT '';
    DECLARE v_estado_nuevo    VARCHAR(50)  DEFAULT '';
    DECLARE v_mensaje_error   VARCHAR(500) DEFAULT '';

    -- -------------------------------------------------------
    -- HANDLER: captura SQLEXCEPTION
    -- Escribe en logs_errores y continúa sin abortar
    -- -------------------------------------------------------
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_mensaje_error = MESSAGE_TEXT;

        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'SQLEXCEPTION',
            'trg_propiedad_cambio_estado',
            CONCAT('Error al procesar cambio de estado. ',
                   'Propiedad ID: ', OLD.ID_PROPIEDAD,
                   ' | Estado anterior: ', OLD.ID_ESTADO,
                   ' | Estado nuevo: ',    NEW.ID_ESTADO,
                   ' | Detalle: ',         v_mensaje_error)
        );
    END;

    -- -------------------------------------------------------
    -- Solo ejecutar si el estado cambió
    -- -------------------------------------------------------
    IF OLD.ID_ESTADO <> NEW.ID_ESTADO THEN

        -- Obtener nombre legible del estado anterior
        SELECT Estado
        INTO   v_estado_anterior
        FROM   ESTADO_PROPIEDAD
        WHERE  ID_ESTADO = OLD.ID_ESTADO;

        -- Obtener nombre legible del estado nuevo
        SELECT Estado
        INTO   v_estado_nuevo
        FROM   ESTADO_PROPIEDAD
        WHERE  ID_ESTADO = NEW.ID_ESTADO;

        -- ---------------------------------------------------
        -- Registrar en HISTORIAL_CAMBIOS
        -- ---------------------------------------------------
        INSERT INTO HISTORIAL_CAMBIOS (
            Fecha_Cambio,
            Nombre_Tabla,
            ID_TIPO_OP,
            Campo_Afectado,
            Valor_Anterior,
            Valor_Nuevo,
            ID_USUARIO,
            Observaciones
        ) VALUES (
            NOW(),
            'PROPIEDAD',
            2,
            'ID_ESTADO',
            v_estado_anterior,
            v_estado_nuevo,
            NULL,
            CONCAT('Propiedad ID: ',  OLD.ID_PROPIEDAD,
                   ' | Dirección: ',  OLD.Direccion,
                   ' | Cambio: "',    v_estado_anterior,
                   '" → "',           v_estado_nuevo, '"')
        );

        -- ---------------------------------------------------
        -- Registrar ejecución exitosa en logs_cambios
        -- ---------------------------------------------------
        INSERT INTO logs_cambios (
            Fecha_Cambio,
            Nombre_Cambio,
            Lugar_Cambio,
            Descripcion
        ) VALUES (
            NOW(),
            'UPDATE',
            'PROPIEDAD',
            CONCAT('Propiedad ID: ', OLD.ID_PROPIEDAD,
                   ' | Dirección: ', OLD.Direccion,
                   ' | Estado anterior: "', v_estado_anterior, '"',
                   ' | Estado nuevo: "',    v_estado_nuevo,    '"')
        );

    END IF;

END$$

DELIMITER ;


-- =============================================================
--  PRUEBAS
-- =============================================================

-- Estado actual de todas las propiedades
SELECT
    p.ID_PROPIEDAD,
    p.Direccion,
    ep.Estado
FROM   PROPIEDAD p
JOIN   ESTADO_PROPIEDAD ep ON p.ID_ESTADO = ep.ID_ESTADO;

-- Cambiar propiedad 2 de Arrendada → Disponible
UPDATE PROPIEDAD SET ID_ESTADO = 1 WHERE ID_PROPIEDAD = 2;

-- Verificar HISTORIAL_CAMBIOS
SELECT *
FROM   HISTORIAL_CAMBIOS
WHERE  Nombre_Tabla = 'PROPIEDAD'
ORDER  BY Fecha_Cambio DESC LIMIT 5;

-- Verificar logs_cambios
SELECT *
FROM   logs_cambios
ORDER  BY Log_ID DESC LIMIT 5;

-- Verificar que no hubo errores
SELECT *
FROM   logs_errores
ORDER  BY Log_ID DESC LIMIT 5;