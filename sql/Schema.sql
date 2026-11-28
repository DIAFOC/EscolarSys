\set ON_ERROR_STOP on

BEGIN;

CREATE SCHEMA escuela;

CREATE TABLE escuela.alumnos (
    alumno_id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    matricula             VARCHAR(10) NOT NULL UNIQUE,
    nombre                VARCHAR(80) NOT NULL,
    apellido_paterno      VARCHAR(80) NOT NULL,
    apellido_materno      VARCHAR(80),
    grupo                 VARCHAR(10) NOT NULL,
    curp_cifrado          BYTEA NOT NULL,
    correo_cifrado        BYTEA NOT NULL,
    telefono_cifrado      BYTEA,
    contrasena_hash       TEXT NOT NULL,
    activo                BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en             TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT alumnos_matricula_formato
        CHECK (matricula ~ '^A[0-9]{7}$'),
    CONSTRAINT alumnos_nombre_no_vacio
        CHECK (length(btrim(nombre)) > 0),
    CONSTRAINT alumnos_grupo_no_vacio
        CHECK (length(btrim(grupo)) > 0),
    CONSTRAINT alumnos_hash_bcrypt
        CHECK (contrasena_hash LIKE '$2%')
);

CREATE TABLE escuela.materias (
    materia_id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    clave                 VARCHAR(12) NOT NULL UNIQUE,
    nombre                VARCHAR(100) NOT NULL UNIQUE,
    creditos              SMALLINT NOT NULL,
    CONSTRAINT materias_clave_formato
        CHECK (clave ~ '^[A-Z]{3}[0-9]{3}$'),
    CONSTRAINT materias_creditos_validos
        CHECK (creditos BETWEEN 1 AND 20)
);

CREATE TABLE escuela.calificaciones (
    calificacion_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alumno_id             INTEGER NOT NULL,
    materia_id            INTEGER NOT NULL,
    periodo               VARCHAR(10) NOT NULL,
    calificacion          NUMERIC(5,2) NOT NULL,
    fecha_registro        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT calificaciones_alumno_fk
        FOREIGN KEY (alumno_id) REFERENCES escuela.alumnos (alumno_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT calificaciones_materia_fk
        FOREIGN KEY (materia_id) REFERENCES escuela.materias (materia_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT calificaciones_rango
        CHECK (calificacion BETWEEN 0 AND 100),
    CONSTRAINT calificaciones_periodo_formato
        CHECK (periodo ~ '^[0-9]{4}-[12]$'),
    CONSTRAINT calificaciones_unica_por_periodo
        UNIQUE (alumno_id, materia_id, periodo)
);

CREATE TABLE escuela.asistencias (
    asistencia_id         INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alumno_id             INTEGER NOT NULL,
    materia_id            INTEGER NOT NULL,
    fecha                 DATE NOT NULL,
    estatus               VARCHAR(12) NOT NULL,
    CONSTRAINT asistencias_alumno_fk
        FOREIGN KEY (alumno_id) REFERENCES escuela.alumnos (alumno_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT asistencias_materia_fk
        FOREIGN KEY (materia_id) REFERENCES escuela.materias (materia_id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT asistencias_estatus_valido
        CHECK (estatus IN ('presente', 'ausente', 'retardo', 'justificado')),
    CONSTRAINT asistencias_unica_por_dia
        UNIQUE (alumno_id, materia_id, fecha)
);

CREATE INDEX calificaciones_alumno_idx
    ON escuela.calificaciones (alumno_id);
CREATE INDEX calificaciones_materia_idx
    ON escuela.calificaciones (materia_id);
CREATE INDEX asistencias_alumno_fecha_idx
    ON escuela.asistencias (alumno_id, fecha);
CREATE INDEX asistencias_materia_fecha_idx
    ON escuela.asistencias (materia_id, fecha);
CREATE INDEX alumnos_activos_grupo_idx
    ON escuela.alumnos (grupo) WHERE activo;

COMMENT ON COLUMN escuela.alumnos.curp_cifrado IS
    'CURP cifrada con pgcrypto pgp_sym_encrypt y AES-256; no almacenar texto claro.';
COMMENT ON COLUMN escuela.alumnos.correo_cifrado IS
    'Correo cifrado con pgcrypto pgp_sym_encrypt y AES-256.';
COMMENT ON COLUMN escuela.alumnos.telefono_cifrado IS
    'Telefono cifrado con pgcrypto pgp_sym_encrypt y AES-256.';
COMMENT ON COLUMN escuela.alumnos.contrasena_hash IS
    'Hash bcrypt generado con crypt y gen_salt; no es reversible.';

COMMIT;
