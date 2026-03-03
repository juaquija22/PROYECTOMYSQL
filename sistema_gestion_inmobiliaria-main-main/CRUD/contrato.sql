
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Registrar un nuevo contrato
-- =====================================================
CREATE PROCEDURE sp_crear_contrato(
    IN p_id_tipo_contrato INT,
    IN p_id_propiedad INT,
    IN p_id_cliente INT,
    IN p_id_agente INT,
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE,
    IN p_valor_mensual BIGINT,
    IN p_valor_total BIGINT,
    IN p_id_estado_con INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo crear el contrato';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_contrato', 'tabla contrato', 'Error al insertar contrato');
    END;

    IF NOT EXISTS (SELECT 1 FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad AND Activo = 1) THEN
        SET p_resultado = 'ERROR: La propiedad no existe o está inactiva';

    ELSEIF NOT EXISTS (SELECT 1 FROM propiedad WHERE ID_PROPIEDAD = p_id_propiedad AND ID_ESTADO = 1) THEN
        SET p_resultado = 'ERROR: La propiedad no está disponible';

    ELSEIF NOT EXISTS (SELECT 1 FROM cliente WHERE ID_CLIENTE = p_id_cliente) THEN
        SET p_resultado = 'ERROR: El cliente no existe';

    ELSEIF NOT EXISTS (SELECT 1 FROM agente WHERE ID_AGENTE = p_id_agente) THEN
        SET p_resultado = 'ERROR: El agente no existe';

    ELSEIF p_fecha_fin <= p_fecha_inicio THEN
        SET p_resultado = 'ERROR: La fecha fin debe ser mayor a la fecha inicio';

    ELSE
        INSERT INTO contrato (
            ID_TIPO_CONTRATO, ID_PROPIEDAD, ID_CLIENTE, ID_AGENTE,
            Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total, ID_ESTADO_CON
        ) VALUES (
            p_id_tipo_contrato, p_id_propiedad, p_id_cliente, p_id_agente,
            p_fecha_inicio, p_fecha_fin, p_valor_mensual, p_valor_total, p_id_estado_con
        );

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_contrato', 'tabla contrato',
                CONCAT('Nuevo contrato creado | Propiedad ID: ', p_id_propiedad,
                       ' | Cliente ID: ', p_id_cliente,
                       ' | Agente ID: ', p_id_agente,
                       ' | Inicio: ', p_fecha_inicio, ' | Fin: ', p_fecha_fin));

        SET p_resultado = CONCAT('OK: Contrato creado con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar todos los contratos
-- =====================================================
CREATE PROCEDURE sp_leer_contratos()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_contratos', 'tabla contrato', 'Error al consultar contratos');
    END;

    SELECT 
        c.ID_CONTRATO,
        tc.Tipo_Contrato,
        pr.Direccion AS Propiedad,
        CONCAT(pc.Primer_Nombre, ' ', pc.Primer_Apellido) AS Cliente,
        CONCAT(pa.Primer_Nombre, ' ', pa.Primer_Apellido) AS Agente,
        c.Fecha_Inicio,
        c.Fecha_Fin,
        c.Valor_Mensual,
        c.Valor_Total,
        ec.Estado_Contrato AS Estado
    FROM contrato c
    INNER JOIN tipo_contrato tc ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
    INNER JOIN propiedad pr ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
    INNER JOIN cliente cl ON c.ID_CLIENTE = cl.ID_CLIENTE
    INNER JOIN persona pc ON cl.ID_PERSONA = pc.ID_PERSONA
    INNER JOIN agente ag ON c.ID_AGENTE = ag.ID_AGENTE
    INNER JOIN persona pa ON ag.ID_PERSONA = pa.ID_PERSONA
    INNER JOIN estado_contrato ec ON c.ID_ESTADO_CON = ec.ID_ESTADO_CON
    ORDER BY c.Fecha_Inicio DESC;
END$$

-- =====================================================
-- READ - Buscar contratos por cliente
-- =====================================================
CREATE PROCEDURE sp_buscar_contratos_cliente(
    IN p_id_cliente INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_buscar_contratos_cliente', 'tabla contrato', 'Error al buscar contratos');
    END;

    SELECT 
        c.ID_CONTRATO,
        tc.Tipo_Contrato,
        pr.Direccion AS Propiedad,
        c.Fecha_Inicio,
        c.Fecha_Fin,
        c.Valor_Mensual,
        c.Valor_Total,
        ec.Estado_Contrato AS Estado
    FROM contrato c
    INNER JOIN tipo_contrato tc ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
    INNER JOIN propiedad pr ON c.ID_PROPIEDAD = pr.ID_PROPIEDAD
    INNER JOIN estado_contrato ec ON c.ID_ESTADO_CON = ec.ID_ESTADO_CON
    WHERE c.ID_CLIENTE = p_id_cliente
    ORDER BY c.Fecha_Inicio DESC;
END$$

-- =====================================================
-- UPDATE - Actualizar estado y fecha fin del contrato
-- =====================================================
CREATE PROCEDURE sp_actualizar_contrato(
    IN p_id_contrato INT,
    IN p_id_estado_con INT,
    IN p_fecha_fin DATE,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_estado_anterior INT;
    DECLARE v_fecha_fin_anterior DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar el contrato';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_contrato', 'tabla contrato',
                CONCAT('Error al actualizar contrato ID: ', p_id_contrato));
    END;

    IF NOT EXISTS (SELECT 1 FROM contrato WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: Contrato no encontrado';

    ELSEIF NOT EXISTS (SELECT 1 FROM estado_contrato WHERE ID_ESTADO_CON = p_id_estado_con) THEN
        SET p_resultado = 'ERROR: Estado de contrato no válido';

    ELSE
        SELECT ID_ESTADO_CON, Fecha_Fin
        INTO v_estado_anterior, v_fecha_fin_anterior
        FROM contrato WHERE ID_CONTRATO = p_id_contrato;

        UPDATE contrato
        SET ID_ESTADO_CON = p_id_estado_con,
            Fecha_Fin      = p_fecha_fin
        WHERE ID_CONTRATO = p_id_contrato;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_contrato', 'tabla contrato',
                CONCAT('Contrato ID ', p_id_contrato,
                       ' | Estado: ', v_estado_anterior, ' -> ', p_id_estado_con,
                       ' | Fecha fin: ', v_fecha_fin_anterior, ' -> ', p_fecha_fin));

        SET p_resultado = CONCAT('OK: Contrato ID ', p_id_contrato, ' actualizado');
    END IF;
END$$

-- =====================================================
-- DELETE - Anulación del contrato y libera la propiedad
-- =====================================================
CREATE PROCEDURE sp_anular_contrato(
    IN p_id_contrato INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_propiedad INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo anular el contrato';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_anular_contrato', 'tabla contrato',
                CONCAT('Error al anular contrato ID: ', p_id_contrato));
    END;

    IF NOT EXISTS (SELECT 1 FROM contrato WHERE ID_CONTRATO = p_id_contrato) THEN
        SET p_resultado = 'ERROR: Contrato no encontrado';
    ELSE
        SELECT ID_PROPIEDAD INTO v_id_propiedad
        FROM contrato WHERE ID_CONTRATO = p_id_contrato;

        -- Estado 3 = Anulado
        UPDATE contrato SET ID_ESTADO_CON = 3 WHERE ID_CONTRATO = p_id_contrato;

        -- Devolver propiedad a disponible (estado 1)
        UPDATE propiedad SET ID_ESTADO = 1 WHERE ID_PROPIEDAD = v_id_propiedad;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_anular_contrato', 'tabla contrato',
                CONCAT('Contrato ID ', p_id_contrato, ' anulado',
                       ' | Propiedad ID ', v_id_propiedad, ' devuelta a disponible'));

        SET p_resultado = CONCAT('OK: Contrato ID ', p_id_contrato, ' anulado. Propiedad disponible nuevamente');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_contrato(1, 1, 1, 1, '2025-03-01', '2026-03-01',
    1800000, 21600000, 1, @resultado);
SELECT @resultado;

CALL sp_leer_contratos();

CALL sp_buscar_contratos_cliente(1);

CALL sp_actualizar_contrato(1, 2, '2025-12-31', @resultado);
SELECT @resultado;

CALL sp_anular_contrato(1, @resultado);
SELECT @resultado;