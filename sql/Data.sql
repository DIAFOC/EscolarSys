\set ON_ERROR_STOP on

BEGIN;

-- Todos los datos son ficticios. Los correos usan el dominio reservado .example.
-- Las claves y contrasenas llegan como variables psql desde el entorno del contenedor.
INSERT INTO escuela.alumnos (
    matricula, nombre, apellido_paterno, apellido_materno, grupo,
    curp_cifrado, correo_cifrado, telefono_cifrado, contrasena_hash, activo
) VALUES
    ('A2026001', 'Valeria', 'Garcia', 'Lopez', 'CIB-101',
     seguridad.cifrar('XEXX010101MNEXXX00', :'encryption_key'),
     seguridad.cifrar('valeria.01@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000001', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026002', 'Mateo', 'Hernandez', 'Martinez', 'CIB-101',
     seguridad.cifrar('XEXX020202MNEXXX01', :'encryption_key'),
     seguridad.cifrar('mateo.02@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000002', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026003', 'Sofia', 'Ramirez', 'Torres', 'CIB-101',
     seguridad.cifrar('XEXX030303MNEXXX02', :'encryption_key'),
     seguridad.cifrar('sofia.03@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000003', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026004', 'Leonardo', 'Flores', 'Diaz', 'CIB-101',
     seguridad.cifrar('XEXX040404MNEXXX03', :'encryption_key'),
     seguridad.cifrar('leonardo.04@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000004', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026005', 'Regina', 'Morales', 'Castro', 'CIB-102',
     seguridad.cifrar('XEXX050505MNEXXX04', :'encryption_key'),
     seguridad.cifrar('regina.05@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000005', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026006', 'Emiliano', 'Jimenez', 'Rojas', 'CIB-102',
     seguridad.cifrar('XEXX060606MNEXXX05', :'encryption_key'),
     seguridad.cifrar('emiliano.06@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000006', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026007', 'Camila', 'Vargas', 'Mendoza', 'CIB-102',
     seguridad.cifrar('XEXX070707MNEXXX06', :'encryption_key'),
     seguridad.cifrar('camila.07@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000007', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026008', 'Santiago', 'Ortega', 'Silva', 'CIB-102',
     seguridad.cifrar('XEXX080808MNEXXX07', :'encryption_key'),
     seguridad.cifrar('santiago.08@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000008', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026009', 'Renata', 'Navarro', 'Paredes', 'CIB-103',
     seguridad.cifrar('XEXX090909MNEXXX08', :'encryption_key'),
     seguridad.cifrar('renata.09@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000009', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), TRUE),
    ('A2026010', 'Diego', 'Cervantes', 'Rios', 'CIB-103',
     seguridad.cifrar('XEXX101010MNEXXX09', :'encryption_key'),
     seguridad.cifrar('diego.10@alumnos.example', :'encryption_key'),
     seguridad.cifrar('5500000010', :'encryption_key'),
     seguridad.hash_password(:'alumno_password'), FALSE);

INSERT INTO escuela.materias (clave, nombre, creditos) VALUES
    ('MAT101', 'Matematicas discretas', 8),
    ('BDD102', 'Bases de datos', 8),
    ('CYB103', 'Fundamentos de ciberseguridad', 8),
    ('PRO104', 'Programacion estructurada', 6),
    ('RED105', 'Redes de computadoras', 8),
    ('EST106', 'Probabilidad y estadistica', 6),
    ('FIS107', 'Fisica general', 6),
    ('ING108', 'Ingles tecnico', 4),
    ('ETI109', 'Etica profesional', 4),
    ('ADM110', 'Administracion de proyectos', 6);

INSERT INTO escuela.calificaciones (
    alumno_id, materia_id, periodo, calificacion
) VALUES
    (1, 1, '2026-1', 95.00), (1, 2, '2026-1', 92.50),
    (2, 1, '2026-1', 88.00), (2, 2, '2026-1', 90.00),
    (3, 1, '2026-1', 97.50), (3, 2, '2026-1', 94.00),
    (4, 1, '2026-1', 84.50), (4, 2, '2026-1', 86.00),
    (5, 1, '2026-1', 91.00), (5, 2, '2026-1', 89.50),
    (6, 1, '2026-1', 78.00), (6, 2, '2026-1', 82.00),
    (7, 1, '2026-1', 93.00), (7, 2, '2026-1', 96.00),
    (8, 1, '2026-1', 87.50), (8, 2, '2026-1', 85.50),
    (9, 1, '2026-1', 90.00), (9, 2, '2026-1', 92.00),
    (10, 1, '2026-1', 80.00), (10, 2, '2026-1', 81.50);

INSERT INTO escuela.asistencias (
    alumno_id, materia_id, fecha, estatus
) VALUES
    (1, 1, DATE '2026-11-02', 'presente'),
    (1, 1, DATE '2026-11-03', 'presente'),
    (2, 1, DATE '2026-11-02', 'presente'),
    (2, 1, DATE '2026-11-03', 'retardo'),
    (3, 1, DATE '2026-11-02', 'presente'),
    (3, 1, DATE '2026-11-03', 'presente'),
    (4, 1, DATE '2026-11-02', 'ausente'),
    (4, 1, DATE '2026-11-03', 'justificado'),
    (5, 1, DATE '2026-11-02', 'presente'),
    (5, 1, DATE '2026-11-03', 'presente'),
    (6, 1, DATE '2026-11-02', 'retardo'),
    (6, 1, DATE '2026-11-03', 'presente'),
    (7, 1, DATE '2026-11-02', 'presente'),
    (7, 1, DATE '2026-11-03', 'presente'),
    (8, 1, DATE '2026-11-02', 'presente'),
    (8, 1, DATE '2026-11-03', 'ausente'),
    (9, 1, DATE '2026-11-02', 'presente'),
    (9, 1, DATE '2026-11-03', 'presente'),
    (10, 1, DATE '2026-11-02', 'ausente'),
    (10, 1, DATE '2026-11-03', 'justificado');

DO $$
BEGIN
    IF (SELECT count(*) FROM escuela.alumnos) < 10
       OR (SELECT count(*) FROM escuela.materias) < 10
       OR (SELECT count(*) FROM escuela.calificaciones) < 10
       OR (SELECT count(*) FROM escuela.asistencias) < 10 THEN
        RAISE EXCEPTION 'Cada tabla debe contener al menos 10 registros de demostracion';
    END IF;
END;
$$;

SELECT 'alumnos' AS tabla, count(*) AS registros FROM escuela.alumnos
UNION ALL SELECT 'materias', count(*) FROM escuela.materias
UNION ALL SELECT 'calificaciones', count(*) FROM escuela.calificaciones
UNION ALL SELECT 'asistencias', count(*) FROM escuela.asistencias;

COMMIT;
