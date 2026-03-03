-- =============================================================
--  SISTEMA DE GESTIÓN INMOBILIARIA
--  Trigger 2: trg_after_insert_contrato
---- =============================================================

USE proyecto_inmobiliaria;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_after_insert_contrato$$

CREATE TRIGGER trg_after_insert_contrato
AFTER INSERT ON CONTRATO
FOR EACH ROW
BEGIN
    -- -------------------------------------------------------
    -- Variables locales
    -- -------------------------------------------------------
    DECLARE v_nuevo_estado_prop INT          DEFAULT 0;
    DECLARE v_tipo_nombre       VARCHAR(50)  DEFAULT '';
    DECLARE v_estado_con_nombre VARCHAR(50)  DEFAULT '';
    DECLARE v_mensaje_error     VARCHAR(500) DEFAULT '';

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
            'trg_after_insert_contrato',
            CONCAT('Error al registrar contrato. ',
                   'Contrato ID: ',  NEW.ID_CONTRATO,
                   ' | Propiedad: ', NEW.ID_PROPIEDAD,
                   ' | Cliente: ',   NEW.ID_CLIENTE,
                   ' | Agente: ',    NEW.ID_AGENTE,
                   ' | Detalle: ',   v_mensaje_error)
        );
    END;

    -- -------------------------------------------------------
    -- Obtener nombre legible del estado del contrato
     -- -------------------------------------------------------
    SELECT Estado_Contrato
    INTO   v_estado_con_nombre
    FROM   ESTADO_CONTRATO
    WHERE  ID_ESTADO_CON = NEW.ID_ESTADO_CON;

    -- -------------------------------------------------------
    -- Obtener nombre del tipo de contrato y determinar
    -- el nuevo estado de la propiedad
    -- -------------------------------------------------------
    SELECT Tipo_Contrato
    INTO   v_tipo_nombre
    FROM   TIPO_CONTRATO
    WHERE  ID_TIPO_CONTRATO = NEW.ID_TIPO_CONTRATO;

    IF NEW.ID_TIPO_CONTRATO = 1 THEN
        SET v_nuevo_estado_prop = 2;   -- Arrendada
    ELSEIF NEW.ID_TIPO_CONTRATO = 2 THEN
        SET v_nuevo_estado_prop = 3;   -- Vendida
    END IF;

    -- -------------------------------------------------------
    -- Actualizar estado de la propiedad
        -- -------------------------------------------------------
    IF v_nuevo_estado_prop > 0 THEN
        UPDATE PROPIEDAD
        SET    ID_ESTADO = v_nuevo_estado_prop
        WHERE  ID_PROPIEDAD = NEW.ID_PROPIEDAD;
    END IF;

    -- -------------------------------------------------------
    -- Registrar en HISTORIAL_CAMBIOS
      -- -------------------------------------------------------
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
        'CONTRATO',
        1,
        'ID_ESTADO_CON',
        NULL,
        v_estado_con_nombre,
        NEW.ID_CLIENTE,
        CONCAT('Nuevo contrato de ', v_tipo_nombre,
               ' | Contrato ID: ',   NEW.ID_CONTRATO,
               ' | Propiedad ID: ',  NEW.ID_PROPIEDAD,
               ' | Cliente ID: ',    NEW.ID_CLIENTE,
               ' | Agente ID: ',     NEW.ID_AGENTE,
               ' | Inicio: ',        NEW.Fecha_Inicio)
    );

    -- -------------------------------------------------------
    -- Registrar ejecución exitosa en logs_cambios
    -- -------------------------------------------------------
    INSERT INTO logs_cambios (
        Fecha_Cambio,
        Nombre_Cambio,
        Lugar_Cambio,
        Descripcion
    ) VALUES (
        NOW(),
        'INSERT',
        'CONTRATO',
        CONCAT('Contrato ID: ',     NEW.ID_CONTRATO,
               ' | Tipo: ',         v_tipo_nombre,
               ' | Estado: "',      v_estado_con_nombre, '"',
               ' | Propiedad ID: ', NEW.ID_PROPIEDAD,
               ' | Cliente ID: ',   NEW.ID_CLIENTE,
               ' | Agente ID: ',    NEW.ID_AGENTE,
               ' | Inicio: ',       NEW.Fecha_Inicio)
    );

END$$

DELIMITER ;


-- =============================================================
--  PRUEBAS
-- =============================================================

-- Ver estado actual de propiedades antes de la prueba
SELECT
    p.ID_PROPIEDAD,
    p.Direccion,
    ep.Estado
FROM   PROPIEDAD p
JOIN   ESTADO_PROPIEDAD ep ON p.ID_ESTADO = ep.ID_ESTADO;

-- Poner propiedad 1 en Disponible para poder firmar contrato
UPDATE PROPIEDAD SET ID_ESTADO = 1 WHERE ID_PROPIEDAD = 1;

-- Insertar nuevo contrato de Arriendo sobre propiedad 1
INSERT INTO CONTRATO (
    ID_CONTRATO,     ID_TIPO_CONTRATO, ID_PROPIEDAD,
    ID_CLIENTE,      ID_AGENTE,        Fecha_Inicio,
    Fecha_Fin,       Valor_Mensual,    Valor_Total,
    ID_ESTADO_CON
) VALUES (
    5, 1, 1,
    1, 1, '2025-01-01',
    '2026-01-01', 2500000, 30000000,
    1
);

-- -------------------------------------------------------
-- Verificar HISTORIAL_CAMBIOS del contrato nuevo
-- -------------------------------------------------------
SELECT *
FROM   HISTORIAL_CAMBIOS
WHERE  Nombre_Tabla = 'CONTRATO'
ORDER  BY Fecha_Cambio DESC LIMIT 5;

-- -------------------------------------------------------
-- Verificar HISTORIAL_CAMBIOS del cambio de propiedad
-- -------------------------------------------------------
SELECT *
FROM   HISTORIAL_CAMBIOS
WHERE  Nombre_Tabla = 'PROPIEDAD'
ORDER  BY Fecha_Cambio DESC LIMIT 5;

-- Ver logs_cambios (2 registros: contrato + propiedad)
SELECT *
FROM   logs_cambios
ORDER  BY Log_ID DESC LIMIT 5;

-- Ver que no hubo errores
SELECT *
FROM   logs_errores
ORDER  BY Log_ID DESC LIMIT 5;