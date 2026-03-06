

USE proyecto_inmobiliaria;


-- =============================================================
--  .BLOQUE 1 — ELIMINAR USUARIOS SI YA EXISTEN
--  Evita error al re-ejecutar el script
-- =============================================================

DROP USER IF EXISTS 'usr_administrador'@'localhost';
DROP USER IF EXISTS 'usr_agente'@'localhost';
DROP USER IF EXISTS 'usr_contador'@'localhost';


-- =============================================================
--  BLOQUE 2 — CREAR USUARIOS
-- =============================================================

-- ------------------------------------------------------------
-- Administrador
-- Tiene control total sobre la base de datos.
-- ------------------------------------------------------------
CREATE USER 'usr_administrador'@'localhost'
    IDENTIFIED BY 'Admin@Inmo2024!';

-- ------------------------------------------------------------
-- Agente Inmobiliario
-- Gestiona el día a día: propiedades, contratos, clientes,
-- cuotas y pagos.
-- ------------------------------------------------------------
CREATE USER 'usr_agente'@'localhost'
    IDENTIFIED BY 'Agente@Inmo2024!';

-- ------------------------------------------------------------
-- Contador
-- Solo consulta información financiera — no puede modificar.
-- ------------------------------------------------------------
CREATE USER 'usr_contador'@'localhost'
    IDENTIFIED BY 'Contador@Inmo2024!';


-- =============================================================
--  BLOQUE 3 — PRIVILEGIOS: ADMINISTRADOR
--  Acceso total a toda la base de datos.
--  Puede crear usuarios, dar permisos y gestionar el sistema.
-- =============================================================

GRANT ALL PRIVILEGES
    ON proyecto_inmobiliaria.*
    TO 'usr_administrador'@'localhost'
    WITH GRANT OPTION;


-- =============================================================
--  BLOQUE 4 — PRIVILEGIOS: AGENTE INMOBILIARIO
--
--  Puede:
--    SELECT, INSERT, UPDATE en tablas operativas del negocio
--
--  NO puede:
--    - Modificar catálogos base (PAIS, DEPARTAMENTO, CIUDAD,
--      BARRIO, TIPO_*, ESTADO_*, MEDIO_PAGO)
--    - Ver ni modificar tablas de auditoría (HISTORIAL_CAMBIOS,
--      OPERACIONES, logs_errores, logs_cambios)
--    - Eliminar registros (DELETE)
--    - Ver datos de ADMINISTRADOR ni CONTADOR
-- =============================================================

-- Tabla PERSONA — puede registrar nuevos clientes y agentes
GRANT SELECT, INSERT, UPDATE
    ON proyecto_inmobiliaria.PERSONA
    TO 'usr_agente'@'localhost';

-- Tabla CLIENTE — puede registrar y actualizar clientes
GRANT SELECT, INSERT, UPDATE
    ON proyecto_inmobiliaria.CLIENTE
    TO 'usr_agente'@'localhost';

-- Tabla AGENTE — puede consultar otros agentes
GRANT SELECT
    ON proyecto_inmobiliaria.AGENTE
    TO 'usr_agente'@'localhost';

-- Tabla PROPIEDAD — gestión completa de propiedades
GRANT SELECT, INSERT, UPDATE
    ON proyecto_inmobiliaria.PROPIEDAD
    TO 'usr_agente'@'localhost';

-- Tabla CONTRATO — puede crear y actualizar contratos
GRANT SELECT, INSERT, UPDATE
    ON proyecto_inmobiliaria.CONTRATO
    TO 'usr_agente'@'localhost';

-- Tabla CUOTA_ARRIENDO — puede registrar y actualizar cuotas
GRANT SELECT, INSERT, UPDATE
    ON proyecto_inmobiliaria.CUOTA_ARRIENDO
    TO 'usr_agente'@'localhost';

-- Tabla PAGO — puede registrar pagos
GRANT SELECT, INSERT
    ON proyecto_inmobiliaria.PAGO
    TO 'usr_agente'@'localhost';

