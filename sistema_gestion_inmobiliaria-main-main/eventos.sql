-- =============================================================
--  Script: Evento programado mensual
--          evt_reporte_mensual_pagos
--
--  Se ejecuta automáticamente el primer día de cada mes
--  a las 06:00 AM.
--  Inserta directamente en REPORTE_PAGOS el estado de
--  pagos pendientes de los contratos de arriendo vigentes.
-- =============================================================

USE proyecto_inmobiliaria;

SET GLOBAL event_scheduler = ON;

SHOW VARIABLES LIKE 'event_scheduler';


-- =============================================================
--  CREAR EL EVENTO
-- =============================================================

DELIMITER $$

DROP EVENT IF EXISTS evt_reporte_mensual_pagos$$

CREATE EVENT evt_reporte_mensual_pagos
    ON SCHEDULE
        EVERY 1 MONTH
        STARTS (DATE_FORMAT(NOW(), '%Y-%m-01 06:00:00'))
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Inserta mensualmente en REPORTE_PAGOS el estado de pagos pendientes'
    DO
    BEGIN
        -- ---------------------------------------------------
        -- Variables locales
        -- ---------------------------------------------------
        DECLARE v_periodo         VARCHAR(7)   DEFAULT '';
        DECLARE v_total_registros INT          DEFAULT 0;
        DECLARE v_mensaje_error   VARCHAR(500) DEFAULT '';

        -- ---------------------------------------------------
        -- HANDLER: captura SQLEXCEPTION
        -- Hace ROLLBACK y registra en logs_errores
        -- ---------------------------------------------------
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;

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
                'evt_reporte_mensual_pagos',
                CONCAT('Error al insertar en REPORTE_PAGOS. ',
                       'Período: ', v_periodo,
                       ' | Detalle: ', v_mensaje_error)
            );
        END;

        -- ---------------------------------------------------
        -- Período actual formato YYYY-MM
        -- ---------------------------------------------------
        SET v_periodo = DATE_FORMAT(NOW(), '%Y-%m');

        START TRANSACTION;

            -- -----------------------------------------------
            -- Insertar directamente en REPORTE_PAGOS
            -- Contratos de arriendo vigentes con cuotas
            -- Pendientes (1) o Vencidas (3)
            -- -----------------------------------------------
            INSERT INTO REPORTE_PAGOS (
                Periodo,
                ID_CONTRATO,
                Nombre_Cliente,
                Direccion,
                Cuotas_Pendientes,
                Deuda_Total,
                Fecha_Reporte
            )
            SELECT
                v_periodo,
                c.ID_CONTRATO,
                CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido),
                pr.Direccion,
                COUNT(ca.ID_CUOTA),
                SUM(ca.Valor_Cuota),
                NOW()
            FROM       CONTRATO       c
            INNER JOIN CUOTA_ARRIENDO ca  ON c.ID_CONTRATO  = ca.ID_CONTRATO
            INNER JOIN CLIENTE        cl  ON c.ID_CLIENTE   = cl.ID_CLIENTE
            INNER JOIN PERSONA        per ON cl.ID_PERSONA  = per.ID_PERSONA
            INNER JOIN PROPIEDAD      pr  ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
            WHERE  c.ID_TIPO_CONTRATO = 1       -- Solo arriendos
              AND  c.ID_ESTADO_CON   = 1        -- Vigentes
              AND  ca.ID_ESTADO_CUO  IN (1, 3)  -- Pendiente o Vencida
            GROUP BY
                c.ID_CONTRATO,
                per.Primer_Nombre,
                per.Primer_Apellido,
                pr.Direccion;

            SET v_total_registros = ROW_COUNT();

            -- -----------------------------------------------
            -- Registrar ejecución exitosa en logs_cambios
            -- -----------------------------------------------
            INSERT INTO logs_cambios (
                Fecha_Cambio,
                Nombre_Cambio,
                Lugar_Cambio,
                Descripcion
            ) VALUES (
                NOW(),
                'REPORTE_MENSUAL',
                'evt_reporte_mensual_pagos',
                CONCAT('Reporte insertado en REPORTE_PAGOS. ',
                       'Período: ', v_periodo,
                       ' | Contratos con pagos pendientes: ', v_total_registros)
            );

        COMMIT;

    END$$

