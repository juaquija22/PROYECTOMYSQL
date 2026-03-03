# Documentación del Proceso de Normalización
## Sistema de Gestión Inmobiliaria — MySQL
### Modelo Entidad-Relación normalizado hasta Tercera Forma Normal (3FN)

---

## Introducción

La normalización es el proceso mediante el cual se organiza una base de datos relacional para eliminar redundancias, dependencias problemáticas y anomalías de actualización, inserción y eliminación. Este documento describe paso a paso la evolución del modelo de datos del sistema inmobiliario, desde una estructura sin normalizar hasta su forma final en 3FN, justificando cada decisión tomada con base en los datos reales del sistema.

El sistema administra: propiedades (casas, apartamentos, locales comerciales), clientes interesados en arrendar o comprar, contratos firmados, historial de pagos y cuotas, además de un registro de auditoría de cambios y errores del sistema.

> **Nota sobre nomenclatura:** En el modelo normalizado final todos los nombres de tablas y columnas usan únicamente caracteres ASCII sin tildes ni espacios (`Banos`, `Primer_Apellido`, `Num_Documento`), siguiendo las buenas prácticas de nomenclatura para bases de datos en producción. Los nombres con tildes como `Baños` se usan únicamente en la ilustración del estado sin normalizar.

---

## ETAPA 0 — Estado sin normalizar

### Descripción del problema

El punto de partida es el peor escenario posible: **todos los datos del sistema almacenados en una sola tabla**, sin ningún orden ni estructura relacional. Esta tabla concentraba en cada fila la información completa de un contrato, junto con todos los datos del cliente, el agente, la propiedad y hasta tres cuotas de pago:

```
TABLA_UNICA(
  ID_CONTRATO, Tipo_Contrato, Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total,
  Nombre_Cliente, Doc_Cliente, Email_Cliente, Tel_Cliente, Dir_Cliente,
  Ciudad_Cliente, Depto_Cliente,
  Nombre_Agente, Doc_Agente, Email_Agente, Cargo_Agente,
  Direccion_Propiedad, Tipo_Propiedad, Area, Habitaciones, Baños,
  Garajes, Precio, Estrato, Barrio, Ciudad_Prop, Depto_Prop,
  Cuota1_Fecha, Cuota1_Valor, Cuota1_Estado,
  Cuota2_Fecha, Cuota2_Valor, Cuota2_Estado,
  Cuota3_Fecha, Cuota3_Valor, Cuota3_Estado
)
```

### Problemas identificados

**1. Grupos repetitivos:** Las cuotas de arriendo (`Cuota1_Fecha`, `Cuota1_Valor`, `Cuota1_Estado`, `Cuota2_Fecha`…) se repiten como columnas en lugar de filas. Si un contrato tiene 12 cuotas mensuales, se necesitarían 36 columnas adicionales, y si tuviera 24, se tendría que alterar la estructura de toda la tabla.

**2. Datos mezclados:** Información de naturaleza completamente distinta (cliente, agente, propiedad, contrato y pagos) convive en la misma tabla, sin separación lógica ni física.

**3. Redundancia masiva:** Si el cliente Carlos Martínez (CC 80123456) tiene 5 contratos distintos en la inmobiliaria, sus datos personales (`Nombre_Cliente`, `Email_Cliente`, `Tel_Cliente`, `Dir_Cliente`) se repiten exactamente en las 5 filas.

**4. Anomalías de actualización:** Si Carlos cambia su número de teléfono, hay que hacer `UPDATE` en las 5 filas donde aparece. Si se actualiza solo una, la base de datos queda con datos contradictorios: el mismo cliente con dos teléfonos distintos.

**5. Anomalías de inserción:** No es posible registrar un cliente nuevo sin asociarlo a un contrato, porque la PK es `ID_CONTRATO`. Un cliente que apenas está siendo atendido no puede existir en el sistema.

**6. Anomalías de eliminación:** Si se elimina el único contrato de un cliente, se pierde toda su información personal junto con él.

