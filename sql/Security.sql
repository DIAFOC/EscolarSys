\set ON_ERROR_STOP on

BEGIN;

CREATE SCHEMA pgcrypto;
CREATE EXTENSION pgcrypto WITH SCHEMA pgcrypto;
CREATE SCHEMA seguridad;

-- El cifrado simetrico es reversible solo para roles autorizados que reciben
-- la clave desde la aplicacion. La clave no se almacena en estas funciones.
CREATE FUNCTION seguridad.cifrar(valor TEXT, clave TEXT)
RETURNS BYTEA
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = pg_catalog, pgcrypto
AS $$
BEGIN
    IF valor IS NULL THEN
        RETURN NULL;
    END IF;
    IF clave IS NULL OR length(clave) < 16 THEN
        RAISE EXCEPTION 'La clave de cifrado debe tener al menos 16 caracteres';
    END IF;

    RETURN pgcrypto.pgp_sym_encrypt(
        valor,
        clave,
        'cipher-algo=aes256, compress-algo=0'
    );
END;
$$;

CREATE FUNCTION seguridad.descifrar(valor BYTEA, clave TEXT)
RETURNS TEXT
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, pgcrypto
AS $$
BEGIN
    IF valor IS NULL THEN
        RETURN NULL;
    END IF;
    IF clave IS NULL OR length(clave) < 16 THEN
        RAISE EXCEPTION 'La clave de cifrado debe tener al menos 16 caracteres';
    END IF;

    RETURN pgcrypto.pgp_sym_decrypt(valor, clave);
EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'No fue posible descifrar: datos o clave incorrectos';
END;
$$;

-- bcrypt (bf) es lento y salado deliberadamente; un SHA-512 directo no seria
-- apropiado para contrasenas. Cost 12 es una base razonable para esta PoC.
CREATE FUNCTION seguridad.hash_password(contrasena TEXT)
RETURNS TEXT
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = pg_catalog, pgcrypto
AS $$
BEGIN
    IF contrasena IS NULL OR length(contrasena) < 12 THEN
        RAISE EXCEPTION 'La contrasena debe tener al menos 12 caracteres';
    END IF;

    RETURN pgcrypto.crypt(contrasena, pgcrypto.gen_salt('bf', 12));
END;
$$;

CREATE FUNCTION seguridad.verificar_password(contrasena TEXT, hash TEXT)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, pgcrypto
AS $$
    SELECT CASE
        WHEN contrasena IS NULL OR hash IS NULL THEN FALSE
        ELSE pgcrypto.crypt(contrasena, hash) = hash
    END;
$$;

COMMENT ON FUNCTION seguridad.cifrar(TEXT, TEXT) IS
    'Cifra texto con AES-256 mediante pgcrypto; la clave se recibe en tiempo de ejecucion.';
COMMENT ON FUNCTION seguridad.descifrar(BYTEA, TEXT) IS
    'Descifra BYTEA con AES-256; disponible unicamente para el rol director.';
COMMENT ON FUNCTION seguridad.hash_password(TEXT) IS
    'Genera un hash bcrypt con sal aleatoria y factor de costo 12.';
COMMENT ON FUNCTION seguridad.verificar_password(TEXT, TEXT) IS
    'Compara una contrasena con su hash sin revelar la contrasena almacenada.';

CREATE ROLE rol_director NOLOGIN;
CREATE ROLE rol_docente NOLOGIN;

CREATE ROLE director LOGIN
    CONNECTION LIMIT 10
    PASSWORD :'director_password';
CREATE ROLE docente LOGIN
    CONNECTION LIMIT 10
    PASSWORD :'docente_password';

GRANT rol_director TO director;
GRANT rol_docente TO docente;

ALTER ROLE director SET search_path = escuela, pg_catalog;
ALTER ROLE docente SET search_path = escuela, pg_catalog;

REVOKE ALL ON SCHEMA pgcrypto FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA pgcrypto FROM PUBLIC;
REVOKE ALL ON SCHEMA escuela, seguridad FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA escuela FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA escuela FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA seguridad FROM PUBLIC;

ALTER DEFAULT PRIVILEGES IN SCHEMA escuela
    REVOKE ALL ON TABLES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA escuela
    REVOKE ALL ON SEQUENCES FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA seguridad
    REVOKE ALL ON FUNCTIONS FROM PUBLIC;

GRANT USAGE ON SCHEMA escuela TO rol_director, rol_docente;
GRANT USAGE ON SCHEMA seguridad TO rol_director;

-- Ni director ni docente reciben SELECT sobre contrasena_hash.
GRANT SELECT (
    alumno_id, matricula, nombre, apellido_paterno, apellido_materno,
    grupo, curp_cifrado, correo_cifrado, telefono_cifrado, activo, creado_en
) ON escuela.alumnos TO rol_director, rol_docente;

