FROM postgres:16-alpine

LABEL org.opencontainers.image.title="Sistema Escolar PostgreSQL" \
      org.opencontainers.image.description="PoC escolar con pgcrypto, RBAC y RLS" \
      org.opencontainers.image.version="1.0.0"

COPY --chmod=0444 sql/Schema.sql /opt/sistema-escolar/sql/Schema.sql
COPY --chmod=0444 sql/Security.sql /opt/sistema-escolar/sql/Security.sql
COPY --chmod=0444 sql/Data.sql /opt/sistema-escolar/sql/Data.sql
COPY --chmod=0555 docker/init-school.sh /docker-entrypoint-initdb.d/00-init-school.sh

EXPOSE 5432

# ENTRYPOINT y CMD se heredan de postgres:16-alpine.