**7. Valores nulos masivos:** Un contrato de **venta** no tiene cuotas mensuales. Las columnas `Cuota1_Fecha`, `Cuota1_Valor`, `Cuota2_Fecha`… quedan completamente vacías para esas filas, representando espacio desperdiciado y confusión semántica.

---

## ETAPA 1 — Primera Forma Normal (1FN)

### Regla teórica

> Una tabla está en 1FN si: (1) todos los atributos contienen valores atómicos (indivisibles), (2) no existen grupos repetitivos de columnas, y (3) cada fila es única e identificable mediante una clave primaria.

### Qué se detectó como violación

La tabla sin normalizar violaba la 1FN en dos frentes simultáneos:

- **Grupos repetitivos:** `Cuota1_Fecha`, `Cuota2_Fecha`, `Cuota3_Fecha` son el mismo tipo de dato (fecha de vencimiento de una cuota) repetido como columnas distintas.
- **Valores no atómicos:** El campo `Nombre_Cliente` almacenaba el nombre completo como una cadena única (`"Carlos Martínez García"`), lo cual no es atómico: mezcla nombre y apellidos en un solo valor, impidiendo filtrar por apellido o hacer búsquedas por primer nombre independientemente.

### Cambios aplicados para cumplir 1FN

**1. Eliminación de grupos repetitivos — creación de `CUOTA_ARRIENDO`:**

En lugar de tener `Cuota1_Fecha`, `Cuota2_Fecha`, `Cuota3_Fecha` como columnas, cada cuota pasó a ser una **fila independiente** en una nueva tabla:

```
CUOTA_ARRIENDO(
  ID_CUOTA          → clave primaria propia
  ID_CONTRATO       → FK que la vincula al contrato
  Fecha_Vencimiento
  Valor_Cuota
  Estado_Cuota
)
```

Esto permite que un contrato tenga 1, 12, 24 o cualquier número de cuotas sin modificar la estructura de la tabla. Por ejemplo, en los datos reales del sistema:

| ID_CUOTA | ID_CONTRATO | Fecha_Vencimiento | Valor_Cuota | Estado |
|---|---|---|---|---|
| 1 | 1 | 2024-02-01 | 2.500.000 | Pagada |
| 2 | 1 | 2024-03-01 | 2.500.000 | Pagada |
| 3 | 1 | 2024-04-01 | 2.500.000 | Vencida |
| 4 | 3 | 2024-07-01 | 3.800.000 | Pendiente |
| 5 | 4 | 2024-10-01 | 3.200.000 | Pendiente |

**2. Atomización del nombre de persona:**

El campo `Nombre_Cliente` se descompuso en cuatro atributos atómicos independientes:

```
Primer_Nombre, Segundo_Nombre, Primer_Apellido, Segundo_Apellido
```

Esto se evidencia en los datos reales de la tabla `PERSONA`:

| ID | Primer_Nombre | Segundo_Nombre | Primer_Apellido | Segundo_Apellido |
|---|---|---|---|---|
| 1 | Carlos | — | Martínez | García |
| 2 | Laura | Sofía | Gómez | Ríos |
| 4 | Andrés | Felipe | Pérez | Ruiz |

La atomización permite buscar por apellido paterno, ordenar por primer nombre, o identificar personas con el mismo apellido sin depender de manipulación de cadenas de texto.

**3. Asignación de claves primarias simples:**

Cada tabla recibió una clave primaria de tipo `INT` con nomenclatura consistente: `ID_CONTRATO`, `ID_CUOTA`, `ID_PERSONA`, etc.

### Estructura resultante en 1FN

```
CONTRATO(ID_CONTRATO, Tipo_Contrato, Fecha_Inicio, Fecha_Fin, Valor_Mensual,
         Valor_Total, Nombre_Cliente, Doc_Cliente, Email_Cliente, Tel_Cliente,
         Dir_Cliente, Ciudad_Cliente, Nombre_Agente, Email_Agente,
         Dir_Propiedad, Tipo_Propiedad, Area, Habitaciones...)

CUOTA_ARRIENDO(ID_CUOTA, ID_CONTRATO, Fecha_Vencimiento, Valor_Cuota, Estado_Cuota)
```

