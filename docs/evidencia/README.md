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

## Entrega final (Avance 3)

Salidas capturadas el 2026-08-17 contra `PDB_SCPROD`, con los datos
acumulados de todo el proyecto (5 007 ventas tras la prueba de carga).

| Archivo | Script | Contenido |
|---------|--------|-----------|
| `13_correcciones_mv.txt` | `13_correcciones_mv.sql` | MV logs y `MV_VENTAS_PRODUCTO_SEDE` recreada con `REFRESH FAST` + demo del delta |
| `14_pruebas_integridad.txt` | `14_pruebas_integridad.sql` | Batería de 10 pruebas de constraints, transacciones y consistencia |
| `15_prueba_carga.txt` | `15_prueba_carga.sql` | 2 000 ventas en 2.98 s, partición automática de agosto y refresco FAST del delta |
| `16_optimizacion_consultas.txt` | `16_optimizacion_consultas.sql` | Query rewrite vía MV y predicados sargables, planes antes/después |
| `17_monitoreo_final.txt` | `17_monitoreo_final.sql` | Informe final de memoria/espacio/actividad y ampliación de `TS_VENTAS` |
| `backup_automatizado.txt` | `scripts/vm/backup_hot.sh` + cron | Respaldo fresco de 9.3 GB y entrada semanal en `crontab` |
