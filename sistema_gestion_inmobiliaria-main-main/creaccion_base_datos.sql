

DROP DATABASE IF EXISTS proyecto_inmobiliaria;
CREATE DATABASE proyecto_inmobiliaria
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE proyecto_inmobiliaria;


-- =============================================================
--  BLOQUE 1 — CATÁLOGOS DE UBICACIÓN
-- =============================================================

CREATE TABLE PAIS (
    ID_PAIS INT          NOT NULL AUTO_INCREMENT,
    Pais    VARCHAR(100) NOT NULL,
    CONSTRAINT PK_PAIS PRIMARY KEY (ID_PAIS)
) ENGINE=InnoDB;

CREATE TABLE DEPARTAMENTO (
    ID_DEPARTAMENTO INT          NOT NULL AUTO_INCREMENT,
    Departamento    VARCHAR(100) NOT NULL,
    ID_PAIS         INT          NOT NULL,
    CONSTRAINT PK_DEPARTAMENTO        PRIMARY KEY (ID_DEPARTAMENTO),
    CONSTRAINT FK_DEPARTAMENTO_PAIS   FOREIGN KEY (ID_PAIS)
        REFERENCES PAIS(ID_PAIS)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE CIUDAD (
    ID_CIUDAD       INT          NOT NULL AUTO_INCREMENT,
    Ciudad          VARCHAR(100) NOT NULL,
    ID_DEPARTAMENTO INT          NOT NULL,
    CONSTRAINT PK_CIUDAD              PRIMARY KEY (ID_CIUDAD),
    CONSTRAINT FK_CIUDAD_DEPARTAMENTO FOREIGN KEY (ID_DEPARTAMENTO)
        REFERENCES DEPARTAMENTO(ID_DEPARTAMENTO)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE BARRIO (
    ID_BARRIO     INT          NOT NULL AUTO_INCREMENT,
    Barrio_Vereda VARCHAR(100) NOT NULL,
    Estrato       TINYINT,
    ID_CIUDAD     INT          NOT NULL,
    CONSTRAINT PK_BARRIO        PRIMARY KEY (ID_BARRIO),
    CONSTRAINT FK_BARRIO_CIUDAD FOREIGN KEY (ID_CIUDAD)
        REFERENCES CIUDAD(ID_CIUDAD)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 2 — CATÁLOGOS DE TIPOS Y ESTADOS
-- =============================================================

CREATE TABLE TIPO_PROPIEDAD (
    ID_TIPO        INT         NOT NULL AUTO_INCREMENT,
    Tipo_Propiedad VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TIPO_PROPIEDAD PRIMARY KEY (ID_TIPO)
) ENGINE=InnoDB;

CREATE TABLE TIPO_CONTRATO (
    ID_TIPO_CONTRATO INT         NOT NULL AUTO_INCREMENT,
    Tipo_Contrato    VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TIPO_CONTRATO PRIMARY KEY (ID_TIPO_CONTRATO)
) ENGINE=InnoDB;

CREATE TABLE TIPO_DOCUMENTO (
    ID_TIPO_DOC    INT         NOT NULL AUTO_INCREMENT,
    Tipo_Documento VARCHAR(50) NOT NULL,
    CONSTRAINT PK_TIPO_DOCUMENTO PRIMARY KEY (ID_TIPO_DOC)
) ENGINE=InnoDB;

CREATE TABLE ESTADO_PROPIEDAD (
    ID_ESTADO INT         NOT NULL AUTO_INCREMENT,
    Estado    VARCHAR(50) NOT NULL,
    CONSTRAINT PK_ESTADO_PROPIEDAD PRIMARY KEY (ID_ESTADO)
) ENGINE=InnoDB;

CREATE TABLE ESTADO_CONTRATO (
    ID_ESTADO_CON   INT         NOT NULL AUTO_INCREMENT,
    Estado_Contrato VARCHAR(50) NOT NULL,
    CONSTRAINT PK_ESTADO_CONTRATO PRIMARY KEY (ID_ESTADO_CON)
) ENGINE=InnoDB;

CREATE TABLE ESTADO_CUOTA (
    ID_ESTADO_CUO INT         NOT NULL AUTO_INCREMENT,
    Estado_Cuota  VARCHAR(50) NOT NULL,
    CONSTRAINT PK_ESTADO_CUOTA PRIMARY KEY (ID_ESTADO_CUO)
) ENGINE=InnoDB;

CREATE TABLE MEDIO_PAGO (
    ID_MEDIO   INT         NOT NULL AUTO_INCREMENT,
    Medio_Pago VARCHAR(50) NOT NULL,
    CONSTRAINT PK_MEDIO_PAGO PRIMARY KEY (ID_MEDIO)
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 3 — PERSONA Y ROLES
-- =============================================================

CREATE TABLE PERSONA (
    ID_PERSONA       INT          NOT NULL AUTO_INCREMENT,
    ID_TIPO_DOC      INT          NOT NULL,
    Num_Documento    VARCHAR(20)  NOT NULL,
    Primer_Nombre    VARCHAR(80)  NOT NULL,
    Segundo_Nombre   VARCHAR(80),
    Primer_Apellido  VARCHAR(80),
    Segundo_Apellido VARCHAR(80),
    Email            VARCHAR(120),
    Telefono         VARCHAR(20),
    Fecha_Nacimiento DATE,
    Activo           TINYINT      NOT NULL DEFAULT 1,
    CONSTRAINT PK_PERSONA         PRIMARY KEY (ID_PERSONA),
    CONSTRAINT FK_PERSONA_TIPODOC FOREIGN KEY (ID_TIPO_DOC)
        REFERENCES TIPO_DOCUMENTO(ID_TIPO_DOC)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE ADMINISTRADOR (
    ID_ADMIN          INT          NOT NULL AUTO_INCREMENT,
    ID_PERSONA        INT          NOT NULL,
    Email_Corporativo VARCHAR(120),
    Fecha_Ingreso     DATE,
    Activo            TINYINT      NOT NULL DEFAULT 1,
    CONSTRAINT PK_ADMINISTRADOR         PRIMARY KEY (ID_ADMIN),
    CONSTRAINT FK_ADMINISTRADOR_PERSONA FOREIGN KEY (ID_PERSONA)
        REFERENCES PERSONA(ID_PERSONA)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE CONTADOR (
    ID_CONTADOR       INT          NOT NULL AUTO_INCREMENT,
    ID_PERSONA        INT          NOT NULL,
    Email_Corporativo VARCHAR(120),
    Fecha_Ingreso     DATE,
    Activo            TINYINT      NOT NULL DEFAULT 1,
    CONSTRAINT PK_CONTADOR         PRIMARY KEY (ID_CONTADOR),
    CONSTRAINT FK_CONTADOR_PERSONA FOREIGN KEY (ID_PERSONA)
        REFERENCES PERSONA(ID_PERSONA)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE AGENTE (
    ID_AGENTE         INT          NOT NULL AUTO_INCREMENT,
    ID_PERSONA        INT          NOT NULL,
    Email_Corporativo VARCHAR(120),
    Fecha_Ingreso     DATE,
    CONSTRAINT PK_AGENTE         PRIMARY KEY (ID_AGENTE),
    CONSTRAINT FK_AGENTE_PERSONA FOREIGN KEY (ID_PERSONA)
        REFERENCES PERSONA(ID_PERSONA)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE CLIENTE (
    ID_CLIENTE           INT          NOT NULL AUTO_INCREMENT,
    ID_PERSONA           INT          NOT NULL,
    ID_CIUDAD_RES        INT,
    Direccion_Residencia VARCHAR(200),
    CONSTRAINT PK_CLIENTE         PRIMARY KEY (ID_CLIENTE),
    CONSTRAINT FK_CLIENTE_PERSONA FOREIGN KEY (ID_PERSONA)
        REFERENCES PERSONA(ID_PERSONA)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CLIENTE_CIUDAD  FOREIGN KEY (ID_CIUDAD_RES)
        REFERENCES CIUDAD(ID_CIUDAD)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 4 — PROPIEDAD
-- =============================================================

CREATE TABLE PROPIEDAD (
    ID_PROPIEDAD      INT           NOT NULL AUTO_INCREMENT,
    ID_TIPO           INT           NOT NULL,
    ID_BARRIO         INT           NOT NULL,
    Direccion         VARCHAR(200)  NOT NULL,
    Area_m2           DECIMAL(10,2),
    Habitaciones      TINYINT,
    Banos             TINYINT,
    Garajes           TINYINT,
    Piso              TINYINT,
    Anio_Construccion SMALLINT,
    Precio_Venta      BIGINT,
    Precio_Arriendo   BIGINT,
    ID_ESTADO         INT           NOT NULL,
    Activo            TINYINT       NOT NULL DEFAULT 1,
    CONSTRAINT PK_PROPIEDAD        PRIMARY KEY (ID_PROPIEDAD),
    CONSTRAINT FK_PROPIEDAD_TIPO   FOREIGN KEY (ID_TIPO)
        REFERENCES TIPO_PROPIEDAD(ID_TIPO)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_PROPIEDAD_BARRIO FOREIGN KEY (ID_BARRIO)
        REFERENCES BARRIO(ID_BARRIO)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_PROPIEDAD_ESTADO FOREIGN KEY (ID_ESTADO)
        REFERENCES ESTADO_PROPIEDAD(ID_ESTADO)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 5 — CONTRATO
-- =============================================================

CREATE TABLE CONTRATO (
    ID_CONTRATO      INT    NOT NULL AUTO_INCREMENT,
    ID_TIPO_CONTRATO INT    NOT NULL,
    ID_PROPIEDAD     INT    NOT NULL,
    ID_CLIENTE       INT    NOT NULL,
    ID_AGENTE        INT    NOT NULL,
    Fecha_Inicio     DATE   NOT NULL,
    Fecha_Fin        DATE,
    Valor_Mensual    BIGINT,
    Valor_Total      BIGINT,
    ID_ESTADO_CON    INT    NOT NULL,
    CONSTRAINT PK_CONTRATO           PRIMARY KEY (ID_CONTRATO),
    CONSTRAINT FK_CONTRATO_TIPO      FOREIGN KEY (ID_TIPO_CONTRATO)
        REFERENCES TIPO_CONTRATO(ID_TIPO_CONTRATO)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CONTRATO_PROPIEDAD FOREIGN KEY (ID_PROPIEDAD)
        REFERENCES PROPIEDAD(ID_PROPIEDAD)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CONTRATO_CLIENTE   FOREIGN KEY (ID_CLIENTE)
        REFERENCES CLIENTE(ID_CLIENTE)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CONTRATO_AGENTE    FOREIGN KEY (ID_AGENTE)
        REFERENCES AGENTE(ID_AGENTE)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CONTRATO_ESTADO    FOREIGN KEY (ID_ESTADO_CON)
        REFERENCES ESTADO_CONTRATO(ID_ESTADO_CON)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 6 — TABLAS TRANSACCIONALES
-- =============================================================

CREATE TABLE CUOTA_ARRIENDO (
    ID_CUOTA          INT    NOT NULL AUTO_INCREMENT,
    ID_CONTRATO       INT    NOT NULL,
    Fecha_Vencimiento DATE   NOT NULL,
    Valor_Cuota       BIGINT NOT NULL,
    ID_ESTADO_CUO     INT    NOT NULL,
    Fecha_Pago_Real   DATE,
    CONSTRAINT PK_CUOTA_ARRIENDO PRIMARY KEY (ID_CUOTA),
    CONSTRAINT FK_CUOTA_CONTRATO FOREIGN KEY (ID_CONTRATO)
        REFERENCES CONTRATO(ID_CONTRATO)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_CUOTA_ESTADO   FOREIGN KEY (ID_ESTADO_CUO)
        REFERENCES ESTADO_CUOTA(ID_ESTADO_CUO)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE PAGO (
    ID_PAGO       INT          NOT NULL AUTO_INCREMENT,
    ID_CONTRATO   INT          NOT NULL,
    ID_CUOTA      INT,
    Fecha_Pago    DATE         NOT NULL,
    Valor_Pagado  BIGINT       NOT NULL,
    ID_MEDIO      INT          NOT NULL,
    Referencia    VARCHAR(100),
    Observaciones VARCHAR(300),
    CONSTRAINT PK_PAGO          PRIMARY KEY (ID_PAGO),
    CONSTRAINT FK_PAGO_CONTRATO FOREIGN KEY (ID_CONTRATO)
        REFERENCES CONTRATO(ID_CONTRATO)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_PAGO_CUOTA    FOREIGN KEY (ID_CUOTA)
        REFERENCES CUOTA_ARRIENDO(ID_CUOTA)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_PAGO_MEDIO    FOREIGN KEY (ID_MEDIO)
        REFERENCES MEDIO_PAGO(ID_MEDIO)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;



-- =============================================================
--  BLOQUE 6B — REPORTE DE PAGOS PENDIENTES
-- =============================================================

CREATE TABLE REPORTE_PAGOS (
    ID_REPORTE        INT          NOT NULL AUTO_INCREMENT,
    Periodo           VARCHAR(7)   NOT NULL,
    ID_CONTRATO       INT          NOT NULL,
    Nombre_Cliente    VARCHAR(200) NOT NULL,
    Direccion         VARCHAR(200) NOT NULL,
    Cuotas_Pendientes INT          NOT NULL DEFAULT 0,
    Deuda_Total       BIGINT       NOT NULL DEFAULT 0,
    Fecha_Reporte     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_REPORTE_PAGOS PRIMARY KEY (ID_REPORTE)
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 7 — AUDITORÍA (del modelo Excel)
-- =============================================================

CREATE TABLE OPERACIONES (
    ID_TIPO_OP     INT          NOT NULL AUTO_INCREMENT,
    Tipo_Operacion VARCHAR(50)  NOT NULL,
    Descripcion    VARCHAR(200),
    CONSTRAINT PK_OPERACIONES PRIMARY KEY (ID_TIPO_OP)
) ENGINE=InnoDB;

CREATE TABLE HISTORIAL_CAMBIOS (
    ID_HISTORIAL   INT          NOT NULL AUTO_INCREMENT,
    Fecha_Cambio   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Nombre_Tabla   VARCHAR(80)  NOT NULL,
    ID_TIPO_OP     INT          NOT NULL,
    Campo_Afectado VARCHAR(80),
    Valor_Anterior TEXT,
    Valor_Nuevo    TEXT,
    ID_USUARIO     INT          COMMENT 'Sin FK — auditoría genérica',
    Observaciones  VARCHAR(300),
    CONSTRAINT PK_HISTORIAL_CAMBIOS   PRIMARY KEY (ID_HISTORIAL),
    CONSTRAINT FK_HISTORIAL_OPERACION FOREIGN KEY (ID_TIPO_OP)
        REFERENCES OPERACIONES(ID_TIPO_OP)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;


-- =============================================================
--  BLOQUE 8 — LOGS DEL SISTEMA
-- =============================================================

CREATE TABLE logs_errores (
    Log_ID       INT          NOT NULL AUTO_INCREMENT,
    Fecha_Error  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Nombre_Error VARCHAR(150) NOT NULL,
    Lugar_Error  VARCHAR(200) NOT NULL,
    Detalle      TEXT,
    CONSTRAINT PK_logs_errores PRIMARY KEY (Log_ID)
) ENGINE=InnoDB;

CREATE TABLE logs_cambios (
    Log_ID        INT          NOT NULL AUTO_INCREMENT,
    Fecha_Cambio  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Nombre_Cambio VARCHAR(150) NOT NULL,
    Lugar_Cambio  VARCHAR(200) NOT NULL,
    Descripcion   TEXT,
    CONSTRAINT PK_logs_cambios PRIMARY KEY (Log_ID)
) ENGINE=InnoDB;


-- =============================================================
--  DML — BLOQUE 1: CATÁLOGOS DE UBICACIÓN
-- =============================================================

INSERT INTO PAIS (ID_PAIS, Pais) VALUES
(1, 'COLOMBIA');

INSERT INTO DEPARTAMENTO (ID_DEPARTAMENTO, Departamento, ID_PAIS) VALUES
(1, 'Santander',    1),
(2, 'Cundinamarca', 1),
(3, 'Antioquia',    1);

INSERT INTO CIUDAD (ID_CIUDAD, Ciudad, ID_DEPARTAMENTO) VALUES
(1, 'Bucaramanga', 1),
(2, 'Bogotá',      2),
(3, 'Medellín',    3);

INSERT INTO BARRIO (ID_BARRIO, Barrio_Vereda, Estrato, ID_CIUDAD) VALUES
(1, 'Cabecera del Llano', 5, 1),
(2, 'Provenza',           4, 1),
(3, 'La Castellana',      3, 2),
(4, 'El Poblado',         5, 3);


-- =============================================================
--  DML — BLOQUE 2: CATÁLOGOS DE TIPOS Y ESTADOS
-- =============================================================

INSERT INTO TIPO_PROPIEDAD (ID_TIPO, Tipo_Propiedad) VALUES
(1, 'Casa'),
(2, 'Apartamento'),
(3, 'Local Comercial');

INSERT INTO TIPO_CONTRATO (ID_TIPO_CONTRATO, Tipo_Contrato) VALUES
(1, 'Arriendo'),
(2, 'Venta');

INSERT INTO TIPO_DOCUMENTO (ID_TIPO_DOC, Tipo_Documento) VALUES
(1, 'CC'),
(2, 'CE'),
(3, 'NIT');

INSERT INTO ESTADO_PROPIEDAD (ID_ESTADO, Estado) VALUES
(1, 'Disponible'),
(2, 'Arrendada'),
(3, 'Vendida');

INSERT INTO ESTADO_CONTRATO (ID_ESTADO_CON, Estado_Contrato) VALUES
(1, 'Vigente'),
(2, 'Terminado'),
(3, 'Cancelado');

INSERT INTO ESTADO_CUOTA (ID_ESTADO_CUO, Estado_Cuota) VALUES
(1, 'Pendiente'),
(2, 'Pagada'),
(3, 'Vencida');

INSERT INTO MEDIO_PAGO (ID_MEDIO, Medio_Pago) VALUES
(1, 'Efectivo'),
(2, 'Transferencia'),
(3, 'Tarjeta');


-- =============================================================
--  DML — BLOQUE 3: PERSONA Y ROLES
-- =============================================================

INSERT INTO PERSONA (ID_PERSONA, ID_TIPO_DOC, Num_Documento, Primer_Nombre, Segundo_Nombre, Primer_Apellido, Segundo_Apellido, Email, Telefono, Fecha_Nacimiento, Activo) VALUES
(1, 1, '80123456',  'Carlos',          NULL,     'Martínez', 'García', 'c.martinez@mail.co', '3001234567', '1988-04-10', 1),
(2, 1, '52654321',  'Laura',           'Sofía',  'Gómez',    'Ríos',   'l.gomez@mail.co',    '3109876543', '1992-07-22', 1),
(3, 2, '12345678',  'Pedro',           NULL,     'Suárez',   'Mora',   'p.suarez@mail.co',   '3007654321', '1985-01-15', 1),
(4, 1, '80456789',  'Andrés',          'Felipe', 'Pérez',    'Ruiz',   'a.perez@mail.com',   '3011111111', '1990-05-20', 1),
(5, 1, '52987654',  'Mariana',         'Lucía',  'López',    'Vega',   'm.lopez@mail.com',   '3022222222', '1985-11-03', 1),
(6, 3, '900123456', 'Empresa XYZ SAS', NULL,      NULL,       NULL,    'info@xyz.co',        '6041234567',  NULL,        1),
(7, 1, '71234567',  'Ricardo',         NULL,     'Torres',   'Mora',   'r.torres@mail.com',  '3033333333', '1978-08-15', 1);

INSERT INTO ADMINISTRADOR (ID_ADMIN, ID_PERSONA, Email_Corporativo, Fecha_Ingreso, Activo) VALUES
(1, 1, 'admin1@inmo.co', '2021-01-10', 1),
(2, 2, 'admin2@inmo.co', '2022-06-01', 1);

INSERT INTO CONTADOR (ID_CONTADOR, ID_PERSONA, Email_Corporativo, Fecha_Ingreso, Activo) VALUES
(1, 3, 'contador1@inmo.co', '2020-03-15', 1),
(2, 7, 'contador2@inmo.co', '2023-01-20', 1);

INSERT INTO AGENTE (ID_AGENTE, ID_PERSONA, Email_Corporativo, Fecha_Ingreso) VALUES
(1, 1, 'c.martinez@inmo.co', '2022-01-15'),
(2, 2, 'l.gomez@inmo.co',    '2023-03-01'),
(3, 3, 'p.suarez@inmo.co',   '2021-07-10');

INSERT INTO CLIENTE (ID_CLIENTE, ID_PERSONA, ID_CIUDAD_RES, Direccion_Residencia) VALUES
(1, 4, 1, 'Cra 45 #12-30'),
(2, 5, 2, 'Cll 93 #15-40'),
(3, 6, 1, 'Cra 7 #32-18 Of.202'),
(4, 7, 3, 'Av El Poblado #12-5');


-- =============================================================
--  DML — BLOQUE 4: PROPIEDAD
-- =============================================================

INSERT INTO PROPIEDAD (ID_PROPIEDAD, ID_TIPO, ID_BARRIO, Direccion, Area_m2, Habitaciones, Banos, Garajes, Piso, Anio_Construccion, Precio_Venta, Precio_Arriendo, ID_ESTADO, Activo) VALUES
(1, 1, 1, 'Cra 35 #48-20',          120,    3, 2, 1, NULL, 2010, 450000000,    NULL, 3, 1),
(2, 2, 2, 'Cll 93 #15-40 Ap.301',    80,    2, 2, 1,    3, 2018,      NULL, 2500000, 2, 1),
(3, 3, 3, 'Av. Santander #12-10',    60, NULL, 1, 0, NULL, 2015,      NULL, 3800000, 2, 1),
(4, 2, 4, 'Cll 10 Sur #43-90',       95,    3, 2, 2,    5, 2020,      NULL, 3200000, 2, 1);


-- =============================================================
--  DML — BLOQUE 5: CONTRATO
-- =============================================================

INSERT INTO CONTRATO (ID_CONTRATO, ID_TIPO_CONTRATO, ID_PROPIEDAD, ID_CLIENTE, ID_AGENTE, Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total, ID_ESTADO_CON) VALUES
(1, 1, 2, 1, 1, '2024-01-01', '2025-01-01', 2500000,   30000000, 1),
(2, 2, 1, 2, 1, '2024-03-15',        NULL,     NULL,  450000000, 1),
(3, 1, 3, 3, 2, '2024-06-01', '2025-06-01', 3800000,   45600000, 1),
(4, 1, 4, 4, 3, '2024-09-01', '2025-09-01', 3200000,   38400000, 1);


-- =============================================================
--  DML — BLOQUE 6: CUOTAS Y PAGOS
-- =============================================================

INSERT INTO CUOTA_ARRIENDO (ID_CUOTA, ID_CONTRATO, Fecha_Vencimiento, Valor_Cuota, ID_ESTADO_CUO, Fecha_Pago_Real) VALUES
(1, 1, '2024-02-01', 2500000, 2, '2024-01-30'),
(2, 1, '2024-03-01', 2500000, 2, '2024-03-02'),
(3, 1, '2024-04-01', 2500000, 3,         NULL),
(4, 3, '2024-07-01', 3800000, 1,         NULL),
(5, 4, '2024-10-01', 3200000, 1,         NULL);

INSERT INTO PAGO (ID_PAGO, ID_CONTRATO, ID_CUOTA, Fecha_Pago, Valor_Pagado, ID_MEDIO, Referencia, Observaciones) VALUES
(1, 1,    1, '2024-01-30',   2500000, 2, 'TXN-001',    NULL),
(2, 1,    2, '2024-03-02',   2500000, 2, 'TRF-442',    NULL),
(3, 2, NULL, '2024-03-20', 450000000, 2, 'TXN-VTA-01', 'Pago total venta'),
(4, 3, NULL, '2024-06-05',   3800000, 2, 'TRF-990',    NULL),
(5, 4, NULL, '2024-09-10',   3200000, 2, 'TRF-1210',   NULL);


-- =============================================================
--  DML — BLOQUE 7: AUDITORÍA
-- =============================================================

INSERT INTO OPERACIONES (ID_TIPO_OP, Tipo_Operacion, Descripcion) VALUES
(1, 'INSERT',  'Registro nuevo creado'),
(2, 'UPDATE',  'Campo(s) modificados'),
(3, 'DELETE',  'Registro eliminado'),
(4, 'RESTORE', 'Registro restaurado');