### Qué queda pendiente

La tabla `CONTRATO` en 1FN ya no tiene grupos repetitivos, pero sigue conteniendo datos del cliente, del agente y de la propiedad embebidos directamente. Esto genera redundancia: si el agente Laura Gómez tiene 10 contratos, su nombre y correo se repiten 10 veces. Ese problema se resuelve en la siguiente etapa.

---

## ETAPA 2 — Segunda Forma Normal (2FN)

### Regla teórica

> Una tabla está en 2FN si está en 1FN y **no existen dependencias parciales**: cada atributo no-clave debe depender de la clave primaria **completa**, no de una parte de ella.

### Qué se detectó como violación

En la tabla `CONTRATO` resultante de 1FN, los atributos estaban mezclados: algunos describían el contrato en sí, otros describían al cliente, otros al agente y otros a la propiedad. Las dependencias eran las siguientes:

```
ID_CONTRATO → Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total   ✔ dependen del contrato
ID_CONTRATO → Nombre_Cliente, Email_Cliente, Tel_Cliente             ✘ dependen del CLIENTE
ID_CONTRATO → Nombre_Agente, Email_Agente                           ✘ dependen del AGENTE
ID_CONTRATO → Direccion_Propiedad, Area, Habitaciones, Tipo         ✘ dependen de la PROPIEDAD
```

Los datos del cliente no tienen ninguna relación lógica con el contrato: pertenecen a la persona, existían antes del contrato y seguirán existiendo después.

### Cambios aplicados para cumplir 2FN

**1. Extracción de `CLIENTE`:**

Los atributos `Nombre_Cliente`, `Doc_Cliente`, `Email_Cliente`, `Tel_Cliente`, `Dir_Cliente`, `Ciudad_Cliente` dependen exclusivamente del cliente, no del contrato. Se extrajo la entidad `CLIENTE` con su propia PK (`ID_CLIENTE`), y en `CONTRATO` quedó solo la FK `ID_CLIENTE`.

**2. Extracción de `AGENTE`:**

`Nombre_Agente`, `Email_Agente`, `Cargo_Agente` dependen del agente. Se extrajo `AGENTE` con `ID_AGENTE`.

**3. Extracción de `PROPIEDAD`:**

`Direccion_Propiedad`, `Tipo_Propiedad`, `Area`, `Habitaciones`, `Baños`, `Garajes`, `Precio`, `Estrato`, `Barrio` describen el inmueble, no el contrato. Se extrajo `PROPIEDAD` con `ID_PROPIEDAD`.

Con esto, la tabla `CONTRATO` quedó limpia, conteniendo **solo** los atributos propios del acuerdo contractual más las FK de las entidades participantes:

```
CONTRATO(
  ID_CONTRATO, ID_TIPO_CONTRATO, ID_PROPIEDAD, ID_CLIENTE,
  ID_AGENTE, Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total, Estado
)
```

**4. Extracción de `PERSONA`:**

Se identificó que `CLIENTE` y `AGENTE` (y posteriormente `ADMINISTRADOR` y `CONTADOR`) comparten un núcleo de datos personales comunes: número de documento, nombres, apellidos, email personal, teléfono, fecha de nacimiento. En lugar de repetir todos esos campos en cada tabla de rol, se centralizaron en la entidad base `PERSONA`:

```
PERSONA(
  ID_PERSONA, ID_TIPO_DOC, Num_Documento,
  Primer_Nombre, Segundo_Nombre, Primer_Apellido, Segundo_Apellido,
  Email, Telefono, Fecha_Nacimiento, Activo
)
```

Cada tabla de rol hereda de `PERSONA` mediante `ID_PERSONA` (FK) y agrega solo los atributos propios de ese rol.

### Estructura resultante en 2FN