DELIMITER ;


-- =============================================================
--  VERIFICACIÓN
-- =============================================================

-- Ver el evento creado y su próxima ejecución
SHOW EVENTS FROM proyecto_inmobiliaria;

-- Ver detalle completo del evento
SHOW CREATE EVENT evt_reporte_mensual_pagos;


-- =============================================================
--  PRUEBA — forzar ejecución en 1 minuto
--  Se elimina solo después de ejecutarse
-- =============================================================

DELIMITER $$

DROP EVENT IF EXISTS evt_prueba_reporte$$

CREATE EVENT evt_prueba_reporte
    ON SCHEDULE
        AT NOW() + INTERVAL 1 MINUTE
    ON COMPLETION NOT PRESERVE
    ENABLE
    COMMENT 'Prueba del evento mensual — se elimina al ejecutarse'
    DO
    BEGIN
        DECLARE v_periodo         VARCHAR(7)   DEFAULT '';
        DECLARE v_total_registros INT          DEFAULT 0;
        DECLARE v_mensaje_error   VARCHAR(500) DEFAULT '';

        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            ROLLBACK;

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
                'evt_prueba_reporte',
                CONCAT('Error en prueba. Detalle: ', v_mensaje_error)
            );
        END;

        SET v_periodo = DATE_FORMAT(NOW(), '%Y-%m');

        START TRANSACTION;

            INSERT INTO REPORTE_PAGOS (
                Periodo,
                ID_CONTRATO,
                Nombre_Cliente,
                Direccion,
                Cuotas_Pendientes,
                Deuda_Total,
                Fecha_Reporte
            )
            SELECT
                v_periodo,
                c.ID_CONTRATO,
                CONCAT(per.Primer_Nombre, ' ', per.Primer_Apellido),
                pr.Direccion,
                COUNT(ca.ID_CUOTA),
                SUM(ca.Valor_Cuota),
                NOW()
            FROM       CONTRATO       c
            INNER JOIN CUOTA_ARRIENDO ca  ON c.ID_CONTRATO  = ca.ID_CONTRATO
            INNER JOIN CLIENTE        cl  ON c.ID_CLIENTE   = cl.ID_CLIENTE
            INNER JOIN PERSONA        per ON cl.ID_PERSONA  = per.ID_PERSONA
            INNER JOIN PROPIEDAD      pr  ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
            WHERE  c.ID_TIPO_CONTRATO = 1
              AND  c.ID_ESTADO_CON   = 1
              AND  ca.ID_ESTADO_CUO  IN (1, 3)
            GROUP BY
                c.ID_CONTRATO,
                per.Primer_Nombre,
                per.Primer_Apellido,
                pr.Direccion;

            SET v_total_registros = ROW_COUNT();

            INSERT INTO logs_cambios (
                Fecha_Cambio,
                Nombre_Cambio,
                Lugar_Cambio,
                Descripcion
            ) VALUES (
                NOW(),
                'REPORTE_PRUEBA',
                'evt_prueba_reporte',
                CONCAT('Prueba ejecutada. Período: ', v_periodo,
                       ' | Registros: ', v_total_registros)
            );

        COMMIT;

    END$$

DELIMITER ;


-- =============================================================
--  CONSULTAS DE VERIFICACIÓN POST EJECUCIÓN
-- =============================================================

-- Ver REPORTE_PAGOS con campos del modelo físico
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
ORDER  BY rp.Periodo DESC, rp.Deuda_Total DESC;

-- Ver logs de ejecución
SELECT * FROM logs_cambios
WHERE  Nombre_Cambio IN ('REPORTE_MENSUAL', 'REPORTE_PRUEBA')
ORDER  BY Log_ID DESC LIMIT 10;

-- Ver errores
SELECT * FROM logs_errores
WHERE  Lugar_Error IN ('evt_reporte_mensual_pagos', 'evt_prueba_reporte')
ORDER  BY Log_ID DESC LIMIT 10;


