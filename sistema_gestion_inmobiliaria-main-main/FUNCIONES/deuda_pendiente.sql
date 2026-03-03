-- =============================================================
--  SISTEMA DE GESTIÓN INMOBILIARIA
--  Función 2: fn_deuda_pendiente
--  Calcula la deuda pendiente de un contrato de arriendo.
--  Suma todas las cuotas en estado Pendiente (1) o Vencida (3).
--  Retorna 0.00 si el contrato no es Arriendo o no existe.
--  Registra errores en logs_errores y ejecución en logs_cambios.
-- =============================================================

USE proyecto_inmobiliaria;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_deuda_pendiente$$

CREATE FUNCTION fn_deuda_pendiente(p_id_contrato INT)
RETURNS DECIMAL(15,2)
DETERMINISTIC
MODIFIES SQL DATA
COMMENT 'Suma cuotas Pendientes y Vencidas de un contrato de arriendo'
BEGIN
    -- -------------------------------------------------------
    -- Variables locales
    -- -------------------------------------------------------
    DECLARE v_existe        INT           DEFAULT 0;
    DECLARE v_tipo_contrato INT           DEFAULT 0;
    DECLARE v_deuda         DECIMAL(15,2) DEFAULT 0.00;
    DECLARE v_mensaje_error VARCHAR(500)  DEFAULT '';

    -- -------------------------------------------------------
    -- Handler: captura cualquier SQLEXCEPTION
    -- Registra el error en logs_errores y retorna 0.00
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
            'fn_deuda_pendiente',
            CONCAT('ID_CONTRATO: ', COALESCE(p_id_contrato, 'NULL'),
                   ' — ', v_mensaje_error)
        );

        RETURN 0.00;
    END;

    -- -------------------------------------------------------
    -- Validar que el parámetro no sea NULL
    -- -------------------------------------------------------
    IF p_id_contrato IS NULL THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'PARAMETRO_NULO',
            'fn_deuda_pendiente',
            'El parámetro p_id_contrato llegó como NULL'
        );
        RETURN 0.00;
    END IF;

    -- -------------------------------------------------------
    -- Verificar que el contrato exista
    -- -------------------------------------------------------
    SELECT COUNT(*)
    INTO   v_existe
    FROM   CONTRATO
    WHERE  ID_CONTRATO = p_id_contrato;

    IF v_existe = 0 THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'CONTRATO_NO_ENCONTRADO',
            'fn_deuda_pendiente',
            CONCAT('No existe contrato con ID_CONTRATO: ', p_id_contrato)
        );
        RETURN 0.00;
    END IF;

    -- -------------------------------------------------------
    -- Obtener tipo del contrato (ya confirmado que existe)
    -- -------------------------------------------------------
    SELECT ID_TIPO_CONTRATO
    INTO   v_tipo_contrato
    FROM   CONTRATO
    WHERE  ID_CONTRATO = p_id_contrato;

    -- -------------------------------------------------------
    -- Validar que sea contrato de Arriendo (ID_TIPO_CONTRATO = 1)
    -- -------------------------------------------------------
    IF v_tipo_contrato <> 1 THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'TIPO_CONTRATO_INVALIDO',
            'fn_deuda_pendiente',
            CONCAT('El contrato ID: ', p_id_contrato,
                   ' no es de tipo Arriendo. Tipo actual: ', v_tipo_contrato)
        );
        RETURN 0.00;
    END IF;

    -- -------------------------------------------------------
    -- Sumar cuotas Pendientes (1) y Vencidas (3)
    -- -------------------------------------------------------
    SELECT COALESCE(SUM(Valor_Cuota), 0)
    INTO   v_deuda
    FROM   CUOTA_ARRIENDO
    WHERE  ID_CONTRATO   = p_id_contrato
      AND  ID_ESTADO_CUO IN (1, 3);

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
        'CALCULO_DEUDA',
        'fn_deuda_pendiente',
        CONCAT('Deuda calculada — Contrato ID: ', p_id_contrato,
               ' | Total deuda pendiente: $', v_deuda)
    );

    RETURN v_deuda;

END$$

DELIMITER ;


-- =============================================================
--  PRUEBAS
-- =============================================================

-- Contrato 1 tiene cuota 3 Vencida (2,500,000)
-- Resultado esperado: 2,500,000.00
SELECT fn_deuda_pendiente(1) AS deuda_contrato_1;

-- Contrato 3 tiene cuota 4 Pendiente (3,800,000)
-- Resultado esperado: 3,800,000.00
SELECT fn_deuda_pendiente(3) AS deuda_contrato_3;

-- Contrato 4 tiene cuota 5 Pendiente (3,200,000)
-- Resultado esperado: 3,200,000.00
SELECT fn_deuda_pendiente(4) AS deuda_contrato_4;

-- Contrato 2 es Venta → error en logs_errores, retorna 0.00
SELECT fn_deuda_pendiente(2) AS contrato_venta;

-- Contrato inexistente → error en logs_errores, retorna 0.00
SELECT fn_deuda_pendiente(999) AS contrato_inexistente;

-- Parámetro NULL → error en logs_errores, retorna 0.00
SELECT fn_deuda_pendiente(NULL) AS parametro_nulo;

-- Ver deuda de todos los contratos de Arriendo
SELECT
    c.ID_CONTRATO,
    tc.Tipo_Contrato,
    c.Valor_Total,
    fn_deuda_pendiente(c.ID_CONTRATO) AS Deuda_Pendiente
FROM   CONTRATO c
JOIN   TIPO_CONTRATO tc ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
WHERE  c.ID_TIPO_CONTRATO = 1;

-- Verificar logs generados
SELECT * FROM logs_errores ORDER BY Log_ID DESC LIMIT 10;
SELECT * FROM logs_cambios ORDER BY Log_ID DESC LIMIT 10;