```
CONTRATO     (ID_CONTRATO, ID_TIPO_CONTRATO, ID_PROPIEDAD, ID_CLIENTE,
               ID_AGENTE, Fecha_Inicio, Fecha_Fin, Valor_Mensual, Valor_Total, Estado)

CLIENTE      (ID_CLIENTE, ID_PERSONA, Direccion, Ciudad_Nombre, Depto_Nombre)
                                                  ↑ aún como texto → pendiente 3FN

AGENTE       (ID_AGENTE, ID_PERSONA, Email_Corporativo, Fecha_Ingreso)

PROPIEDAD    (ID_PROPIEDAD, ID_TIPO, Direccion, Barrio_Nombre, Ciudad_Nombre,
               Area, Habitaciones, Baños, Garajes, Precio, Estado)
                                     ↑ aún como texto → pendiente 3FN

PERSONA      (ID_PERSONA, Tipo_Doc, Num_Doc, Primer_Nombre, ..., Email, Telefono)

CUOTA_ARRIENDO (ID_CUOTA, ID_CONTRATO, Fecha_Vencimiento, Valor_Cuota, Estado_Cuota)
```

### Qué queda pendiente

En `CLIENTE` y `PROPIEDAD` todavía hay campos como `Ciudad_Nombre` y `Depto_Nombre` almacenados como texto. Estos generan **dependencias transitivas**: el nombre del departamento depende del nombre de la ciudad, y ambos dependen de un código de ciudad, no de la PK del cliente ni de la PK de la propiedad. Ese es el problema central que resuelve la 3FN.

---

## ETAPA 3 — Tercera Forma Normal (3FN) ✔ Estado actual del modelo

### Regla teórica

> Una tabla está en 3FN si está en 2FN y **no existen dependencias transitivas**: ningún atributo no-clave puede depender de otro atributo no-clave. Todo atributo debe depender directa y exclusivamente de la clave primaria.

### Dependencias transitivas detectadas en el modelo 2FN

```
En CLIENTE:
  ID_CLIENTE → Ciudad_Nombre → Depto_Nombre → Pais_Nombre
  ↑ la ciudad y el departamento dependen entre sí (transitivo), no del cliente

En PROPIEDAD:
  ID_PROPIEDAD → Barrio_Nombre → Ciudad_Nombre → Depto_Nombre
  ↑ el barrio depende de la ciudad, no de la propiedad (transitivo)

En CONTRATO:
  ID_CONTRATO → Tipo_Contrato (texto como "Arriendo" / "Venta")
  ↑ el texto del tipo depende del código ID_TIPO_CONTRATO, no del contrato

En PROPIEDAD:
  ID_PROPIEDAD → Estado (texto como "Disponible" / "Arrendada")
  ↑ el texto del estado depende del ID_ESTADO, no de la propiedad

En PERSONA:
  ID_PERSONA → Tipo_Doc (texto como "CC" / "CE" / "NIT")
  ↑ el texto del tipo de documento depende de ID_TIPO_DOC, no de la persona
```

### Cambios aplicados para cumplir 3FN

#### A. Jerarquía geográfica: `PAIS → DEPARTAMENTO → CIUDAD → BARRIO`

En lugar de almacenar `Ciudad_Nombre` y `Depto_Nombre` como texto dentro de `CLIENTE` y `PROPIEDAD`, se crearon cuatro tablas de catálogo geográfico relacionadas en cadena:

```
PAIS         (ID_PAIS,        Pais)
DEPARTAMENTO (ID_DEPARTAMENTO, Departamento,  ID_PAIS → FK)
CIUDAD       (ID_CIUDAD,      Ciudad,         ID_DEPARTAMENTO → FK)
BARRIO       (ID_BARRIO,      Barrio_Vereda,  Estrato,  ID_CIUDAD → FK)
```

Los datos reales del sistema demuestran esta estructura:

| PAIS | | DEPARTAMENTO | | CIUDAD | | BARRIO |
|---|---|---|---|---|---|---|
| 1 = COLOMBIA | → | 1 = Santander | → | 1 = Bucaramanga | → | 1 = Cabecera del Llano (Estrato 5) |
| | | 2 = Cundinamarca | → | 2 = Bogotá | → | 2 = Provenza (Estrato 4) |
| | | 3 = Antioquia | → | 3 = Medellín | → | 3 = La Castellana (Estrato 3) |
| | | | | | → | 4 = El Poblado (Estrato 5) |

