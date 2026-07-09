#!/bin/bash
# SuperCompras — Oracle XE en Podman (ejecutar en la VM del laboratorio)
set -u

CONTAINER="supercompras-xe"
IMAGE="docker.io/gvenzl/oracle-xe:21-slim"
ORACLE_PW="${ORACLE_PASSWORD:?Definir ORACLE_PASSWORD}"
PDB_ADMIN_PW="${PDB_ADMIN_PASSWORD:-changeme_pdb_admin}"
PROJECT_DIR="${HOME}/supercompras-oracle"

wait_oracle() {
  echo "=== Esperar base de datos ==="
  for i in $(seq 1 36); do
    if podman exec "$CONTAINER" bash -lc \
      "echo 'SELECT 1 FROM dual;' | sqlplus -s sys/${ORACLE_PW}@localhost:1521/XE as sysdba" \
      2>/dev/null | grep -qE '[[:space:]]1[[:space:]]*$'; then
      echo "Oracle respondio en intento $i"
      return 0
    fi
    if ! podman ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
      echo "ERROR: contenedor detenido. Revise: podman logs $CONTAINER"
      return 1
    fi
    sleep 10
  done
  echo "ERROR: timeout esperando Oracle"
  return 1
}

if [ "${SQL_ONLY:-0}" != "1" ]; then
  echo "=== 1. Contenedor Oracle XE ==="
  if podman ps -a --format '{{.Names}}' | grep -qx "$CONTAINER"; then
    podman start "$CONTAINER" 2>/dev/null || true
  else
    podman pull "$IMAGE"
    podman run -d \
      --name "$CONTAINER" \
      -p 1522:1521 \
      -e "ORACLE_PASSWORD=${ORACLE_PW}" \
      --shm-size=1g \
      "$IMAGE"
  fi
  wait_oracle || exit 1
else
  echo "=== Modo SQL_ONLY: contenedor existente ==="
  podman start "$CONTAINER" 2>/dev/null || true
  wait_oracle || exit 1
fi

echo "=== 2. Crear PDB_SCPROD (produccion simulada) ==="
podman exec -i "$CONTAINER" bash -lc \
  "sqlplus -s sys/${ORACLE_PW}@localhost/XE as sysdba" <<EOSQL
WHENEVER SQLERROR CONTINUE
DECLARE n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM v\$pdbs WHERE name = 'PDB_SCPROD';
  IF n = 0 THEN
    EXECUTE IMMEDIATE q'[
      CREATE PLUGGABLE DATABASE PDB_SCPROD
        ADMIN USER pdb_admin IDENTIFIED BY "${PDB_ADMIN_PW}"
        FILE_NAME_CONVERT=(
          '/opt/oracle/oradata/XE/pdbseed',
          '/opt/oracle/oradata/XE/PDB_SCPROD')
    ]';
  END IF;
END;
/
ALTER PLUGGABLE DATABASE PDB_SCPROD OPEN;
ALTER PLUGGABLE DATABASE ALL SAVE STATE;
EXIT;
EOSQL

run_pdb() {
  local pdb="$1"
  local app_pw="$2"
  local seed="$3"
  echo "=== PDB: $pdb ==="

  podman cp "$PROJECT_DIR/sql/shared/00_cleanup_pdb.sql" "$CONTAINER:/tmp/00_clean.sql"
  podman exec "$CONTAINER" bash -lc \
    "sqlplus -s sys/${ORACLE_PW}@localhost/${pdb} as sysdba @/tmp/00_clean.sql"

  sed "s/ScDev2026/${app_pw}/g; s/'ts_/'${pdb}_ts_/g" \
    "$PROJECT_DIR/sql/shared/01_tablespaces.sql" > /tmp/01_ts.sql
  podman cp /tmp/01_ts.sql "$CONTAINER:/tmp/01_ts.sql"
  podman exec "$CONTAINER" bash -lc \
    "sqlplus -s sys/${ORACLE_PW}@localhost/${pdb} as sysdba @/tmp/01_ts.sql"

  podman cp "$PROJECT_DIR/sql/shared/02_ddl_schema.sql" "$CONTAINER:/tmp/02_ddl.sql"
  podman exec "$CONTAINER" bash -lc \
    "sqlplus -s sc_app/${app_pw}@localhost/${pdb} @/tmp/02_ddl.sql"

  podman cp "$PROJECT_DIR/sql/shared/03_grants_roles.sql" "$CONTAINER:/tmp/03_grants.sql"
  podman exec "$CONTAINER" bash -lc \
    "sqlplus -s sys/${ORACLE_PW}@localhost/${pdb} as sysdba @/tmp/03_grants.sql"

  podman cp "$PROJECT_DIR/${seed}" "$CONTAINER:/tmp/seed.sql"
  podman exec "$CONTAINER" bash -lc \
    "sqlplus -s sc_app/${app_pw}@localhost/${pdb} @/tmp/seed.sql"
}

# XEPDB1 = desarrollo (equivalente logico a PDB_SCDEV)
run_pdb "XEPDB1" "ScDev2026" "sql/dev/04_seed_dev.sql"
podman cp "$PROJECT_DIR/sql/dev/05_consultas_basicas.sql" "$CONTAINER:/tmp/q_dev.sql"
podman exec "$CONTAINER" bash -lc \
  "sqlplus -s sc_app/ScDev2026@localhost/XEPDB1 @/tmp/q_dev.sql"

run_pdb "PDB_SCPROD" "ScProd2026" "sql/prod/04_seed_prod.sql"
podman cp "$PROJECT_DIR/sql/prod/05_consultas_basicas.sql" "$CONTAINER:/tmp/q_prod.sql"
podman exec "$CONTAINER" bash -lc \
  "sqlplus -s sc_app/ScProd2026@localhost/PDB_SCPROD @/tmp/q_prod.sql"

echo "=== 3. Validacion ==="
podman exec -i "$CONTAINER" bash -lc \
  "sqlplus -s sys/${ORACLE_PW}@localhost/XE as sysdba" <<'EOSQL'
SET LINESIZE 120
SELECT name, open_mode FROM v$pdbs ORDER BY name;
ALTER SESSION SET CONTAINER = XEPDB1;
SELECT 'DEV' AS entorno, COUNT(*) AS sedes FROM sc_app.sedes;
ALTER SESSION SET CONTAINER = PDB_SCPROD;
SELECT 'PROD' AS entorno, COUNT(*) AS sedes FROM sc_app.sedes;
EXIT;
EOSQL

echo ""
echo "LISTO."
echo "  Dev:  sqlplus sc_app/<password>@localhost/XEPDB1"
echo "  Prod: sqlplus sc_app/<password>@localhost/PDB_SCPROD"
