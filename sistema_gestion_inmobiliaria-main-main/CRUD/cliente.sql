
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Registrar un nuevo cliente
-- =====================================================
CREATE PROCEDURE sp_crear_cliente(
    IN p_id_persona INT,
    IN p_id_ciudad_res INT,
    IN p_direccion_residencia VARCHAR(200),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo registrar el cliente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_cliente', 'tabla cliente', 'Error al insertar cliente');
    END;

    IF NOT EXISTS (SELECT 1 FROM persona WHERE ID_PERSONA = p_id_persona AND Activo = 1) THEN
        SET p_resultado = 'ERROR: La persona no existe o está inactiva';

    ELSEIF EXISTS (SELECT 1 FROM cliente WHERE ID_PERSONA = p_id_persona) THEN
        SET p_resultado = 'ERROR: Esta persona ya está registrada como cliente';

    ELSE
        INSERT INTO cliente (ID_PERSONA, ID_CIUDAD_RES, Direccion_Residencia)
        VALUES (p_id_persona, p_id_ciudad_res, p_direccion_residencia);

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_cliente', 'tabla cliente',
                CONCAT('Nuevo cliente registrado para persona ID: ', p_id_persona,
                       ' | Dirección: ', p_direccion_residencia));

        SET p_resultado = CONCAT('OK: Cliente creado con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar todos los clientes
-- =====================================================
CREATE PROCEDURE sp_leer_clientes()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_clientes', 'tabla cliente', 'Error al consultar clientes');
    END;

    SELECT 
        c.ID_CLIENTE,
        p.Num_Documento,
        CONCAT(p.Primer_Nombre, ' ', p.Primer_Apellido) AS Nombre_Completo,
        p.Email,
        p.Telefono,
        ci.Ciudad AS Ciudad_Residencia,
        c.Direccion_Residencia
    FROM cliente c
    INNER JOIN persona p ON c.ID_PERSONA = p.ID_PERSONA
    INNER JOIN ciudad ci ON c.ID_CIUDAD_RES = ci.ID_CIUDAD
    WHERE p.Activo = 1
    ORDER BY p.Primer_Apellido;
END$$

-- =====================================================
-- READ - Buscar cliente por ID
-- =====================================================
CREATE PROCEDURE sp_buscar_cliente(
    IN p_id_cliente INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_buscar_cliente', 'tabla cliente', 'Error al buscar cliente');
    END;

    SELECT 
        c.ID_CLIENTE,
        p.Num_Documento,
        CONCAT(p.Primer_Nombre, ' ', p.Segundo_Nombre, ' ',
               p.Primer_Apellido, ' ', p.Segundo_Apellido) AS Nombre_Completo,
        p.Email,
        p.Telefono,
        p.Fecha_Nacimiento,
        ci.Ciudad AS Ciudad_Residencia,
        c.Direccion_Residencia
    FROM cliente c
    INNER JOIN persona p ON c.ID_PERSONA = p.ID_PERSONA
    INNER JOIN ciudad ci ON c.ID_CIUDAD_RES = ci.ID_CIUDAD
    WHERE c.ID_CLIENTE = p_id_cliente;
END$$

-- =====================================================
-- UPDATE - Actualizar ciudad y dirección del cliente
-- =====================================================
CREATE PROCEDURE sp_actualizar_cliente(
    IN p_id_cliente INT,
    IN p_id_ciudad_res INT,
    IN p_direccion_residencia VARCHAR(200),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_direccion_anterior VARCHAR(200);
    DECLARE v_ciudad_anterior INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar el cliente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_cliente', 'tabla cliente',
                CONCAT('Error al actualizar cliente ID: ', p_id_cliente));
    END;

    IF NOT EXISTS (SELECT 1 FROM cliente WHERE ID_CLIENTE = p_id_cliente) THEN
        SET p_resultado = 'ERROR: Cliente no encontrado';
    ELSE
        -- Guardar valores anteriores para el log
        SELECT ID_CIUDAD_RES, Direccion_Residencia
        INTO v_ciudad_anterior, v_direccion_anterior
        FROM cliente WHERE ID_CLIENTE = p_id_cliente;

        UPDATE cliente
        SET ID_CIUDAD_RES       = p_id_ciudad_res,
            Direccion_Residencia = p_direccion_residencia
        WHERE ID_CLIENTE = p_id_cliente;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_cliente', 'tabla cliente',
                CONCAT('Cliente ID ', p_id_cliente,
                       ' | Ciudad anterior: ', v_ciudad_anterior, ' -> nueva: ', p_id_ciudad_res,
                       ' | Dirección anterior: ', v_direccion_anterior, ' -> nueva: ', p_direccion_residencia));

        SET p_resultado = CONCAT('OK: Cliente ID ', p_id_cliente, ' actualizado');
    END IF;
END$$

-- =====================================================
-- DELETE - Baja lógica del cliente
-- =====================================================
CREATE PROCEDURE sp_eliminar_cliente(
    IN p_id_cliente INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_id_persona INT;
    DECLARE v_documento VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo eliminar el cliente';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_eliminar_cliente', 'tabla cliente',
                CONCAT('Error al desactivar cliente ID: ', p_id_cliente));
    END;

    IF NOT EXISTS (SELECT 1 FROM cliente WHERE ID_CLIENTE = p_id_cliente) THEN
        SET p_resultado = 'ERROR: Cliente no encontrado';

    ELSEIF EXISTS (
        SELECT 1 FROM contrato WHERE ID_CLIENTE = p_id_cliente AND ID_ESTADO_CON = 1
    ) THEN
        SET p_resultado = 'ERROR: El cliente tiene contratos activos, no se puede eliminar';

    ELSE
        SELECT c.ID_PERSONA, p.Num_Documento
        INTO v_id_persona, v_documento
        FROM cliente c
        INNER JOIN persona p ON c.ID_PERSONA = p.ID_PERSONA
        WHERE c.ID_CLIENTE = p_id_cliente;

        UPDATE persona SET Activo = 0 WHERE ID_PERSONA = v_id_persona;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_eliminar_cliente', 'tabla cliente',
                CONCAT('Cliente ID ', p_id_cliente, ' (Doc: ', v_documento, ') desactivado'));

        SET p_resultado = CONCAT('OK: Cliente ID ', p_id_cliente, ' desactivado');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_cliente(1, 1, 'Calle 45 # 23-10, Bucaramanga', @resultado);
SELECT @resultado;

CALL sp_leer_clientes();

CALL sp_buscar_cliente(1);

CALL sp_actualizar_cliente(1, 2, 'Carrera 27 # 45-60, Apto 302', @resultado);
SELECT @resultado;

CALL sp_eliminar_cliente(1, @resultado);
SELECT @resultado;