**Por qué esta decisión resuelve la 3FN:** Si `Ciudad_Nombre = "Bucaramanga"` estuviera almacenado directamente en `CLIENTE`, entonces `Depto_Nombre` dependería de `Ciudad_Nombre` (no de `ID_CLIENTE`), generando una dependencia transitiva. Con la jerarquía geográfica, cada nivel depende exclusivamente de su propia PK.

**Decisión de diseño — Estrato en BARRIO, no en PROPIEDAD:** el campo `Estrato` socioeconómico se almacena en `BARRIO` porque es una característica del barrio, no del inmueble individual. Si el estrato del barrio cambia, un solo `UPDATE` lo refleja en todas las propiedades del sector.

#### B. Tablas catálogo para todos los valores enumerados

Se identificaron siete conjuntos de valores controlados que se almacenaban como texto libre y generaban dependencias transitivas. Cada uno fue extraído como tabla catálogo independiente:

| Tabla catálogo | Valores almacenados | Tabla donde estaba antes |
|---|---|---|
| `TIPO_PROPIEDAD` | Casa, Apartamento, Local Comercial | campo texto en `PROPIEDAD` |
| `TIPO_CONTRATO` | Arriendo, Venta | campo texto en `CONTRATO` |
| `TIPO_DOCUMENTO` | CC, CE, NIT | campo texto en `PERSONA` |
| `ESTADO_PROPIEDAD` | Disponible, Arrendada, Vendida | campo texto en `PROPIEDAD` |
| `ESTADO_CONTRATO` | Vigente, Terminado, Cancelado | campo texto en `CONTRATO` |
| `ESTADO_CUOTA` | Pendiente, Pagada, Vencida | campo texto en `CUOTA_ARRIENDO` |
| `MEDIO_PAGO` | Efectivo, Transferencia, Tarjeta | campo texto en `PAGO` |

**Por qué no se usaron ENUMs de MySQL:** Aunque MySQL permite definir `ENUM('Disponible', 'Arrendada', 'Vendida')`, esta alternativa presenta dos problemas críticos: (1) agregar un nuevo estado requiere ejecutar un `ALTER TABLE` sobre la tabla principal, lo cual bloquea la tabla durante la operación en producción; (2) no es posible agregar descripciones, fechas de vigencia u otros metadatos a los valores del ENUM. Las tablas catálogo son extensibles sin modificar la estructura existente.

**Evidencia en los datos reales:** Los contratos del sistema muestran cómo funciona en práctica:

| ID_CONTRATO | ID_TIPO_CONTRATO | → tipo | ID_ESTADO_CON | → estado |
|---|---|---|---|---|
| 1 | 1 | Arriendo | 1 | Vigente |
| 2 | 2 | Venta | 1 | Vigente |
| 3 | 1 | Arriendo | 1 | Vigente |

El contrato 2 es de venta (por eso tiene `Valor_Total = 450.000.000` y `Valor_Mensual = NULL`), mientras los contratos 1, 3 y 4 son de arriendo con cuotas mensuales.

#### C. Especialización completa de la entidad `PERSONA`

En 2FN se había centralizado la información personal en `PERSONA`, pero en 3FN se completó la especialización de los cuatro roles del sistema:

```
ADMINISTRADOR (ID_ADMIN,    ID_PERSONA→FK, Email_Corporativo, Fecha_Ingreso, Activo)
CONTADOR      (ID_CONTADOR, ID_PERSONA→FK, Email_Corporativo, Fecha_Ingreso, Activo)
AGENTE        (ID_AGENTE,   ID_PERSONA→FK, Email_Corporativo, Fecha_Ingreso)
CLIENTE       (ID_CLIENTE,  ID_PERSONA→FK, ID_CIUDAD_RES→FK,  Direccion_Residencia)
```

