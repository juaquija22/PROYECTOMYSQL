-- =============================================================
--  SISTEMA DE GESTIÓN INMOBILIARIA
--  Función 1: fn_calcular_comision
--  Calcula la comisión del agente (5%) sobre el Valor_Total
--  de un contrato de Venta.
--  Retorna 0.00 si el contrato no es de tipo Venta o no existe.
--  Registra errores en logs_errores y ejecución en logs_cambios.
-- =============================================================

USE proyecto_inmobiliaria;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_calcular_comision$$

CREATE FUNCTION fn_calcular_comision(p_id_contrato INT)
RETURNS DECIMAL(15,2)
DETERMINISTIC
MODIFIES SQL DATA
COMMENT 'Calcula la comisión del agente (5%) sobre el valor total de un contrato de Venta'
BEGIN
    -- -------------------------------------------------------
    -- Variables locales
    -- -------------------------------------------------------
    DECLARE v_existe        INT           DEFAULT 0;
    DECLARE v_tipo_contrato INT           DEFAULT 0;
    DECLARE v_valor_total   BIGINT        DEFAULT 0;
    DECLARE v_comision      DECIMAL(15,2) DEFAULT 0.00;
    DECLARE v_pct_comision  DECIMAL(5,2)  DEFAULT 5.00;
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
            'fn_calcular_comision',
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
            'fn_calcular_comision',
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
            'fn_calcular_comision',
            CONCAT('No existe contrato con ID_CONTRATO: ', p_id_contrato)
        );
        RETURN 0.00;
    END IF;

    -- -------------------------------------------------------
    -- Obtener datos del contrato (ya confirmado que existe)
    -- -------------------------------------------------------
    SELECT ID_TIPO_CONTRATO,
           COALESCE(Valor_Total, 0)
    INTO   v_tipo_contrato,
           v_valor_total
    FROM   CONTRATO
    WHERE  ID_CONTRATO = p_id_contrato;

    -- -------------------------------------------------------
    -- Validar que sea contrato de Venta (ID_TIPO_CONTRATO = 2)
    -- -------------------------------------------------------
    IF v_tipo_contrato <> 2 THEN
        INSERT INTO logs_errores (
            Fecha_Error,
            Nombre_Error,
            Lugar_Error,
            Detalle
        ) VALUES (
            NOW(),
            'TIPO_CONTRATO_INVALIDO',
            'fn_calcular_comision',
            CONCAT('El contrato ID: ', p_id_contrato,
                   ' no es de tipo Venta. Tipo actual: ', v_tipo_contrato)
        );
        RETURN 0.00;
    END IF;

    -- -------------------------------------------------------
    -- Calcular comisión
    -- -------------------------------------------------------
    SET v_comision = ROUND(v_valor_total * v_pct_comision / 100, 2);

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
        'CALCULO_COMISION',
        'fn_calcular_comision',
        CONCAT('Comisión calculada — Contrato ID: ', p_id_contrato,
               ' | Valor Total: $', v_valor_total,
               ' | Comisión (', v_pct_comision, '%): $', v_comision)
    );

    RETURN v_comision;

END$$

DELIMITER ;


-- =============================================================
--  PRUEBAS
-- =============================================================

-- Contrato 2 es Venta con Valor_Total = 450,000,000
-- Resultado esperado: 22,500,000.00
SELECT fn_calcular_comision(2) AS comision_venta;

-- Contrato 1 es Arriendo → error en logs_errores, retorna 0.00
SELECT fn_calcular_comision(1) AS comision_arriendo;

-- Contrato inexistente → error en logs_errores, retorna 0.00
SELECT fn_calcular_comision(999) AS contrato_inexistente;

-- Parámetro NULL → error en logs_errores, retorna 0.00
SELECT fn_calcular_comision(NULL) AS parametro_nulo;

-- Ver comisión de todos los contratos de Venta
SELECT
    c.ID_CONTRATO,
    tc.Tipo_Contrato,
    c.Valor_Total,
    fn_calcular_comision(c.ID_CONTRATO) AS Comision_Agente
FROM   CONTRATO c
JOIN   TIPO_CONTRATO tc ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
WHERE  c.ID_TIPO_CONTRATO = 2;

-- Verificar logs generados
SELECT * FROM logs_errores ORDER BY Log_ID DESC LIMIT 10;
SELECT * FROM logs_cambios ORDER BY Log_ID DESC LIMIT 10;