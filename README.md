# Sistema Escolar — PostgreSQL + pgcrypto

PoC de cuatro tablas para una institución educativa, con datos ficticios, cifrado de campos sensibles, hash de contraseñas, roles limitados y seguridad a nivel de fila.

## Dependencias

- Docker con Docker Compose v2.
- DBeaver Community para las pruebas visuales.
- Puerto local `5432` disponible.

La imagen usa `postgres:16-alpine`. Los scripts se ejecutan automáticamente únicamente al inicializar un volumen vacío.

## Despliegue rápido

```bash
docker compose up -d --build
docker compose ps
```

No se requiere crear archivos adicionales para la demostración. Las credenciales predeterminadas son públicas y **solo deben usarse localmente**.

Para detener el servicio conservando los datos:

```bash
docker compose down
```

Para reiniciar completamente la demo (**elimina todos los datos del volumen**):

```bash
docker compose down -v
docker compose up -d --build
```

## Credenciales de demostración

| Uso | Usuario | Contraseña |
|---|---|---|
| Administrador PostgreSQL | `admin` | `Admin123!2026` |
| Director | `director` | `Director123!2026` |
| Docente | `docente` | `Docente123!2026` |
| Alumnos ficticios (verificación del hash) | No son roles de conexión | `Alumno123!2026` |

Clave simétrica demo para las consultas de descifrado:

```text
DemoSoloCambiame_2026_ClaveAES256!
```

### Cómo proporcionar otras credenciales

Las credenciales **no están incorporadas en el Dockerfile ni en la imagen**. Compose las pasa como variables de entorno durante el primer arranque. Los valores predeterminados del archivo Compose permiten que la demo funcione sin configuración, pero son conocidos y no son secretos reales.

Para una instancia compartida, crear un archivo `.env` antes del primer arranque, usando `.env.example` como referencia:

```dotenv
POSTGRES_PASSWORD=una-clave-administrativa-diferente
DIRECTOR_DEMO_PASSWORD=una-clave-director-diferente
DOCENTE_DEMO_PASSWORD=una-clave-docente-diferente
ALUMNO_DEMO_PASSWORD=una-clave-alumnos-diferente
SCHOOL_ENCRYPTION_KEY=una-frase-secreta-aleatoria-de-al-menos-32-caracteres
```

El archivo `.env` está excluido mediante `.gitignore`. En producción se recomienda Docker Secrets o un gestor de secretos en lugar de variables de entorno.

**Importante:** estas variables inicializan una base nueva. Cambiar `.env` después no cambia automáticamente contraseñas ni vuelve a cifrar registros existentes. Si se cambia `SCHOOL_ENCRYPTION_KEY`, los datos anteriores siguen requiriendo la clave anterior; una rotación real exige descifrar y volver a cifrar cada campo en una transacción controlada. Para la demo basta con recrear el volumen.

## Conexión desde DBeaver

1. Seleccionar **Database → New Database Connection → PostgreSQL**.
2. Configurar:

| Parámetro | Valor |
|---|---|
| Host | `localhost` |
| Port | `5432` |
| Database | `sistema_escolar` |
| Username | `admin` |
| Password | `Admin123!2026` |
| SSL | `disable` para esta demo local |

3. Pulsar **Test Connection** y después **Finish**.
4. En el navegador abrir `sistema_escolar → Schemas → escuela → Tables`.

Repetir la conexión con `director` y `docente` para las pruebas de autorización.

## Verificación del modelo y los datos

Con la conexión `admin`, abrir un editor SQL y ejecutar:

```sql
SELECT table_name AS tabla, column_name AS columna, data_type AS tipo
FROM information_schema.columns
WHERE table_schema = 'escuela'
ORDER BY table_name, ordinal_position;

SELECT 'alumnos' AS tabla, count(*) AS registros FROM escuela.alumnos
UNION ALL SELECT 'materias', count(*) FROM escuela.materias
UNION ALL SELECT 'calificaciones', count(*) FROM escuela.calificaciones
UNION ALL SELECT 'asistencias', count(*) FROM escuela.asistencias;
```

DBeaver también puede generar el diagrama entidad-relación desde el menú contextual del esquema `escuela`.

## Verificación de cifrado, descifrado y hash

Con `admin`, ejecutar:

