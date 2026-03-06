

--Trigger 1: Crear un trigger que se active al actualizar el precio de una propiedad, registrando el cambio en una tabla auditoria_precios con:

USE proyecto_inmobiliaria;

DELIMITER $$

DROP TABLE IF EXISTS auditoria_precios$$

CREATE TABLE auditoria_precios (
    id_auditoria INT NOT NULL AUTO_INCREMENT,
    id_propiedad INT NOT NULL,
    precio_anterior BIGINT,
    precio_nuevo BIGINT,
    fecha_cambio DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    usuario VARCHAR(100),
    PRIMARY KEY (id_auditoria)
)$$

DROP TRIGGER IF EXISTS trg_auditoria_precio_propiedad$$

CREATE TRIGGER trg_auditoria_precio_propiedad
AFTER UPDATE ON PROPIEDAD
FOR EACH ROW
BEGIN
    DECLARE v_usuario VARCHAR(100) DEFAULT CURRENT_USER();
    DECLARE v_precio_anterior BIGINT;
    DECLARE v_precio_nuevo BIGINT;

    IF OLD.Precio_Venta <> NEW.Precio_Venta THEN
        SET v_precio_anterior = OLD.Precio_Venta;
        SET v_precio_nuevo = NEW.Precio_Venta;

        INSERT INTO auditoria_precios (id_propiedad, precio_anterior, precio_nuevo, fecha_cambio, usuario)
        VALUES (OLD.ID_PROPIEDAD, v_precio_anterior, v_precio_nuevo, NOW(), v_usuario);
    END IF;

    IF OLD.Precio_Arriendo <> NEW.Precio_Arriendo THEN
        SET v_precio_anterior = OLD.Precio_Arriendo;
        SET v_precio_nuevo = NEW.Precio_Arriendo;

        INSERT INTO auditoria_precios (id_propiedad, precio_anterior, precio_nuevo, fecha_cambio, usuario)
        VALUES (OLD.ID_PROPIEDAD, v_precio_anterior, v_precio_nuevo, NOW(), v_usuario);
    END IF;
END$$


---Vista: 
---Crear una vista llamada vista_resumen_propiedades que muestre:
---nombre_propiedad.
---ciudad, estado.
---precio.
---nombre_agente
---	y si la propiedad está o no alquilada.
---Consulta final: Mostrar las 10 últimas modificaciones registradas en la tabla auditoria_precios (ORDER BY fecha_cambio DESC LIMIT 10).

CREATE OR REPLACE VIEW vista_resumen_propiedades AS
SELECT
    p.Direccion AS nombre_propiedad,
    c.Ciudad AS ciudad,
    ep.Estado AS estado,
    COALESCE(p.Precio_Venta, p.Precio_Arriendo) AS precio,
    CONCAT(pa.Primer_Nombre, ' ', pa.Primer_Apellido) AS nombre_agente,
    CASE WHEN p.ID_ESTADO = 2 THEN 'Sí' ELSE 'No' END AS alquilada
FROM PROPIEDAD p
INNER JOIN BARRIO b ON p.ID_BARRIO = b.ID_BARRIO
INNER JOIN CIUDAD c ON b.ID_CIUDAD = c.ID_CIUDAD
INNER JOIN ESTADO_PROPIEDAD ep ON p.ID_ESTADO = ep.ID_ESTADO
LEFT JOIN CONTRATO co ON p.ID_PROPIEDAD = co.ID_PROPIEDAD AND co.ID_ESTADO_CON = 1
LEFT JOIN AGENTE a ON co.ID_AGENTE = a.ID_AGENTE
LEFT JOIN PERSONA pa ON a.ID_PERSONA = pa.ID_PERSONA
WHERE p.Activo = 1;

SELECT * FROM vista_resumen_propiedades;

SELECT
    id_auditoria,
    id_propiedad,
    precio_anterior,
    precio_nuevo,
    fecha_cambio,
    usuario
FROM auditoria_precios
ORDER BY fecha_cambio DESC LIMIT 10;

---Trigger 2: Crear un trigger que evite eliminar una propiedad si está asociada a un contrato activo, mostrando un mensaje de error personalizado.

DROP TRIGGER IF EXISTS trg_prevenir_eliminacion_propiedad$$

DELIMITER $$
CREATE TRIGGER trg_prevenir_eliminacion_propiedad
BEFORE DELETE ON PROPIEDAD
FOR EACH ROW
BEGIN
    DECLARE v_contratos_activos INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_contratos_activos
    FROM CONTRATO
    WHERE ID_PROPIEDAD = OLD.ID_PROPIEDAD
      AND ID_ESTADO_CON = 1;

    IF v_contratos_activos > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ERROR: No se puede eliminar la propiedad porque tiene un contrato activo asociado';
    END IF;
END$$

DELIMITER ;



--Transacción: Simular un proceso de arriendo con transacciones (START TRANSACTION, COMMIT, ROLLBACK), donde se actualiza el estado de la propiedad y se registra el contrato.


DROP PROCEDURE IF EXISTS sp_proceso_arriendo$$

CREATE PROCEDURE sp_proceso_arriendo(
    IN p_id_propiedad INT,
    IN p_id_cliente INT,
    IN p_id_agente INT,
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE,
    IN p_valor_mensual BIGINT,
    OUT p_resultado VARCHAR(200)
)
BEGIN
    DECLARE v_error BOOLEAN DEFAULT FALSE;
    DECLARE v_id_contrato INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET v_error = TRUE;
        ROLLBACK;
        SET p_resultado = 'ERROR: Transacción revertida - No se completó el proceso de arriendo';
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM PROPIEDAD WHERE ID_PROPIEDAD = p_id_propiedad AND ID_ESTADO = 1 AND Activo = 1) THEN
        SET v_error = TRUE;
        ROLLBACK;
        SET p_resultado = 'ERROR: La propiedad no existe o no está disponible para arriendo';
    ELSE
        UPDATE PROPIEDAD SET ID_ESTADO = 2 WHERE ID_PROPIEDAD = p_id_propiedad;

        INSERT INTO CONTRATO (ID_TIPO_CONTRATO, ID_PROPIEDAD, ID_CLIENTE, ID_AGENTE, Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total, ID_ESTADO_CON)
        VALUES (1, p_id_propiedad, p_id_cliente, p_id_agente, p_fecha_inicio, p_fecha_fin, p_valor_mensual, p_valor_mensual * 12, 1);

        SET v_id_contrato = LAST_INSERT_ID();

        IF NOT v_error THEN
            COMMIT;
            SET p_resultado = CONCAT('OK: Proceso de arriendo completado exitosamente. Contrato ID: ', v_id_contrato);
        END IF;
    END IF;
END$$

DELIMITER ;
