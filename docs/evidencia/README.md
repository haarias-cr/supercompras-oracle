# Evidencia de ejecución — Avance 2

Salidas reales capturadas al ejecutar los scripts de `sql/shared/` y
`sql/prod/` contra `PDB_SCPROD` (y `XEPDB1` cuando aplica) en el contenedor
`supercompras-xe` de la VM del laboratorio, el 2026-07-09. Cada archivo
corresponde a un script del mismo prefijo numérico.

| Archivo | Script | Contenido |
|---------|--------|-----------|
| `06_indices.txt` | `06_indices.sql` | `EXPLAIN PLAN` antes/después de crear los índices |
| `07_vistas_materializadas.txt` | `07_vistas_materializadas.sql` | Creación de las MV y demo de `REFRESH FAST` |
| `08_particiones.txt` | `08_particiones.sql` | Migración, validación de conteos y poda de particiones |
| `09_seguridad_usuarios_roles.txt` | `09_seguridad_usuarios_roles.sql` | Perfil de contraseñas y rol de auditoría |
| `10_auditoria.txt` | `10_auditoria.sql` | Políticas habilitadas y separación de funciones |
| `11_cifrado.txt` | `11_cifrado.sql` | Cifrado/descifrado con `DBMS_CRYPTO` |
| `12_monitoreo.txt` | `12_monitoreo.sql` | Espacio por tabla/tablespace y consultas costosas |
| `backup.txt` | `scripts/vm/backup_hot.sh` | ARCHIVELOG y backup en caliente (4.3 GB) |
