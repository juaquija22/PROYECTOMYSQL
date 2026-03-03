
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Generar cuotas automáticamente mes a mes
-- =====================================================
CREATE PROCEDURE sp_generar_cuotas_arriendo(
    IN p_id_contrato INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_fecha_inicio DATE;
    DECLARE v_fecha_fin DATE;
    DECLARE v_valor_mensual BIGINT;
    DECLARE v_fecha_vencimiento DATE;
    DECLARE v_contador INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudieron generar las cuotas';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_generar_cuotas_arriendo', 'tabla cuota_arriendo',
                CONCAT('Error al generar cuotas para contrato ID: ', p_id_contrato));
    END;

    IF NOT EXISTS (SELECT 1 FROM contrato WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: Contrato no encontrado';

    ELSEIF EXISTS (SELECT 1 FROM cuota_arriendo WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: Este contrato ya tiene cuotas generadas';

    ELSE
        SELECT Fecha_Inicio, Fecha_Fin, Valor_Mensual
        INTO v_fecha_inicio, v_fecha_fin, v_valor_mensual
        FROM contrato WHERE ID_CONTRATO = p_id_contrato;

        SET v_fecha_vencimiento = v_fecha_inicio;

        WHILE v_fecha_vencimiento <= v_fecha_fin DO
            INSERT INTO cuota_arriendo (ID_CONTRATO, Fecha_Vencimiento, Valor_Cuota, ID_ESTADO_CUO)
            VALUES (p_id_contrato, v_fecha_vencimiento, v_valor_mensual, 1);

            SET v_contador = v_contador + 1;
            SET v_fecha_vencimiento = DATE_ADD(v_fecha_vencimiento, INTERVAL 1 MONTH);
        END WHILE;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_generar_cuotas_arriendo', 'tabla cuota_arriendo',
                CONCAT(v_contador, ' cuotas generadas para contrato ID: ', p_id_contrato,
                       ' | Valor por cuota: ', v_valor_mensual));

        SET p_resultado = CONCAT('OK: ', v_contador, ' cuotas generadas para el contrato ID ', p_id_contrato);
    END IF;
END$$

-- =====================================================
-- CREATE - Insertar una cuota manualmente
-- =====================================================
CREATE PROCEDURE sp_crear_cuota(
    IN p_id_contrato INT,
    IN p_fecha_vencimiento DATE,
    IN p_valor_cuota BIGINT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo crear la cuota';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_cuota', 'tabla cuota_arriendo', 'Error al insertar cuota manual');
    END;

    IF NOT EXISTS (SELECT 1 FROM contrato WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: El contrato no existe';

    ELSEIF p_valor_cuota <= 0 THEN
        SET p_resultado = 'ERROR: El valor de la cuota debe ser mayor a 0';

    ELSE
        INSERT INTO cuota_arriendo (ID_CONTRATO, Fecha_Vencimiento, Valor_Cuota, ID_ESTADO_CUO)
        VALUES (p_id_contrato, p_fecha_vencimiento, p_valor_cuota, 1);

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_cuota', 'tabla cuota_arriendo',
                CONCAT('Cuota manual creada para contrato ID: ', p_id_contrato,
                       ' | Vencimiento: ', p_fecha_vencimiento,
                       ' | Valor: ', p_valor_cuota));

        SET p_resultado = CONCAT('OK: Cuota creada con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar cuotas de un contrato
-- =====================================================
CREATE PROCEDURE sp_leer_cuotas_contrato(
    IN p_id_contrato INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_cuotas_contrato', 'tabla cuota_arriendo', 'Error al consultar cuotas');
    END;

    SELECT 
        ca.ID_CUOTA,
        ca.ID_CONTRATO,
        ca.Fecha_Vencimiento,
        ca.Valor_Cuota,
        ec.Estado_Cuota AS Estado,
        ca.Fecha_Pago_Real,
        CASE 
            WHEN ec.Estado_Cuota = 'Pendiente' AND ca.Fecha_Vencimiento < CURDATE()
            THEN 'VENCIDA'
            ELSE ec.Estado_Cuota
        END AS Estado_Real
    FROM cuota_arriendo ca
    INNER JOIN estado_cuota ec ON ca.ID_ESTADO_CUO = ec.ID_ESTADO_CUO
    WHERE ca.ID_CONTRATO = p_id_contrato
    ORDER BY ca.Fecha_Vencimiento;
END$$

-- =====================================================
-- READ - Cuotas pendientes de un cliente
-- =====================================================
CREATE PROCEDURE sp_cuotas_pendientes_cliente(
    IN p_id_cliente INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_cuotas_pendientes_cliente', 'tabla cuota_arriendo',
                'Error al consultar cuotas pendientes');
    END;

    SELECT 
        ca.ID_CUOTA,
        c.ID_CONTRATO,
        pr.Direccion AS Propiedad,
        ca.Fecha_Vencimiento,
        ca.Valor_Cuota,
        DATEDIFF(CURDATE(), ca.Fecha_Vencimiento) AS Dias_Mora
    FROM cuota_arriendo ca
    INNER JOIN contrato c ON ca.ID_CONTRATO = c.ID_CONTRATO
    INNER JOIN propiedad pr ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
    WHERE c.ID_CLIENTE = p_id_cliente
      AND ca.ID_ESTADO_CUO = 1
    ORDER BY ca.Fecha_Vencimiento;
END$$

-- =====================================================
-- UPDATE - Marcar cuota como pagada
-- =====================================================
CREATE PROCEDURE sp_marcar_cuota_pagada(
    IN p_id_cuota INT,
    IN p_fecha_pago_real DATE,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_contrato INT;
    DECLARE v_valor_cuota BIGINT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar la cuota';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_marcar_cuota_pagada', 'tabla cuota_arriendo',
                CONCAT('Error al marcar pagada la cuota ID: ', p_id_cuota));
    END;

    IF NOT EXISTS (SELECT 1 FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota) THEN
        SET p_resultado = 'ERROR: Cuota no encontrada';

    ELSEIF EXISTS (SELECT 1 FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota AND ID_ESTADO_CUO = 2) THEN
        SET p_resultado = 'ERROR: La cuota ya está pagada';

    ELSE
        SELECT ID_CONTRATO, Valor_Cuota INTO v_id_contrato, v_valor_cuota
        FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota;

        UPDATE cuota_arriendo
        SET ID_ESTADO_CUO  = 2,
            Fecha_Pago_Real = p_fecha_pago_real
        WHERE ID_CUOTA = p_id_cuota;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_marcar_cuota_pagada', 'tabla cuota_arriendo',
                CONCAT('Cuota ID ', p_id_cuota, ' marcada como pagada',
                       ' | Contrato ID: ', v_id_contrato,
                       ' | Valor: ', v_valor_cuota,
                       ' | Fecha pago real: ', p_fecha_pago_real));

        SET p_resultado = CONCAT('OK: Cuota ID ', p_id_cuota, ' marcada como pagada');
    END IF;
END$$

-- =====================================================
-- DELETE - Eliminar cuota pendiente (solo si es error)
-- =====================================================
CREATE PROCEDURE sp_eliminar_cuota(
    IN p_id_cuota INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_contrato INT;
    DECLARE v_fecha_vencimiento DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo eliminar la cuota';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_eliminar_cuota', 'tabla cuota_arriendo',
                CONCAT('Error al eliminar cuota ID: ', p_id_cuota));
    END;

    IF NOT EXISTS (SELECT 1 FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota) THEN
        SET p_resultado = 'ERROR: Cuota no encontrada';

    ELSEIF EXISTS (SELECT 1 FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota AND ID_ESTADO_CUO = 2) THEN
        SET p_resultado = 'ERROR: No se puede eliminar una cuota ya pagada';

    ELSE
        SELECT ID_CONTRATO, Fecha_Vencimiento INTO v_id_contrato, v_fecha_vencimiento
        FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota;

        DELETE FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_eliminar_cuota', 'tabla cuota_arriendo',
                CONCAT('Cuota ID ', p_id_cuota, ' eliminada',
                       ' | Contrato ID: ', v_id_contrato,
                       ' | Vencimiento era: ', v_fecha_vencimiento));

        SET p_resultado = CONCAT('OK: Cuota ID ', p_id_cuota, ' eliminada');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_generar_cuotas_arriendo(1, @resultado);
SELECT @resultado;

CALL sp_crear_cuota(1, '2025-04-01', 1800000, @resultado);
SELECT @resultado;

CALL sp_leer_cuotas_contrato(1);

CALL sp_cuotas_pendientes_cliente(1);

CALL sp_marcar_cuota_pagada(1, '2025-03-05', @resultado);
SELECT @resultado;

CALL sp_eliminar_cuota(2, @resultado);
SELECT @resultado;