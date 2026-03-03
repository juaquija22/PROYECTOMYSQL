
USE proyecto_inmobiliaria;

DELIMITER $$

-- =====================================================
-- CREATE - Insertar una nueva persona
-- =====================================================
CREATE PROCEDURE sp_crear_persona(
    IN p_id_tipo_doc INT,
    IN p_num_documento VARCHAR(20),
    IN p_primer_nombre VARCHAR(80),
    IN p_segundo_nombre VARCHAR(80),
    IN p_primer_apellido VARCHAR(80),
    IN p_segundo_apellido VARCHAR(80),
    IN p_email VARCHAR(120),
    IN p_telefono VARCHAR(20),
    IN p_fecha_nacimiento DATE,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo crear la persona';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_crear_persona', 'tabla persona', 'Error al insertar nueva persona');
    END;

    IF EXISTS (SELECT 1 FROM persona WHERE Num_Documento = p_num_documento) THEN
        SET p_resultado = 'ERROR: El documento ya está registrado';
    ELSE
        INSERT INTO persona (
            ID_TIPO_DOC, Num_Documento, Primer_Nombre, Segundo_Nombre,
            Primer_Apellido, Segundo_Apellido, Email, Telefono,
            Fecha_Nacimiento, Activo
        ) VALUES (
            p_id_tipo_doc, p_num_documento, p_primer_nombre, p_segundo_nombre,
            p_primer_apellido, p_segundo_apellido, p_email, p_telefono,
            p_fecha_nacimiento, 1
        );

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_crear_persona', 'tabla persona',
                CONCAT('Nueva persona registrada con documento: ', p_num_documento));

        SET p_resultado = CONCAT('OK: Persona creada con ID ', LAST_INSERT_ID());
    END IF;
END$$

-- =====================================================
-- READ - Consultar todas las personas activas
-- =====================================================
CREATE PROCEDURE sp_leer_personas()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_leer_personas', 'tabla persona', 'Error al consultar personas');
    END;

    SELECT 
        p.ID_PERSONA,
        td.Tipo_Documento,
        p.Num_Documento,
        p.Primer_Nombre,
        p.Segundo_Nombre,
        p.Primer_Apellido,
        p.Segundo_Apellido,
        p.Email,
        p.Telefono,
        p.Fecha_Nacimiento,
        p.Activo
    FROM persona p
    INNER JOIN tipo_documento td ON p.ID_TIPO_DOC = td.ID_TIPO_DOC
    WHERE p.Activo = 1
    ORDER BY p.Primer_Apellido, p.Primer_Nombre;
END$$

-- =====================================================
-- READ - Buscar persona por documento
-- =====================================================
CREATE PROCEDURE sp_buscar_persona_documento(
    IN p_num_documento VARCHAR(20)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_buscar_persona_documento', 'tabla persona', 'Error al buscar persona');
    END;

    SELECT 
        p.ID_PERSONA,
        td.Tipo_Documento,
        p.Num_Documento,
        p.Primer_Nombre,
        p.Segundo_Nombre,
        p.Primer_Apellido,
        p.Segundo_Apellido,
        p.Email,
        p.Telefono,
        p.Fecha_Nacimiento,
        p.Activo
    FROM persona p
    INNER JOIN tipo_documento td ON p.ID_TIPO_DOC = td.ID_TIPO_DOC
    WHERE p.Num_Documento = p_num_documento;
END$$

-- =====================================================
-- UPDATE - Actualizar email y teléfono de una persona
-- =====================================================
CREATE PROCEDURE sp_actualizar_persona(
    IN p_id_persona INT,
    IN p_email VARCHAR(120),
    IN p_telefono VARCHAR(20),
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_email_anterior VARCHAR(120);
    DECLARE v_telefono_anterior VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo actualizar la persona';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_actualizar_persona', 'tabla persona',
                CONCAT('Error al actualizar persona ID: ', p_id_persona));
    END;

    IF NOT EXISTS (SELECT 1 FROM persona WHERE ID_PERSONA = p_id_persona AND Activo = 1) THEN
        SET p_resultado = 'ERROR: Persona no encontrada o inactiva';
    ELSE
        -- Guardar valores anteriores para dejarlos en el log
        SELECT Email, Telefono INTO v_email_anterior, v_telefono_anterior
        FROM persona WHERE ID_PERSONA = p_id_persona;

        UPDATE persona
        SET Email    = p_email,
            Telefono = p_telefono
        WHERE ID_PERSONA = p_id_persona;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_actualizar_persona', 'tabla persona',
                CONCAT('Persona ID ', p_id_persona,
                       ' | Email: ', v_email_anterior, ' -> ', p_email,
                       ' | Tel: ', v_telefono_anterior, ' -> ', p_telefono));

        SET p_resultado = CONCAT('OK: Persona ID ', p_id_persona, ' actualizada');
    END IF;
END$$

-- =====================================================
-- DELETE - Baja lógica de una persona (Activo = 0)
-- =====================================================
CREATE PROCEDURE sp_eliminar_persona(
    IN p_id_persona INT,
    OUT p_resultado VARCHAR(100)
)
BEGIN
    DECLARE v_documento VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_resultado = 'ERROR: No se pudo eliminar la persona';
        INSERT INTO logs_errores (Fecha_Error, Nombre_Error, Lugar_Cambio, Detalle)
        VALUES (NOW(), 'sp_eliminar_persona', 'tabla persona',
                CONCAT('Error al desactivar persona ID: ', p_id_persona));
    END;

    IF NOT EXISTS (SELECT 1 FROM persona WHERE ID_PERSONA = p_id_persona AND Activo = 1) THEN
        SET p_resultado = 'ERROR: Persona no encontrada o ya inactiva';
    ELSE
        SELECT Num_Documento INTO v_documento FROM persona WHERE ID_PERSONA = p_id_persona;

        UPDATE persona SET Activo = 0 WHERE ID_PERSONA = p_id_persona;

        INSERT INTO logs_cambios (Fecha_Cambio, Nombre_Cambio, Lugar_Cambio, Descripcion)
        VALUES (NOW(), 'sp_eliminar_persona', 'tabla persona',
                CONCAT('Persona ID ', p_id_persona, ' (Doc: ', v_documento, ') desactivada'));

        SET p_resultado = CONCAT('OK: Persona ID ', p_id_persona, ' desactivada');
    END IF;
END$$

DELIMITER ;

-- =====================================================
-- EJEMPLOS DE USO
-- =====================================================

CALL sp_crear_persona(1, '1098765432', 'Carlos', 'Andres', 'Gomez', 'Perez',
    'carlos.gomez@email.com', '3001234567', '1990-05-15', @resultado);
SELECT @resultado;

CALL sp_leer_personas();

CALL sp_buscar_persona_documento('1098765432');

CALL sp_actualizar_persona(1, 'nuevo@email.com', '3109876543', @resultado);
SELECT @resultado;

CALL sp_eliminar_persona(1, @resultado);
SELECT @resultado;