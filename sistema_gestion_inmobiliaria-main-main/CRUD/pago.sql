
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Registrar un nuevo pago
-- =====================================================
CREATE PROCEDURE sp_crear_pago(
    IN p_id_contrato INT,
    IN p_id_cuota INT,
    IN p_fecha_pago DATE,
    IN p_valor_pagado BIGINT,
    IN p_id_medio INT,
    IN p_referencia VARCHAR(100),
    IN p_observaciones VARCHAR(300),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_valor_cuota BIGINT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo registrar el pago';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_pago', 'tabla pago',
                CONCAT('Error al registrar pago para contrato ID: ', p_id_contrato));
    END;

    IF NOT EXISTS (SELECT 1 FROM contrato WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: El contrato no existe';

    ELSEIF NOT EXISTS (
        SELECT 1 FROM cuota_arriendo
        WHERE ID_CUOTA = p_id_cuota AND ID_CONTRATO = p_id_contrato
    ) THEN
        SET p_resultado = 'ERROR: La cuota no existe o no pertenece al contrato';

    ELSEIF EXISTS (
        SELECT 1 FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota AND ID_ESTADO_CUO = 2
    ) THEN
        SET p_resultado = 'ERROR: Esta cuota ya fue pagada';

    ELSEIF NOT EXISTS (SELECT 1 FROM medio_pago WHERE ID_MEDIO = p_id_medio) THEN
        SET p_resultado = 'ERROR: Medio de pago no válido';

    ELSEIF p_valor_pagado <= 0 THEN
        SET p_resultado = 'ERROR: El valor pagado debe ser mayor a 0';

    ELSE
        SELECT Valor_Cuota INTO v_valor_cuota
        FROM cuota_arriendo WHERE ID_CUOTA = p_id_cuota;

        INSERT INTO pago (
            ID_CONTRATO, ID_CUOTA, Fecha_Pago, Valor_Pagado,
            ID_MEDIO, Referencia, Observaciones
        ) VALUES (
            p_id_contrato, p_id_cuota, p_fecha_pago, p_valor_pagado,
            p_id_medio, p_referencia, p_observaciones
        );

        -- Marcar la cuota como pagada
        UPDATE cuota_arriendo
        SET ID_ESTADO_CUO = 2, Fecha_Pago_Real = p_fecha_pago
        WHERE ID_CUOTA = p_id_cuota;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_pago', 'tabla pago',
                CONCAT('Pago registrado | Contrato ID: ', p_id_contrato,
                       ' | Cuota ID: ', p_id_cuota,
                       ' | Valor pagado: ', p_valor_pagado,
                       ' | Referencia: ', p_referencia));

        IF p_valor_pagado < v_valor_cuota THEN
            SET p_resultado = CONCAT('OK: Pago parcial registrado. Falta: $',
                FORMAT(v_valor_cuota - p_valor_pagado, 0));
        ELSE
            SET p_resultado = CONCAT('OK: Pago completo registrado con ID ', LAST_INSERT_ID());
        END IF;
    END IF;
END$$

-- =====================================================
-- READ - Consultar todos los pagos
-- =====================================================
CREATE PROCEDURE sp_leer_pagos()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_pagos', 'tabla pago', 'Error al consultar pagos');
    END;

    SELECT 
        p.ID_PAGO,
        p.ID_CONTRATO,
        CONCAT(pe.Primer_Nombre, ' ', pe.Primer_Apellido) AS Cliente,
        pr.Direccion AS Propiedad,
        p.Fecha_Pago,
        p.Valor_Pagado,
        mp.Medio_Pago,
        p.Referencia,
        p.Observaciones
    FROM pago p
    INNER JOIN contrato c ON p.ID_CONTRATO = c.ID_CONTRATO
    INNER JOIN cliente cl ON c.ID_CLIENTE = cl.ID_CLIENTE
    INNER JOIN persona pe ON cl.ID_PERSONA = pe.ID_PERSONA
    INNER JOIN propiedad pr ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
    INNER JOIN medio_pago mp ON p.ID_MEDIO = mp.ID_MEDIO
    ORDER BY p.Fecha_Pago DESC;
END$$

-- =====================================================
-- READ - Pagos por contrato
-- =====================================================
CREATE PROCEDURE sp_pagos_por_contrato(
    IN p_id_contrato INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_pagos_por_contrato', 'tabla pago',
                CONCAT('Error al consultar pagos del contrato ID: ', p_id_contrato));
    END;

    SELECT 
        p.ID_PAGO,
        ca.Fecha_Vencimiento AS Cuota_Mes,
        p.Fecha_Pago,
        ca.Valor_Cuota,
        p.Valor_Pagado,
        (p.Valor_Pagado - ca.Valor_Cuota) AS Diferencia,
        mp.Medio_Pago,
        p.Referencia
    FROM pago p
    INNER JOIN cuota_arriendo ca ON p.ID_CUOTA = ca.ID_CUOTA
    INNER JOIN medio_pago mp ON p.ID_MEDIO = mp.ID_MEDIO
    WHERE p.ID_CONTRATO = p_id_contrato
    ORDER BY p.Fecha_Pago DESC;
