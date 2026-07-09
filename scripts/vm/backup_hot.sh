#!/bin/bash
# SuperCompras — Backup en caliente (ejecutar en la VM del laboratorio)
#
# La imagen docker.io/gvenzl/oracle-xe:21-slim no incluye el binario
# rman (variante "slim": se recorta para reducir tamaño de imagen).
# Se usa el método clásico de backup gestionado por el usuario:
# ALTER DATABASE BEGIN/END BACKUP + copia de archivos a nivel de SO,
# con la base en ARCHIVELOG para poder aplicar recuperación posterior.
set -eu

CONTAINER="supercompras-xe"
DEST_HOST="${HOME}/supercompras-backups/backup_$(date +%Y%m%d_%H%M)"
DEST_CTR="/opt/oracle/backup_avance2"

podman exec -i "$CONTAINER" bash -lc "sqlplus -s / as sysdba" <<EOSQL
WHENEVER SQLERROR EXIT SQL.SQLCODE
HOST rm -rf ${DEST_CTR}
HOST mkdir -p ${DEST_CTR}/datafiles/XEPDB1 ${DEST_CTR}/datafiles/PDB_SCPROD ${DEST_CTR}/datafiles/pdbseed ${DEST_CTR}/datafiles/dbs

ALTER DATABASE BEGIN BACKUP;

HOST cp /opt/oracle/oradata/XE/system01.dbf /opt/oracle/oradata/XE/sysaux01.dbf /opt/oracle/oradata/XE/users01.dbf /opt/oracle/oradata/XE/undotbs01.dbf ${DEST_CTR}/datafiles/
HOST cp /opt/oracle/oradata/XE/XEPDB1/*.dbf ${DEST_CTR}/datafiles/XEPDB1/
HOST cp /opt/oracle/oradata/XE/PDB_SCPROD/*.dbf ${DEST_CTR}/datafiles/PDB_SCPROD/
HOST cp /opt/oracle/oradata/XE/pdbseed/*.dbf ${DEST_CTR}/datafiles/pdbseed/
HOST cp /opt/oracle/homes/OraDBHome21cXE/dbs/*_ts_*.dbf ${DEST_CTR}/datafiles/dbs/

ALTER DATABASE END BACKUP;
ALTER DATABASE BACKUP CONTROLFILE TO '${DEST_CTR}/control_backup.ctl';
ALTER SYSTEM ARCHIVE LOG CURRENT;

HOST cp -r /opt/oracle/oradata/fast_recovery_area ${DEST_CTR}/fast_recovery_area
EXIT;
EOSQL

mkdir -p "$(dirname "$DEST_HOST")"
podman cp "${CONTAINER}:${DEST_CTR}" "$DEST_HOST"
echo "Backup copiado fuera del contenedor: ${DEST_HOST}"
du -sh "$DEST_HOST"

# Retención: conservar solo los últimos 7 backups (ventana de 7 días,
# equivalente a CONFIGURE RETENTION POLICY TO RECOVERY WINDOW OF 7 DAYS
# de RMAN, aplicada aquí manualmente sobre los directorios de backup).
ls -1dt "${HOME}"/supercompras-backups/backup_* 2>/dev/null | tail -n +8 | xargs -r rm -rf