```sql
SELECT
    matricula,
    left(encode(curp_cifrado, 'hex'), 32) AS curp_cifrada_hex,
    seguridad.descifrar(
        curp_cifrado,
        'DemoSoloCambiame_2026_ClaveAES256!'
    ) AS curp_descifrada,
    seguridad.descifrar(
        correo_cifrado,
        'DemoSoloCambiame_2026_ClaveAES256!'
    ) AS correo_descifrado,
    contrasena_hash,
    seguridad.verificar_password(
        'Alumno123!2026',
        contrasena_hash
    ) AS password_valida
FROM escuela.alumnos
WHERE matricula IN ('A2026001', 'A2026002', 'A2026003')
ORDER BY matricula;
```

El prefijo hexadecimal no es la CURP; la función autorizada recupera el valor original y `password_valida = true` demuestra la verificación sin almacenar la contraseña. Los hashes varían entre filas porque bcrypt utiliza una sal aleatoria para cada registro.

## Pruebas adicionales de RBAC

Con la conexión `docente`:

```sql
-- Devuelve 9: el alumno inactivo queda excluido por RLS.
SELECT current_user, count(*) AS alumnos_visibles FROM escuela.alumnos;

-- Permitido; usar ROLLBACK para no modificar la demo.
BEGIN;
INSERT INTO escuela.calificaciones
    (alumno_id, materia_id, periodo, calificacion)
VALUES
    (1, 3, '2026-2', 90);
ROLLBACK;
```

Las siguientes operaciones deben terminar en `permission denied`:

```sql
SELECT contrasena_hash FROM escuela.alumnos LIMIT 1;

SELECT seguridad.descifrar(
    curp_cifrado,
    'DemoSoloCambiame_2026_ClaveAES256!'
)
FROM escuela.alumnos
LIMIT 1;

DELETE FROM escuela.calificaciones;
```

Con `director`, el descifrado sí está permitido, pero la lectura de `contrasena_hash` sigue denegada.

## Mecanismos de seguridad

- **CURP, correo y teléfono:** `pgp_sym_encrypt` de `pgcrypto`, configurado con AES-256. El resultado es `bytea`; no se almacena una copia en texto claro.
- **Contraseñas de alumnos:** `crypt` con `gen_salt('bf', 12)`, es decir, bcrypt con sal aleatoria y costo 12. El hash no se descifra.
- **Contraseñas de roles PostgreSQL:** PostgreSQL las almacena usando su configuración `password_encryption`, normalmente SCRAM-SHA-256 en PostgreSQL 16.
- **RBAC:** `rol_director` y `rol_docente` son roles sin login; `director` y `docente` heredan sus privilegios. Ninguno es superusuario ni propietario de las tablas.
- **Privilegios mínimos:** `docente` no puede borrar calificaciones, modificar materias, leer hashes ni ejecutar funciones del esquema `seguridad`.
- **RLS:** los docentes solo ven alumnos activos y registros académicos asociados a ellos. El director tiene políticas de acceso completo según sus permisos.
- **Funciones:** ejecución `SECURITY DEFINER`, `search_path` fijo y esquema `pgcrypto` inaccesible directamente para roles de aplicación.
- **Integridad:** llaves foráneas, restricciones de unicidad, rangos de calificación, matrículas/claves con formato y asistencia única por alumno/materia/fecha.

El cifrado de campos no cifra por sí mismo la conexión TCP. En esta demo el puerto solo se publica en `127.0.0.1`; para una conexión remota debe habilitarse TLS. AES-256 se aplica únicamente a tres campos y bcrypt solo al crear o verificar contraseñas, por lo que no se cifra toda la base ni se penaliza cada consulta.

Esta implementación apoya los principios de confidencialidad, minimización y control de acceso, pero no constituye por sí sola una certificación de cumplimiento de la LFPDPPP. Un despliegue real también requiere TLS, respaldos protegidos, rotación y custodia externa de claves, bitácora, políticas de retención y evaluación jurídica.

## Archivos

```text
sql/Schema.sql       Tablas, relaciones, índices y restricciones
sql/Security.sql     pgcrypto, funciones, roles, permisos y RLS
sql/Data.sql         Datos ficticios cifrados y hashes con sal
docker/init-school.sh Inyección de secretos durante la primera inicialización
Dockerfile           Imagen OCI basada en PostgreSQL Alpine
docker-compose.yml   Servicio, puerto local, volumen y healthcheck
```