Los datos reales ilustran esta especialización. La persona con `ID_PERSONA = 1` (Carlos Martínez, CC 80123456) es simultáneamente `ADMINISTRADOR` (admin1@inmo.co, ingresó el 2021-01-10) y `AGENTE` (c.martinez@inmo.co, ingresó el 2022-01-15). Sus datos personales se almacenan **una sola vez** en `PERSONA`, mientras cada tabla de rol registra solo los atributos propios de ese contexto.

**Por qué esta decisión es correcta bajo 3FN:** Si `Email`, `Telefono` y `Num_Documento` estuvieran en `ADMINISTRADOR`, y también en `AGENTE`, existiría una dependencia transitiva: los datos personales dependerían del ID del rol (por ejemplo `ID_AGENTE`), no directamente de la persona. Con la centralización en `PERSONA`, cada atributo personal depende única y directamente de `ID_PERSONA`.

#### D. Separación de `CUOTA_ARRIENDO` y `PAGO`

Una decisión crítica de diseño fue mantener estas dos entidades separadas, aunque estén relacionadas:

```
CUOTA_ARRIENDO (ID_CUOTA, ID_CONTRATO→FK, Fecha_Vencimiento, Valor_Cuota,
                ID_ESTADO_CUO→FK, Fecha_Pago_Real)

PAGO           (ID_PAGO, ID_CUOTA→FK, Fecha_Pago, Valor_Pagado,
                ID_MEDIO→FK, Referencia, Observaciones)
```

**La cuota** representa la **obligación**: qué se debe pagar, cuándo vence y si está pendiente, pagada o vencida. Es generada automáticamente por el contrato.

**El pago** representa la **transacción financiera real**: cuánto se pagó efectivamente, en qué fecha, por qué medio y con qué referencia bancaria.

Los datos reales confirman esta separación:

| ID_CUOTA | Vencimiento | Valor_Cuota | Estado |
|---|---|---|---|
| 3 | 2024-04-01 | 2.500.000 | **Vencida** |

| ID_PAGO | ID_CUOTA | Fecha_Pago | Valor_Pagado | Referencia |
|---|---|---|---|---|
| 3 | NULL | 2024-03-20 | 450.000.000 | TXN-VTA-01 |

La cuota 3 está **vencida y sin pago asociado**, lo que permite calcular la deuda pendiente del cliente mediante una función SQL. El pago 3 corresponde a la venta de la propiedad 1 (contrato 2, `ID_CUOTA = NULL`), con `Valor_Pagado = 450.000.000` y referencia `TXN-VTA-01`. Esto demuestra que `PAGO` también registra pagos de contratos de compraventa sin necesidad de una cuota previa.

Si los atributos de `PAGO` estuvieran dentro de `CUOTA_ARRIENDO`, todos esos campos serían `NULL` para las cuotas impagadas, y los atributos del pago (`Referencia`, `ID_MEDIO`, `Observaciones`) dependerían de la transacción, no de la cuota — dependencia transitiva.

#### E. Módulo de auditoría desacoplado

Se diseñaron cuatro tablas de trazabilidad completamente independientes del modelo de negocio, tal como aparecen en la normalización del sistema:

```
NIVEL_ERROR    (ID_NIVEL,   Nivel,         Descripcion)
               Valores: INFO, WARNING, ERROR, FATAL

OPERACIONES    (ID_TIPO_OP, Tipo_Operacion, Descripcion)
               Valores: INSERT, UPDATE, DELETE, RESTORE

LOG_ERRORES    (ID_LOG, Fecha_Error, Nivel_Error, Cod_Error, Mensaje_Error)
               → Nivel_Error hace referencia a NIVEL_ERROR

HISTORIAL_CAMBIOS (ID_HISTORIAL, Fecha_Cambio, Nombre_Tabla, ID_TIPO_OP→FK,
                   Campo_Afectado, Valor_Anterior, Valor_Nuevo,
                   ID_USUARIO*, Observaciones)
```

**Por qué esta arquitectura es correcta bajo 3FN:**

