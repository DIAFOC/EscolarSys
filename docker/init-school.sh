#!/bin/sh
set -eu

: "${POSTGRES_USER:?POSTGRES_USER es requerido}"
: "${POSTGRES_DB:?POSTGRES_DB es requerido}"
: "${SCHOOL_ENCRYPTION_KEY:?SCHOOL_ENCRYPTION_KEY es requerida}"
: "${DIRECTOR_DEMO_PASSWORD:?DIRECTOR_DEMO_PASSWORD es requerida}"
: "${DOCENTE_DEMO_PASSWORD:?DOCENTE_DEMO_PASSWORD es requerida}"
: "${ALUMNO_DEMO_PASSWORD:?ALUMNO_DEMO_PASSWORD es requerida}"

if [ "${#SCHOOL_ENCRYPTION_KEY}" -lt 32 ]; then
    echo "SCHOOL_ENCRYPTION_KEY debe tener al menos 32 caracteres" >&2
    exit 1
fi

for password in "$DIRECTOR_DEMO_PASSWORD" "$DOCENTE_DEMO_PASSWORD" "$ALUMNO_DEMO_PASSWORD"; do
    if [ "${#password}" -lt 12 ]; then
        echo "Las contrasenas de demostracion deben tener al menos 12 caracteres" >&2
        exit 1
    fi
done

run_sql() {
    script="$1"
    shift
    psql \
        --username="$POSTGRES_USER" \
        --dbname="$POSTGRES_DB" \
        --set=ON_ERROR_STOP=1 \
        "$@" \
        --file="$script"
}

run_sql /opt/sistema-escolar/sql/Schema.sql
run_sql /opt/sistema-escolar/sql/Security.sql \
    "--set=director_password=$DIRECTOR_DEMO_PASSWORD" \
    "--set=docente_password=$DOCENTE_DEMO_PASSWORD"
run_sql /opt/sistema-escolar/sql/Data.sql \
    "--set=encryption_key=$SCHOOL_ENCRYPTION_KEY" \
    "--set=alumno_password=$ALUMNO_DEMO_PASSWORD"

echo "Sistema escolar inicializado: esquema, seguridad y datos de demostracion."
