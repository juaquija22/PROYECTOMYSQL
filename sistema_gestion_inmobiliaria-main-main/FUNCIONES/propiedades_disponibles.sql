-- =============================================================
--  SISTEMA DE GESTIÓN INMOBILIARIA
--  Función 3: fn_propiedades_disponibles
--  Cuenta el total de propiedades en estado Disponible (1)
--  filtradas por tipo de propiedad.
--    1 = Casa
--    2 = Apartamento
--    3 = Local Comercial
--  Retorna 0 si el tipo no existe o no hay disponibles.
--  Registra errores en logs_errores y ejecución en logs_cambios.
-- =============================================================

USE proyecto_inmobiliaria;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_propiedades_disponibles$$

CREATE FUNCTION fn_propiedades_disponibles(p_id_tipo INT)
RETURNS INT
DETERMINISTIC
MODIFIES SQL DATA
COMMENT 'Cuenta propiedades en estado Disponible filtradas por tipo (1=Casa, 2=Apto, 3=Local)'
BEGIN
    -- -------------------------------------------------------
    -- Variables locales
    -- -------------------------------------------------------
    DECLARE v_tipo_existe   INT          DEFAULT 0;
    DECLARE v_total         INT          DEFAULT 0;
    DECLARE v_nombre_tipo   VARCHAR(50)  DEFAULT '';
    DECLARE v_mensaje_error VARCHAR(500) DEFAULT '';

    -- -------------------------------------------------------
    -- Handler: captura cualquier SQLEXCEPTION
    -- Registra el error en logs_errores y retorna 0
    -- -------------------------------------------------------
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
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
            'fn_propiedades_disponibles',
            CONCAT('ID_TIPO: ', COALESCE(p_id_tipo, 'NULL'),
                   ' — ', v_mensaje_error)
        );

        RETURN 0;
    END;

    -- -------------------------------------------------------
    -- Validar que el parámetro no sea NULL
    -- -------------------------------------------------------
    IF p_id_tipo IS NULL THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'PARAMETRO_NULO',
            'fn_propiedades_disponibles',
            'El parámetro p_id_tipo llegó como NULL'
        );
        RETURN 0;
    END IF;

    -- -------------------------------------------------------
    -- Verificar que el tipo de propiedad exista
    -- -------------------------------------------------------
    SELECT COUNT(*),
           COALESCE(MAX(Tipo_Propiedad), '')
    INTO   v_tipo_existe,
           v_nombre_tipo
    FROM   TIPO_PROPIEDAD
    WHERE  ID_TIPO = p_id_tipo;

    IF v_tipo_existe = 0 THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'TIPO_NO_ENCONTRADO',
            'fn_propiedades_disponibles',
            CONCAT('No existe tipo de propiedad con ID_TIPO: ', p_id_tipo)
        );
        RETURN 0;
    END IF;

    -- -------------------------------------------------------
    -- Contar propiedades disponibles del tipo solicitado
    -- ID_ESTADO = 1 → Disponible
    -- -------------------------------------------------------
    SELECT COUNT(*)
    INTO   v_total
    FROM   PROPIEDAD
    WHERE  ID_TIPO   = p_id_tipo
      AND  ID_ESTADO = 1
      AND  Activo    = 1;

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
        'CONSULTA_DISPONIBLES',
        'fn_propiedades_disponibles',
        CONCAT('Consulta ejecutada — Tipo: ', v_nombre_tipo,
               ' (ID: ', p_id_tipo, ')',
               ' | Propiedades disponibles: ', v_total)
    );

    RETURN v_total;

END$$

DELIMITER ;


-- =============================================================
--  PRUEBAS
-- =============================================================

-- Casas disponibles (tipo 1)
SELECT fn_propiedades_disponibles(1) AS Casas_Disponibles;

-- Apartamentos disponibles (tipo 2)
SELECT fn_propiedades_disponibles(2) AS Apartamentos_Disponibles;

-- Locales Comerciales disponibles (tipo 3)
SELECT fn_propiedades_disponibles(3) AS Locales_Disponibles;

-- Tipo inexistente → error en logs_errores, retorna 0
SELECT fn_propiedades_disponibles(99) AS Tipo_Inexistente;

-- Parámetro NULL → error en logs_errores, retorna 0
SELECT fn_propiedades_disponibles(NULL) AS Parametro_Nulo;

-- Resumen completo: disponibles por cada tipo
SELECT
    tp.ID_TIPO,
    tp.Tipo_Propiedad,
    fn_propiedades_disponibles(tp.ID_TIPO) AS Total_Disponibles
FROM TIPO_PROPIEDAD tp
ORDER BY tp.ID_TIPO;

-- Verificar logs generados
SELECT * FROM logs_errores ORDER BY Log_ID DESC LIMIT 10;
SELECT * FROM logs_cambios ORDER BY Log_ID DESC LIMIT 10;