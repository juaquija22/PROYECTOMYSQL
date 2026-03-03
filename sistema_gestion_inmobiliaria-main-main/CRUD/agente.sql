
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Registrar un nuevo agente inmobiliario
-- =====================================================
CREATE PROCEDURE sp_crear_agente(
    IN p_id_persona INT,
    IN p_email_corporativo VARCHAR(120),
    IN p_fecha_ingreso DATE,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo registrar el agente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_agente', 'tabla agente', 'Error al insertar agente');
    END;

    IF NOT EXISTS (SELECT 1 FROM persona WHERE ID_PERSONA = p_id_persona AND Activo = 1) THEN
        SET p_resultado = 'ERROR: La persona no existe o está inactiva';

    ELSEIF EXISTS (SELECT 1 FROM agente WHERE ID_PERSONA = p_id_persona) THEN
        SET p_resultado = 'ERROR: Esta persona ya está registrada como agente';

    ELSEIF EXISTS (SELECT 1 FROM agente WHERE Email_Corporativo = p_email_corporativo) THEN
        SET p_resultado = 'ERROR: El email corporativo ya está en uso';

    ELSE
        INSERT INTO agente (ID_PERSONA, Email_Corporativo, Fecha_Ingreso)
        VALUES (p_id_persona, p_email_corporativo, p_fecha_ingreso);

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_agente', 'tabla agente',
                CONCAT('Nuevo agente registrado para persona ID: ', p_id_persona,
                       ' | Email corporativo: ', p_email_corporativo));

        SET p_resultado = CONCAT('OK: Agente creado con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar todos los agentes activos
-- =====================================================
CREATE PROCEDURE sp_leer_agentes()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_agentes', 'tabla agente', 'Error al consultar agentes');
    END;

    SELECT 
        a.ID_AGENTE,
        p.Num_Documento,
        CONCAT(p.Primer_Nombre, ' ', p.Primer_Apellido) AS Nombre_Completo,
        a.Email_Corporativo,
        a.Fecha_Ingreso,
        p.Telefono,
        (SELECT COUNT(*) FROM contrato c WHERE c.ID_AGENTE = a.ID_AGENTE) AS Total_Contratos
    FROM agente a
    INNER JOIN persona p ON a.ID_PERSONA = p.ID_PERSONA
    WHERE p.Activo = 1
    ORDER BY p.Primer_Apellido;
END$$

-- =====================================================
-- READ - Buscar agente por ID
-- =====================================================
CREATE PROCEDURE sp_buscar_agente(
    IN p_id_agente INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_buscar_agente', 'tabla agente', 'Error al buscar agente');
    END;

    SELECT 
        a.ID_AGENTE,
        p.Num_Documento,
        CONCAT(p.Primer_Nombre, ' ', p.Segundo_Nombre, ' ',
               p.Primer_Apellido, ' ', p.Segundo_Apellido) AS Nombre_Completo,
        p.Email AS Email_Personal,
        a.Email_Corporativo,
        a.Fecha_Ingreso,
        p.Telefono,
        p.Activo
    FROM agente a
    INNER JOIN persona p ON a.ID_PERSONA = p.ID_PERSONA
    WHERE a.ID_AGENTE = p_id_agente;
END$$

-- =====================================================
-- UPDATE - Actualizar email corporativo del agente
-- =====================================================
CREATE PROCEDURE sp_actualizar_agente(
    IN p_id_agente INT,
    IN p_email_corporativo VARCHAR(120),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_email_anterior VARCHAR(120);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar el agente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_agente', 'tabla agente',
                CONCAT('Error al actualizar agente ID: ', p_id_agente));
    END;

    IF NOT EXISTS (SELECT 1 FROM agente WHERE ID_AGENTE = p_id_agente) THEN
        SET p_resultado = 'ERROR: Agente no encontrado';

    ELSEIF EXISTS (
        SELECT 1 FROM agente
        WHERE Email_Corporativo = p_email_corporativo AND ID_AGENTE != p_id_agente
    ) THEN
        SET p_resultado = 'ERROR: El email corporativo ya está en uso por otro agente';

    ELSE
        SELECT Email_Corporativo INTO v_email_anterior
        FROM agente WHERE ID_AGENTE = p_id_agente;

        UPDATE agente
        SET Email_Corporativo = p_email_corporativo
        WHERE ID_AGENTE = p_id_agente;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_agente', 'tabla agente',
                CONCAT('Agente ID ', p_id_agente,
                       ' | Email anterior: ', v_email_anterior,
                       ' -> nuevo: ', p_email_corporativo));

        SET p_resultado = CONCAT('OK: Agente ID ', p_id_agente, ' actualizado');
    END IF;
END$$

-- =====================================================
-- DELETE - Baja lógica del agente
-- =====================================================
CREATE PROCEDURE sp_eliminar_agente(
    IN p_id_agente INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_persona INT;
    DECLARE v_documento VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo desactivar el agente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_eliminar_agente', 'tabla agente',
                CONCAT('Error al desactivar agente ID: ', p_id_agente));
    END;

    IF NOT EXISTS (SELECT 1 FROM agente WHERE ID_AGENTE = p_id_agente) THEN
        SET p_resultado = 'ERROR: Agente no encontrado';

    ELSEIF EXISTS (
        SELECT 1 FROM contrato WHERE ID_AGENTE = p_id_agente AND ID_ESTADO_CON = 1
    ) THEN
        SET p_resultado = 'ERROR: El agente tiene contratos activos, no se puede desactivar';

    ELSE
        SELECT a.ID_PERSONA, p.Num_Documento
        INTO v_id_persona, v_documento
        FROM agente a
        INNER JOIN persona p ON a.ID_PERSONA = p.ID_PERSONA
        WHERE a.ID_AGENTE = p_id_agente;

        UPDATE persona SET Activo = 0 WHERE ID_PERSONA = v_id_persona;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_eliminar_agente', 'tabla agente',
                CONCAT('Agente ID ', p_id_agente, ' (Doc: ', v_documento, ') desactivado'));

        SET p_resultado = CONCAT('OK: Agente ID ', p_id_agente, ' desactivado');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_agente(2, 'agente.juan@inmobiliaria.com', '2023-01-15', @resultado);
SELECT @resultado;

CALL sp_leer_agentes();

CALL sp_buscar_agente(1);

CALL sp_actualizar_agente(1, 'nuevo.agente@inmobiliaria.com', @resultado);
SELECT @resultado;

CALL sp_eliminar_agente(1, @resultado);
SELECT @resultado;