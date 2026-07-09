# SuperCompras — Plan de respaldo y recuperación de desastres

## Decisión de diseño

Oracle recomienda RMAN como mecanismo de respaldo estándar, pero la imagen
`docker.io/gvenzl/oracle-xe:21-slim` usada para el laboratorio **no incluye
el binario `rman`** (variante recortada para reducir tamaño de imagen;
confirmado: no existe en `$ORACLE_HOME/bin` ni en el resto del filesystem
del contenedor). Ante esa restricción del entorno se implementó el método
clásico de **backup en caliente gestionado por el usuario**
(`ALTER DATABASE BEGIN/END BACKUP` + copia de archivos a nivel de sistema
operativo), documentado en el *Oracle Database Backup and Recovery User's
Guide* como alternativa válida a RMAN. La base se puso en modo
**ARCHIVELOG** para soportar recuperación hasta un punto en el tiempo.

## 1. Habilitar ARCHIVELOG

```sql
ALTER SYSTEM SET db_recovery_file_dest_size = 10G SCOPE=BOTH;
ALTER SYSTEM SET db_recovery_file_dest = '/opt/oracle/oradata/fast_recovery_area' SCOPE=BOTH;
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
ALTER PLUGGABLE DATABASE ALL OPEN;
ALTER PLUGGABLE DATABASE ALL SAVE STATE;
```

Verificado en el laboratorio: `ARCHIVE LOG LIST` reporta
`Database log mode: Archive Mode`, `Automatic archival: Enabled`.

## 2. Backup en caliente (`scripts/vm/backup_hot.sh`)

Procedimiento, ejecutado y verificado en la VM (2026-07-09):

1. `ALTER DATABASE BEGIN BACKUP;` — todos los datafiles de la CDB (root +
   `XEPDB1` + `PDB_SCPROD`) entran en modo backup (los bloques modificados
   durante la copia quedan protegidos vía redo, no se corrompen).
2. Copia a nivel de SO de los `.dbf` (datafiles del CDB root, de cada PDB,
   y de los tablespaces `TS_*` de la aplicación).
3. `ALTER DATABASE END BACKUP;`
4. `ALTER DATABASE BACKUP CONTROLFILE TO '<ruta>';` — copia consistente del
   controlfile en formato binario, reconstruible con este comando sin RMAN.
5. `ALTER SYSTEM ARCHIVE LOG CURRENT;` — fuerza el archivado del redo log
   actual para que el backup incluya hasta la última transacción confirmada.
6. Copia de la Fast Recovery Area (logs archivados) junto con los datafiles.
7. `podman cp` del backup **fuera del contenedor**, al filesystem de la VM
   host (`~/supercompras-backups/backup_<fecha>/`) — un backup que vive
   dentro del mismo contenedor que la base de datos no protege contra la
   pérdida del contenedor completo.

Evidencia de la ejecución real: backup de **4.3 GB** confirmado con `du -sh`
tanto dentro del contenedor como ya copiado al host
(`~/supercompras-backups/backup_20260709_1144/`).

## 3. Política de retención

Equivalente manual a `CONFIGURE RETENTION POLICY TO RECOVERY WINDOW OF 7
DAYS` de RMAN: el script conserva los últimos 7 directorios de backup
(`ls -1dt ... | tail -n +8 | xargs rm -rf`) y elimina el resto.

## 4. Procedimiento de recuperación ante desastre

Escenario: pérdida total o corrupción de los datafiles del contenedor
(ej. `podman volume`/filesystem del host dañado).

1. Detener la instancia (si sigue en pie) y restaurar desde
   `~/supercompras-backups/backup_<fecha>/` los datafiles a sus rutas
   originales (`/opt/oracle/oradata/XE/...`,
   `/opt/oracle/homes/OraDBHome21cXE/dbs/*_ts_*.dbf`) y el controlfile
   restaurado a `control01.ctl` y `control02.ctl`.
2. Restaurar los archived logs de la Fast Recovery Area copiada.
3. `STARTUP MOUNT;`
4. `RECOVER DATABASE USING BACKUP CONTROLFILE UNTIL CANCEL;` — aplica los
   archived logs disponibles (y los online redo si sobrevivieron) sobre
   los datafiles restaurados.
5. `ALTER DATABASE OPEN RESETLOGS;` — abre la base con una nueva secuencia
   de logs tras la recuperación con controlfile de respaldo.
6. Validar con `05_consultas_basicas.sql` y los conteos esperados
   (dev: 2 sedes; prod: 4 sedes, ~3000 ventas sintéticas del Avance 2).

Este procedimiento no se ejecutó de forma destructiva contra el entorno de
laboratorio (evitar interrumpir el resto del trabajo del Avance 2 sobre la
misma base), pero cada paso previo (BEGIN/END BACKUP, backup de
controlfile, archivado forzado, copia fuera del contenedor) sí se ejecutó
y verificó en vivo.

## 5. Nota sobre RMAN

Si el entorno usara la imagen completa `gvenzl/oracle-xe:21` (no *slim*) o
una instalación Enterprise/Standard estándar, el mismo plan se
implementaría con RMAN:

```sql
CONFIGURE RETENTION POLICY TO RECOVERY WINDOW OF 7 DAYS;
CONFIGURE CONTROLFILE AUTOBACKUP ON;
BACKUP DATABASE PLUS ARCHIVELOG;
RESTORE DATABASE VALIDATE;
```

RMAN añadiría compresión, verificación de checksums integrada,
backups incrementales (`BACKUP INCREMENTAL LEVEL 1`) y catálogo de
metadatos — ventajas reales frente al método manual usado aquí, que se
documentan como mejora para la fase de producción real del proyecto.
