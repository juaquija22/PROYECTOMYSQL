## Sistema de Gestión Inmobiliaria — README General



## Índice

1. [Objetivo del proyecto](#objetivo-del-proyecto)
2. [Requisitos previos](#requisitos-previos)
3. [Instalación y ejecución rápida](#instalación-y-ejecución-rápida)
4. [Estructura de carpetas y archivos](#estructura-de-carpetas-y-archivos)
5. [Modelo de datos en 3FN — Visión general](#modelo-de-datos-en-3fn--visión-general)
6. [Principales decisiones de diseño](#principales-decisiones-de-diseño)
7. [Funciones, vistas y lógica de negocio](#funciones-vistas-y-lógica-de-negocio)
8. [Ejemplos de consultas y pruebas](#ejemplos-de-consultas-y-pruebas)
9. [Resumen final para el docente](#resumen-final-para-el-docente)

---

## Objetivo del proyecto

Una inmobiliaria de la ciudad necesita un sistema en **MySQL** para administrar:

- **Propiedades** (casas, apartamentos, locales comerciales).
- **Clientes** interesados en alquilar o comprar.
- **Contratos** firmados (de arriendo y de venta).
- **Cuotas y pagos** realizados por los clientes.
- Un **historial de cambios y errores** para fines de auditoría.

El sistema debe ser un **prototipo robusto y seguro**, que sirva como base para un sistema real de gestión inmobiliaria. Para ello, el proyecto cumple los siguientes objetivos:

- **Modelo Entidad‑Relación normalizado hasta 3FN**, con explicación breve de las decisiones de diseño.
- **Script SQL completo** para crear la base de datos, sus tablas, claves primarias y foráneas.
- **Funciones personalizadas (UDFs)** para operaciones clave:
  - Calcular la comisión de un agente en una venta.
  - Calcular la deuda pendiente en contratos de arriendo.
  - Obtener el total de propiedades disponibles por tipo.
- **Triggers de auditoría** para registrar automáticamente eventos como:
  - Cambio de estado de una propiedad (disponible, arrendada, vendida).
  - Registro de un nuevo contrato.
- **Seguridad y usuarios**: creación de roles y privilegios diferenciados (administrador, agente, contador).
- **Optimización y automatización**:
  - Consultas optimizadas mediante índices.
  - Evento programado mensual que inserta en una tabla de reportes el estado de pagos pendientes.

Además, desde el punto de vista académico, el proyecto muestra cómo se pasa de **una sola tabla desnormalizada** a un modelo **modular, sin redundancias ni anomalías**, usando 1FN, 2FN y 3FN y aprovechando triggers, vistas, funciones y eventos.

---

## Requisitos previos

- **MySQL** 8.x (recomendado) o compatible.
- Cliente de base de datos:
  - **MySQL Workbench**, DBeaver o similar, o
  - Consola de MySQL (`mysql`) instalada y accesible.
- Codificación **UTF-8** (el script ya usa `utf8mb4`).

No se requieren dependencias adicionales fuera de MySQL.

---

## Instalación y ejecución rápida

### 1. Crear la base de datos y poblarla con datos de ejemplo

- **Archivo principal**: `creaccion_base_datos.sql`

Este script:

- Elimina la BD si existe (`DROP DATABASE IF EXISTS proyecto_inmobiliaria`).
- Crea la base de datos `proyecto_inmobiliaria` con `utf8mb4`.
- Crea **todas las tablas** (catálogos, personas, propiedades, contratos, cuotas, pagos, auditoría, logs).
- Inserta **datos de prueba** coherentes para poder ejecutar consultas desde el primer momento.

**Pasos:**

1. Abrir MySQL Workbench (o la consola).
2. Conectarse al servidor MySQL.
3. Abrir el archivo `creaccion_base_datos.sql`.
4. Ejecutar todo el script.

Al finalizar, ya existe la BD `proyecto_inmobiliaria` totalmente operativa.

### 2. Crear funciones, vistas, triggers e índices

Después de crear la base, se recomienda ejecutar los siguientes scripts (en este orden sugerido):

- **Funciones** (`FUNCIONES/`):
  - `FUNCIONES/calcular_comision.sql`
  - `FUNCIONES/deuda_pendiente.sql`
  - `FUNCIONES/propiedades_disponibles.sql`

- **Vistas** (`VISTAS/`):
  - `VISTAS/propiedades_disponibles.sql`
  - `VISTAS/resumen_agentes.sql`
  - `VISTAS/contratos_vigentes.sql`
  - `VISTAS/historial_pagos.sql`
  - `VISTAS/cuotas_pendientes.sql`
  - `VISTAS/reporte_pagos_pendientes.sql`

- **Triggers** (`TRIGGERS/`):
  - `TRIGGERS/propiedad_cambio_estado.sql`
  - `TRIGGERS/registro_nuevo_contrato.sql`

- **Otros artefactos**:
  - `indices.sql` — índices adicionales para mejorar rendimiento.
  - `seguridad_y_permisos.sql` — usuarios, roles y permisos (si aplica).
  - `eventos.sql` — eventos programados para reportes automáticos (si aplica).

> **Nota**: los nombres exactos de algunos archivos pueden variar, pero la idea es que, tras ejecutar todo, queden registradas las vistas, funciones y triggers que se usan en los ejemplos de consultas de este README.

---

## Estructura de carpetas y archivos

- **Archivo raíz**
  - `creaccion_base_datos.sql`: crea toda la estructura y carga datos de ejemplo.
  - `README.MD`: este documento principal.
  - `desiciones_de_diseño.md`: documento original detallado de normalización (ahora integrado y resumido en este README).

- **Carpeta `CRUD/`**
  - Contiene scripts SQL relacionados con entidades principales (`contrato.sql`, `agente.sql`, `persona.sql`, `pago.sql`, `cuota_arriendo.sql`, `cliente.sql`, `propiedad.sql`).
  - Útiles como referencia de DDL y DML pero **no son necesarios** si ya se ejecutó `creaccion_base_datos.sql`.

- **Carpeta `FUNCIONES/`**
  - `calcular_comision.sql`: función `fn_calcular_comision`.
  - `deuda_pendiente.sql`: función `fn_deuda_pendiente`.
  - `propiedades_disponibles.sql`: función `fn_propiedades_disponibles`.

- **Carpeta `VISTAS/`**
  - Vistas de consulta como `vw_propiedades_disponibles`, `vw_resumen_agentes`, `vw_contratos_vigentes`, `vw_historial_pagos`, `vw_cuotas_pendientes`, `vw_reporte_pagos_pendientes`, etc.

- **Carpeta `TRIGGERS/`**
  - Triggers relacionados con cambio de estado de propiedades y registro de nuevos contratos.

- Otros archivos:
  - `indices.sql`, `eventos.sql`, `seguridad_y_permisos.sql`, etc.

---

## Modelo de datos en 3FN — Visión general

El modelo final está completamente normalizado hasta **Tercera Forma Normal (3FN)** y se organiza en **módulos**:

- **Módulo 1 — Catálogos de Ubicación (4 tablas)**
  - `PAIS` → `DEPARTAMENTO` → `CIUDAD` → `BARRIO`
  - Evita repetir nombres de país, departamento, ciudad y barrio en cada tabla.

- **Módulo 2 — Catálogos de Tipos y Estados (7 tablas)**
  - `TIPO_PROPIEDAD`, `TIPO_CONTRATO`, `TIPO_DOCUMENTO`,
    `ESTADO_PROPIEDAD`, `ESTADO_CONTRATO`, `ESTADO_CUOTA`, `MEDIO_PAGO`.
  - Todos los valores que antes eran texto libre pasan a ser catálogos.

- **Módulo 3 — Personas y Roles (5 tablas)**
  - `PERSONA` (núcleo común de datos personales).
  - Roles especializados: `ADMINISTRADOR`, `CONTADOR`, `AGENTE`, `CLIENTE`.

- **Módulo 4 — Entidades de Negocio (4 tablas)**
  - `PROPIEDAD`, `CONTRATO`, `CUOTA_ARRIENDO`, `PAGO`.
  - Representan propiedades, acuerdos contractuales, cuotas y pagos reales.

- **Módulo 5 — Auditoría y Logs (4 tablas)**
  - `OPERACIONES`, `HISTORIAL_CAMBIOS`, `logs_errores`, `logs_cambios`.
  - Registran errores del sistema y cambios sobre las tablas de negocio.

En total, el modelo final incluye **24 tablas** organizadas de forma coherente y sin redundancias.

---

## Principales decisiones de diseño

Esta sección resume las decisiones clave documentadas con más detalle en `desiciones_de_diseño.md`, pero integradas aquí de forma breve.

### 1. De una tabla gigante a 1FN, 2FN y 3FN

- **Estado inicial (sin normalizar)**:
  - Una sola tabla con toda la información del contrato, cliente, agente, propiedad y hasta tres cuotas (`Cuota1_`, `Cuota2_`, `Cuota3_`).
  - Problemas: **grupos repetitivos**, **datos mezclados**, **redundancia masiva**, **anomalías de actualización, inserción y eliminación**.

- **Primera Forma Normal (1FN)**:
  - Se eliminan los grupos repetitivos de cuotas creando la tabla `CUOTA_ARRIENDO` (cada cuota es una fila).
  - Se atomiza el nombre de persona en `Primer_Nombre`, `Segundo_Nombre`, `Primer_Apellido`, `Segundo_Apellido`.
  - Se definen claves primarias simples (`ID_CONTRATO`, `ID_CUOTA`, `ID_PERSONA`, etc.).

- **Segunda Forma Normal (2FN)**:
  - Se extraen las entidades `CLIENTE`, `AGENTE` y `PROPIEDAD` desde `CONTRATO`.
  - Se centralizan los datos personales en `PERSONA`, y las tablas de rol solo contienen lo específico de cada rol.

- **Tercera Forma Normal (3FN)**:
  - Se eliminan dependencias transitivas creando:
    - Catálogos geográficos (`PAIS`, `DEPARTAMENTO`, `CIUDAD`, `BARRIO`).
    - Catálogos de tipos y estados (`TIPO_*`, `ESTADO_*`, `MEDIO_PAGO`).
  - Se separan claramente **cuotas** (obligaciones) de **pagos** (transacciones reales).
  - Se agrega un **módulo de auditoría** desacoplado.

### 2. Jerarquía geográfica: `PAIS → DEPARTAMENTO → CIUDAD → BARRIO`

- `CLIENTE` y `PROPIEDAD` ya no guardan texto como `Ciudad_Nombre` o `Depto_Nombre`, sino **claves foráneas** a estas tablas.
- El **estrato** se ubica en `BARRIO`, no en `PROPIEDAD`, porque es una característica del sector, no del inmueble individual.
- Esto evita tener que repetir el nombre del departamento o país cada vez que se registra un cliente o una propiedad.

### 3. Catálogos en lugar de ENUM

- En vez de usar `ENUM` en MySQL para estados y tipos, se diseñan tablas como:
  - `TIPO_PROPIEDAD` (Casa, Apartamento, Local Comercial).
  - `TIPO_CONTRATO` (Arriendo, Venta).
  - `TIPO_DOCUMENTO` (CC, CE, NIT).
  - `ESTADO_PROPIEDAD`, `ESTADO_CONTRATO`, `ESTADO_CUOTA`, `MEDIO_PAGO`.
- Ventajas:
  - Permiten **agregar nuevos valores sin alterar la estructura** de la tabla principal.
  - Posibilitan guardar **descripciones adicionales** y metadatos de cada valor.

### 4. Entidad base `PERSONA` y roles especializados

- `PERSONA` almacena:
  - Documento, nombres, apellidos, email, teléfono, fecha de nacimiento, etc.
- Cada rol (`ADMINISTRADOR`, `CONTADOR`, `AGENTE`, `CLIENTE`) se relaciona con `PERSONA` por `ID_PERSONA` (FK).
- Esto evita duplicar datos personales cuando una misma persona cumple **varios roles** (por ejemplo, alguien que es agente y también administrador).

### 5. Separación entre `CUOTA_ARRIENDO` y `PAGO`

- `CUOTA_ARRIENDO`:
  - Representa **lo que se debe pagar**: monto, fecha de vencimiento, estado (Pendiente, Pagada, Vencida).
- `PAGO`:
  - Representa **lo que se pagó realmente**: valor pagado, fecha, medio de pago, referencia bancaria.
- Gracias a esta separación:
  - Se pueden tener cuotas vencidas sin pago.
  - También pagos asociados a **ventas** (contratos sin cuotas).

### 6. Auditoría genérica con `HISTORIAL_CAMBIOS` y `logs_*`

- `HISTORIAL_CAMBIOS` registra:
  - Qué tabla cambió, qué campo, valor anterior, valor nuevo, tipo de operación (`INSERT`, `UPDATE`, etc.).
- `OPERACIONES` y `NIVEL_ERROR` funcionan como catálogos.
- `logs_errores` y `logs_cambios` registran:
  - Errores de las funciones y ejecuciones exitosas, respectivamente.
- Decisión importante:
  - `ID_USUARIO` en `HISTORIAL_CAMBIOS` **no tiene FK** para permitir registrar acciones de cualquier tipo de usuario sin forzar la referencia a una sola tabla de rol.

---

## Funciones, vistas y lógica de negocio

### Función `fn_calcular_comision`

- Archivo: `FUNCIONES/calcular_comision.sql`
- Firma:

```sql
SELECT fn_calcular_comision(p_id_contrato);
```

- **Propósito**:
  - Calcula la **comisión del agente (5%)** sobre `Valor_Total` de un **contrato de venta** (`ID_TIPO_CONTRATO = 2`).
  - Si el contrato **no existe** o **no es de venta**, retorna `0.00` y registra el motivo en `logs_errores`.

### Función `fn_deuda_pendiente`

- Archivo: `FUNCIONES/deuda_pendiente.sql`
- Firma:

```sql
SELECT fn_deuda_pendiente(p_id_contrato);
```

- **Propósito**:
  - Calcula la **deuda pendiente** de un **contrato de arriendo** (`ID_TIPO_CONTRATO = 1`).
  - Suma todas las cuotas en estado **Pendiente (1)** o **Vencida (3)** en `CUOTA_ARRIENDO`.
  - Si el contrato **no existe** o **no es de arriendo**, retorna `0.00` y registra el motivo en `logs_errores`.

### Función `fn_propiedades_disponibles`

- Archivo: `FUNCIONES/propiedades_disponibles.sql`
- Firma:

```sql
SELECT fn_propiedades_disponibles(p_id_tipo);
```

- **Propósito**:
  - Cuenta cuántas propiedades están en estado **Disponible (ID_ESTADO = 1)** para un tipo específico:
    - `1` = Casa
    - `2` = Apartamento
    - `3` = Local Comercial
  - Registra errores (tipo de propiedad inexistente o parámetro nulo) en `logs_errores`.

### Vista `vw_propiedades_disponibles`

- Archivo: `VISTAS/propiedades_disponibles.sql`
- Muestra:
  - ID de la propiedad, tipo, dirección, barrio, estrato, ciudad, área, habitaciones, baños, garajes y precios (`Precio_Venta`, `Precio_Arriendo`) **solo para propiedades disponibles y activas**.

Consulta típica:

```sql
SELECT * FROM vw_propiedades_disponibles;
```

### Vista `vw_resumen_agentes`

- Archivo: `VISTAS/resumen_agentes.sql`
- Muestra por cada agente:
  - Nombre, correo, total de contratos gestionados.
  - Contratos de arriendo vs. de venta.
  - Valor total gestionado.
  - **Total de comisiones estimadas** (5% sobre contratos de venta).

Consulta típica:

```sql
SELECT * FROM vw_resumen_agentes;
```

### Otras vistas y componentes

- `vw_contratos_vigentes`: contratos activos por fecha y estado.
- `vw_historial_pagos`: detalle de pagos realizados.
- `vw_cuotas_pendientes`: cuotas no pagadas por contrato y cliente.
- `vw_reporte_pagos_pendientes`: resumen mensual de deuda por contrato.
- Triggers y eventos:
  - Actualizan estados automáticamente.
  - Registran cambios relevantes en las tablas de auditoría.

---

## Ejemplos de consultas y pruebas

Después de ejecutar `creaccion_base_datos.sql` y los scripts de funciones y vistas, se pueden lanzar las siguientes consultas de ejemplo en MySQL Workbench.

### 1. Ver propiedades disponibles

```sql
-- Todas las propiedades en estado "Disponible"
SELECT * FROM vw_propiedades_disponibles;
```

### 2. Resumen de agentes y comisiones

```sql
-- Resumen de gestión de cada agente
SELECT * FROM vw_resumen_agentes;
```

### 3. Calcular comisión de un contrato de venta

```sql
-- Contrato 2 es de Venta con Valor_Total = 450,000,000
SELECT fn_calcular_comision(2) AS Comision_Contrato_2;

-- Contrato de Arriendo (genera registro de error y retorna 0.00)
SELECT fn_calcular_comision(1) AS Comision_Contrato_1;
```

### 4. Calcular deuda pendiente de contratos de arriendo

```sql
-- Contrato 1: una cuota vencida
SELECT fn_deuda_pendiente(1) AS Deuda_Contrato_1;

-- Todos los contratos de arriendo con su deuda
SELECT
    c.ID_CONTRATO,
    tc.Tipo_Contrato,
    c.Valor_Total,
    fn_deuda_pendiente(c.ID_CONTRATO) AS Deuda_Pendiente
FROM   CONTRATO c
JOIN   TIPO_CONTRATO tc ON c.ID_TIPO_CONTRATO = tc.ID_TIPO_CONTRATO
WHERE  c.ID_TIPO_CONTRATO = 1;
```

### 5. Contar propiedades disponibles por tipo

```sql
-- Casas disponibles
SELECT fn_propiedades_disponibles(1) AS Casas_Disponibles;

-- Apartamentos disponibles
SELECT fn_propiedades_disponibles(2) AS Apartamentos_Disponibles;

-- Locales comerciales disponibles
SELECT fn_propiedades_disponibles(3) AS Locales_Disponibles;
```

### 6. Revisar logs de errores y cambios

```sql
-- Últimos errores registrados por las funciones
SELECT * FROM logs_errores ORDER BY Log_ID DESC LIMIT 10;

-- Últimos cambios registrados (consultas exitosas, cálculos, etc.)
SELECT * FROM logs_cambios ORDER BY Log_ID DESC LIMIT 10;
```

---

## Resumen final 

- **Instalación**: basta con ejecutar `creaccion_base_datos.sql` y luego los scripts de `FUNCIONES`, `VISTAS` y `TRIGGERS` para tener un entorno de prueba completo.
- **Modelo**: parte de una tabla completamente desnormalizada y llega a un diseño en **3FN** con 24 tablas organizadas por módulos (ubicación, catálogos, personas/roles, negocio, auditoría).
- **Decisiones de diseño**: todas las elecciones (separar cuotas/pagos, centralizar personas, usar catálogos, auditoría genérica) están justificadas desde el punto de vista teórico y soportadas por los datos de ejemplo.
- **Uso**: las funciones y vistas incluidas permiten demostrar rápidamente que el modelo soporta consultas reales de negocio (deuda pendiente, comisiones de agentes, propiedades disponibles, reportes de pagos, etc.).


- ## AUTOR
- juan pablo quijano 