END$$

-- =====================================================
-- READ - Pagos por rango de fechas
-- =====================================================
CREATE PROCEDURE sp_pagos_por_fecha(
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_pagos_por_fecha', 'tabla pago', 'Error al consultar pagos por fecha');
    END;

    SELECT 
        p.ID_PAGO,
        CONCAT(pe.Primer_Nombre, ' ', pe.Primer_Apellido) AS Cliente,
        pr.Direccion AS Propiedad,
        p.Fecha_Pago,
        p.Valor_Pagado,
        mp.Medio_Pago,
        p.Referencia
    FROM pago p
    INNER JOIN contrato c ON p.ID_CONTRATO = c.ID_CONTRATO
    INNER JOIN cliente cl ON c.ID_CLIENTE = cl.ID_CLIENTE
    INNER JOIN persona pe ON cl.ID_PERSONA = pe.ID_PERSONA
    INNER JOIN propiedad pr ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
    INNER JOIN medio_pago mp ON p.ID_MEDIO = mp.ID_MEDIO
    WHERE p.Fecha_Pago BETWEEN p_fecha_inicio AND p_fecha_fin
    ORDER BY p.Fecha_Pago DESC;
END$$

-- =====================================================
-- UPDATE - Corregir referencia u observaciones de un pago
-- =====================================================
CREATE PROCEDURE sp_actualizar_pago(
    IN p_id_pago INT,
    IN p_referencia VARCHAR(100),
    IN p_observaciones VARCHAR(300),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_referencia_anterior VARCHAR(100);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar el pago';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_pago', 'tabla pago',
                CONCAT('Error al actualizar pago ID: ', p_id_pago));
    END;

    IF NOT EXISTS (SELECT 1 FROM pago WHERE ID_PAGO = p_id_pago) THEN
        SET p_resultado = 'ERROR: Pago no encontrado';
    ELSE
        SELECT Referencia INTO v_referencia_anterior FROM pago WHERE ID_PAGO = p_id_pago;

        UPDATE pago
        SET Referencia    = p_referencia,
            Observaciones = p_observaciones
        WHERE ID_PAGO = p_id_pago;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_pago', 'tabla pago',
                CONCAT('Pago ID ', p_id_pago,
                       ' | Referencia anterior: ', v_referencia_anterior,
                       ' -> nueva: ', p_referencia));

        SET p_resultado = CONCAT('OK: Pago ID ', p_id_pago, ' actualizado');
    END IF;
END$$

-- =====================================================
-- DELETE - Revertir un pago y devolver cuota a pendiente
-- =====================================================
CREATE PROCEDURE sp_revertir_pago(
    IN p_id_pago INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_cuota INT;
    DECLARE v_id_contrato INT;
    DECLARE v_valor_pagado BIGINT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo revertir el pago';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_revertir_pago', 'tabla pago',
                CONCAT('Error al revertir pago ID: ', p_id_pago));
    END;

    IF NOT EXISTS (SELECT 1 FROM pago WHERE ID_PAGO = p_id_pago) THEN
        SET p_resultado = 'ERROR: Pago no encontrado';
    ELSE
        SELECT ID_CUOTA, ID_CONTRATO, Valor_Pagado
        INTO v_id_cuota, v_id_contrato, v_valor_pagado
        FROM pago WHERE ID_PAGO = p_id_pago;

        DELETE FROM pago WHERE ID_PAGO = p_id_pago;

        -- Devolver la cuota a pendiente
        UPDATE cuota_arriendo
        SET ID_ESTADO_CUO = 1, Fecha_Pago_Real = NULL
        WHERE ID_CUOTA = v_id_cuota;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_revertir_pago', 'tabla pago',
                CONCAT('Pago ID ', p_id_pago, ' revertido',
                       ' | Contrato ID: ', v_id_contrato,
                       ' | Cuota ID: ', v_id_cuota, ' vuelve a pendiente',
                       ' | Valor revertido: ', v_valor_pagado));

        SET p_resultado = CONCAT('OK: Pago ID ', p_id_pago, ' revertido. Cuota vuelve a pendiente');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_pago(1, 1, '2025-03-05', 1800000, 1, 'TRF-2025-001',
    'Pago puntual mes de marzo', @resultado);
SELECT @resultado;

CALL sp_leer_pagos();

CALL sp_pagos_por_contrato(1);

CALL sp_pagos_por_fecha('2025-01-01', '2025-12-31');

CALL sp_actualizar_pago(1, 'TRF-2025-001-CORR', 'Referencia corregida', @resultado);
SELECT @resultado;

CALL sp_revertir_pago(1, @resultado);
SELECT @resultado;