-- Catálogos de solo lectura — necesita consultarlos
GRANT SELECT ON proyecto_inmobiliaria.PAIS             TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.DEPARTAMENTO     TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.CIUDAD           TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.BARRIO           TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.TIPO_PROPIEDAD   TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.TIPO_CONTRATO    TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.TIPO_DOCUMENTO   TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.ESTADO_PROPIEDAD TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.ESTADO_CONTRATO  TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.ESTADO_CUOTA     TO 'usr_agente'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.MEDIO_PAGO       TO 'usr_agente'@'localhost';

-- Funciones — puede ejecutar las UDFs del sistema
GRANT EXECUTE ON FUNCTION proyecto_inmobiliaria.fn_calcular_comision
    TO 'usr_agente'@'localhost';
GRANT EXECUTE ON FUNCTION proyecto_inmobiliaria.fn_deuda_pendiente
    TO 'usr_agente'@'localhost';
GRANT EXECUTE ON FUNCTION proyecto_inmobiliaria.fn_propiedades_disponibles
    TO 'usr_agente'@'localhost';


-- =============================================================
--  BLOQUE 5 — PRIVILEGIOS: CONTADOR
--
--  Puede:
--    SELECT en tablas financieras y contratos
--    Ejecutar funciones de cálculo
--
--  NO puede:
--    - INSERT ni UPDATE en ninguna tabla
--    - Ver datos personales sensibles (PERSONA completa)
--    - Ver tablas de auditoría interna
--    - Modificar nada del sistema
-- =============================================================

-- Contratos — solo consulta
GRANT SELECT
    ON proyecto_inmobiliaria.CONTRATO
    TO 'usr_contador'@'localhost';

-- Pagos — lectura completa para informes financieros
GRANT SELECT
    ON proyecto_inmobiliaria.PAGO
    TO 'usr_contador'@'localhost';

-- Cuotas de arriendo — para calcular deudas y estados
GRANT SELECT
    ON proyecto_inmobiliaria.CUOTA_ARRIENDO
    TO 'usr_contador'@'localhost';

-- Propiedades — solo consulta para cruzar con contratos
GRANT SELECT
    ON proyecto_inmobiliaria.PROPIEDAD
    TO 'usr_contador'@'localhost';

-- Catálogos de solo lectura — necesita los nombres
GRANT SELECT ON proyecto_inmobiliaria.TIPO_CONTRATO    TO 'usr_contador'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.TIPO_PROPIEDAD   TO 'usr_contador'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.ESTADO_CONTRATO  TO 'usr_contador'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.ESTADO_CUOTA     TO 'usr_contador'@'localhost';
GRANT SELECT ON proyecto_inmobiliaria.MEDIO_PAGO       TO 'usr_contador'@'localhost';

-- Agentes — solo para identificar quién firmó el contrato
GRANT SELECT
    ON proyecto_inmobiliaria.AGENTE
    TO 'usr_contador'@'localhost';

-- Funciones financieras — puede calcular comisiones y deudas
GRANT EXECUTE ON FUNCTION proyecto_inmobiliaria.fn_calcular_comision
    TO 'usr_contador'@'localhost';
GRANT EXECUTE ON FUNCTION proyecto_inmobiliaria.fn_deuda_pendiente
    TO 'usr_contador'@'localhost';


-- =============================================================
--  BLOQUE 6 — APLICAR CAMBIOS
-- =============================================================

FLUSH PRIVILEGES;


-- =============================================================
--  BLOQUE 7 — VERIFICACIÓN
-- =============================================================

-- Ver todos los usuarios creados
SELECT User, Host
FROM   mysql.user
WHERE  User IN ('usr_administrador', 'usr_agente', 'usr_contador');

-- Ver privilegios del administrador
SHOW GRANTS FOR 'usr_administrador'@'localhost';

-- Ver privilegios del agente
SHOW GRANTS FOR 'usr_agente'@'localhost';

-- Ver privilegios del contador
SHOW GRANTS FOR 'usr_contador'@'localhost';