`NIVEL_ERROR` y `OPERACIONES` son tablas catálogo que eliminan dependencias transitivas que existirían si los textos `"WARNING"` o `"UPDATE"` estuvieran directamente en `LOG_ERRORES` o `HISTORIAL_CAMBIOS`:

```
En LOG_ERRORES (sin catálogo):
  ID_LOG → Nivel_Error (texto) → Descripcion_Nivel
  ↑ dependencia transitiva: Descripcion depende del nivel, no del log

En HISTORIAL_CAMBIOS (sin catálogo):
  ID_HISTORIAL → Tipo_Operacion (texto) → Descripcion_Tipo
  ↑ dependencia transitiva: Descripcion depende del tipo, no del historial
```

Al extraer `NIVEL_ERROR` y `OPERACIONES` como catálogos, cada descripción depende únicamente de su propia PK (`ID_NIVEL`, `ID_TIPO_OP`), cumpliendo 3FN.

**\* Decisión de diseño — `ID_USUARIO` sin FK en `HISTORIAL_CAMBIOS`:** este campo se mantiene sin clave foránea de forma intencional. Esto permite registrar cambios sin importar si el usuario fue un administrador, un agente o un contador, usando el mismo campo genérico. Forzar una FK a una tabla específica de rol limitaría la trazabilidad a un solo tipo de actor.

Estas tablas están diseñadas para ser alimentadas exclusivamente por **triggers**, sin que las consultas de negocio deban escribir en ellas directamente.

---

## Resultado final — Modelo en 3FN

El modelo completo en 3FN está conformado por **24 tablas** organizadas en cinco módulos:

### Módulo 1 — Catálogos de Ubicación (4 tablas)
`PAIS` → `DEPARTAMENTO` → `CIUDAD` → `BARRIO`

### Módulo 2 — Catálogos de Tipos y Estados (7 tablas)
`TIPO_PROPIEDAD`, `TIPO_CONTRATO`, `TIPO_DOCUMENTO`, `ESTADO_PROPIEDAD`, `ESTADO_CONTRATO`, `ESTADO_CUOTA`, `MEDIO_PAGO`

### Módulo 3 — Entidades de Personas y Roles (5 tablas)
`PERSONA` → especializada en `ADMINISTRADOR`, `CONTADOR`, `AGENTE`, `CLIENTE`

### Módulo 4 — Entidades Principales y Transaccionales (4 tablas)
`PROPIEDAD`, `CONTRATO`, `CUOTA_ARRIENDO`, `PAGO`

### Módulo 5 — Auditoría del Sistema (4 tablas)
`NIVEL_ERROR`, `OPERACIONES`, `LOG_ERRORES`, `HISTORIAL_CAMBIOS`

---

## Resumen comparativo — Evolución del modelo

| Etapa | Problema central resuelto | Acciones aplicadas | Pendiente |
|---|---|---|---|
| **Sin Normalizar** | Sin estructura: datos mezclados, grupos repetitivos, anomalías de actualización, inserción y eliminación | 1 tabla con 37 columnas y columnas repetidas de cuotas | Atomizar y eliminar grupos repetitivos |
| **1FN** | Grupos repetitivos (cuotas como columnas) y valores no atómicos (nombre completo en un campo) | Creación de `CUOTA_ARRIENDO` con filas individuales; atomización del nombre en 4 campos; asignación de PKs | Eliminar dependencias parciales |
| **2FN** | Dependencias parciales: datos del cliente, agente y propiedad vivían dentro de `CONTRATO` | Extracción de `CLIENTE`, `AGENTE`, `PROPIEDAD` y `PERSONA`; `CONTRATO` conserva solo FKs y atributos propios | Eliminar dependencias transitivas |
| **3FN ✔** | Dependencias transitivas: ciudad/departamento en texto, tipos y estados como texto libre, roles sin herencia | Catálogos geográficos, catálogos de tipos/estados, especialización de `PERSONA`, separación `PAGO`/`CUOTA`, módulo de auditoría desacoplado | **Modelo completo — sin redundancias ni anomalías** |

---