GRANT INSERT (
    matricula, nombre, apellido_paterno, apellido_materno, grupo,
    curp_cifrado, correo_cifrado, telefono_cifrado, contrasena_hash, activo
) ON escuela.alumnos TO rol_director;
GRANT UPDATE (
    matricula, nombre, apellido_paterno, apellido_materno, grupo,
    curp_cifrado, correo_cifrado, telefono_cifrado, contrasena_hash, activo
) ON escuela.alumnos TO rol_director;
GRANT DELETE ON escuela.alumnos TO rol_director;

GRANT SELECT ON escuela.materias TO rol_director, rol_docente;
GRANT INSERT, UPDATE, DELETE ON escuela.materias TO rol_director;

GRANT SELECT ON escuela.calificaciones TO rol_director, rol_docente;
GRANT INSERT, UPDATE, DELETE ON escuela.calificaciones TO rol_director;
GRANT INSERT (alumno_id, materia_id, periodo, calificacion)
    ON escuela.calificaciones TO rol_docente;
GRANT UPDATE (periodo, calificacion)
    ON escuela.calificaciones TO rol_docente;

GRANT SELECT ON escuela.asistencias TO rol_director, rol_docente;
GRANT INSERT, UPDATE, DELETE ON escuela.asistencias TO rol_director;
GRANT INSERT (alumno_id, materia_id, fecha, estatus)
    ON escuela.asistencias TO rol_docente;
GRANT UPDATE (fecha, estatus)
    ON escuela.asistencias TO rol_docente;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA escuela TO rol_director;
GRANT USAGE, SELECT ON SEQUENCE escuela.calificaciones_calificacion_id_seq
    TO rol_docente;
GRANT USAGE, SELECT ON SEQUENCE escuela.asistencias_asistencia_id_seq
    TO rol_docente;

GRANT EXECUTE ON FUNCTION seguridad.cifrar(TEXT, TEXT) TO rol_director;
GRANT EXECUTE ON FUNCTION seguridad.descifrar(BYTEA, TEXT) TO rol_director;

-- RLS complementa los privilegios: docente solo trabaja con alumnos activos.
ALTER TABLE escuela.alumnos ENABLE ROW LEVEL SECURITY;
ALTER TABLE escuela.alumnos FORCE ROW LEVEL SECURITY;
ALTER TABLE escuela.materias ENABLE ROW LEVEL SECURITY;
ALTER TABLE escuela.materias FORCE ROW LEVEL SECURITY;
ALTER TABLE escuela.calificaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE escuela.calificaciones FORCE ROW LEVEL SECURITY;
ALTER TABLE escuela.asistencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE escuela.asistencias FORCE ROW LEVEL SECURITY;

CREATE POLICY director_alumnos_todo ON escuela.alumnos
    FOR ALL TO rol_director USING (TRUE) WITH CHECK (TRUE);
CREATE POLICY docente_alumnos_activos ON escuela.alumnos
    FOR SELECT TO rol_docente USING (activo);

CREATE POLICY director_materias_todo ON escuela.materias
    FOR ALL TO rol_director USING (TRUE) WITH CHECK (TRUE);
CREATE POLICY docente_materias_lectura ON escuela.materias
    FOR SELECT TO rol_docente USING (TRUE);

CREATE POLICY director_calificaciones_todo ON escuela.calificaciones
    FOR ALL TO rol_director USING (TRUE) WITH CHECK (TRUE);
CREATE POLICY docente_calificaciones_lectura ON escuela.calificaciones
    FOR SELECT TO rol_docente
    USING (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = calificaciones.alumno_id AND a.activo
    ));
CREATE POLICY docente_calificaciones_alta ON escuela.calificaciones
    FOR INSERT TO rol_docente
    WITH CHECK (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = calificaciones.alumno_id AND a.activo
    ));
CREATE POLICY docente_calificaciones_cambio ON escuela.calificaciones
    FOR UPDATE TO rol_docente
    USING (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = calificaciones.alumno_id AND a.activo
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = calificaciones.alumno_id AND a.activo
    ));

CREATE POLICY director_asistencias_todo ON escuela.asistencias
    FOR ALL TO rol_director USING (TRUE) WITH CHECK (TRUE);
CREATE POLICY docente_asistencias_lectura ON escuela.asistencias
    FOR SELECT TO rol_docente
    USING (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = asistencias.alumno_id AND a.activo
    ));
CREATE POLICY docente_asistencias_alta ON escuela.asistencias
    FOR INSERT TO rol_docente
    WITH CHECK (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = asistencias.alumno_id AND a.activo
    ));
CREATE POLICY docente_asistencias_cambio ON escuela.asistencias
    FOR UPDATE TO rol_docente
    USING (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = asistencias.alumno_id AND a.activo
    ))
    WITH CHECK (EXISTS (
        SELECT 1 FROM escuela.alumnos a
        WHERE a.alumno_id = asistencias.alumno_id AND a.activo
    ));

COMMIT;
