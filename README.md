# SuperCompras — Proyecto completo (Avances 1, 2 y Entrega Final)

**Administración de Base de Datos** · Universidad Fidelitas · Cuatrimestre II 2026

---

## ¿Qué es este proyecto?

**SuperCompras** es una cadena de supermercados ficticia. Este repositorio contiene las tres entregas del trabajo final: el **Avance 1** (diseño e implementación inicial), el **Avance 2** (desnormalización, índices, particiones y seguridad) y la **Entrega Final** (pruebas exhaustivas, prueba de carga, optimización de consultas y monitoreo operativo) de la base de datos **Oracle** para inventario multisede, ventas, proveedores y promociones.

No es una aplicación web: es la **capa de datos** — tablas, tablespaces, usuarios, dos entornos (desarrollo y producción simulada) y consultas SQL de recuperación.

## ¿Qué incluye?

| Componente | Descripción |
|------------|-------------|
| **Esquema 3FN** | 14 tablas normalizadas (catálogo, personal, inventario, ventas, proveedores, promociones) |
| **Tablespaces** | 6 tablespaces por dominio de negocio |
| **Dev / Prod** | Dos PDB: `XEPDB1` (desarrollo) y `PDB_SCPROD` (producción simulada, con volumen sintético de ~3000 ventas) |
| **Consultas** | SELECT con JOINs, filtros y agregaciones sobre datos de prueba |
| **Índices** | Cobertura de FK sin índice + compuesto `ventas(id_sede, fecha_hora)` |
| **Vistas materializadas** | `MV_STOCK_TOTAL_PRODUCTO` (fast refresh), `MV_VENTAS_PRODUCTO_SEDE` (complete refresh) |
| **Particiones** | `VENTAS`/`TRANS_INVENTARIO` (RANGE INTERVAL mensual), `VENTA_DETALLE` (REFERENCE) |
| **Seguridad** | Perfil de contraseñas, rol de auditoría, cifrado `DBMS_CRYPTO`, auditoría unificada |
| **Backup** | ARCHIVELOG + backup en caliente (sin RMAN, no disponible en la imagen `slim`), automatizado por cron semanal |
| **Pruebas** | Batería de 10 pruebas de integridad/transacciones + prueba de carga de 2 000 ventas con partición automática |
| **Optimización de consultas** | Query rewrite vía MV y predicados sargables, medidos con `AUTOTRACE` |
| **Diagramas** | ER, mapa de arquitectura y flujo venta → inventario (`fig1`–`fig3`) |

## Estructura del repositorio

```
supercompras-oracle/
├── sql/
│   ├── shared/     → Tablespaces, DDL, roles, índices, MVs, particiones, seguridad
│   ├── dev/        → Seeds y consultas (desarrollo)
│   └── prod/       → Seeds, consultas y volumen sintético (producción)
├── docs/           → Instancias dev/prod, despliegue en VM, backup/recovery
├── scripts/vm/     → setup_on_vm.sh, backup_hot.sh (Oracle XE en Podman)
├── fig1.png        → Diagrama entidad-relación
├── fig2.png        → Mapa de arquitectura Oracle
└── fig3.png        → Secuencia venta e inventario
```

## Inicio rápido

```bash
cd ~/supercompras-oracle
export ORACLE_PASSWORD="<contraseña_sys>"
chmod +x scripts/vm/setup_on_vm.sh
bash scripts/vm/setup_on_vm.sh
```

Detalle completo en [`docs/VM-DESPLIEGUE.md`](docs/VM-DESPLIEGUE.md). El contenedor publica el puerto host **1522** (interno sigue en 1521).

## Conexión (desde la VM)

```bash
sqlplus sc_app/<password>@localhost/XEPDB1      # desarrollo
sqlplus sc_app/<password>@localhost/PDB_SCPROD  # producción
```

## Orden de ejecución SQL

| Paso | Script | Usuario |
|------|--------|---------|
| 1 | `00_cleanup_pdb.sql` | SYS (solo si reaplica) |
| 2 | `01_tablespaces.sql` | SYS |
| 3 | `02_ddl_schema.sql` | `SC_APP` |
| 4 | `03_grants_roles.sql` | SYS |
| 5 | `04_seed_dev.sql` o `04_seed_prod.sql` | `SC_APP` |
| 6 | `05_consultas_basicas.sql` | `SC_APP` |
| 7 | `06_volumen_sintetico.sql` (solo prod) | `SC_APP` |
| 8 | `06_indices.sql` | `SC_APP` |
| 9 | `07_vistas_materializadas.sql` | `SC_APP` |
| 10 | `08_particiones.sql` + `08b_limpieza.sql` | `SC_APP` |
| 11 | `09_seguridad_usuarios_roles.sql` | SYS |
| 12 | `10_auditoria.sql` | SYS |
| 13 | `11_cifrado.sql` | `SC_APP` |
| 14 | `12_monitoreo.sql` | `SC_APP` / SYS |
| 15 | `13_correcciones_mv.sql` | `SC_APP` |
| 16 | `14_pruebas_integridad.sql` | `SC_APP` |
| 17 | `15_prueba_carga.sql` (solo prod) | `SC_APP` |
| 18 | `16_optimizacion_consultas.sql` | `SC_APP` |
| 19 | `17_monitoreo_final.sql` | SYS |

Plan de respaldo y recuperación: [`docs/BACKUP-RECOVERY.md`](docs/BACKUP-RECOVERY.md) (`scripts/vm/backup_hot.sh`).

Salidas reales de cada script (`EXPLAIN PLAN`, conteos de validación, etc.): [`docs/evidencia/`](docs/evidencia/).

## Esquema resumido

**Dominios:** catálogo, personal (sedes/clientes/empleados), inventario, ventas, proveedores, promociones.

**Tablespaces:** `TS_CATALOGO`, `TS_PERSONAL`, `TS_INVENTARIO`, `TS_VENTAS`, `TS_PROVEEDORES`, `TS_PROMOCIONES`.

**Usuarios:** `SC_APP` (aplicación), `SC_REPORT` (solo lectura en prod), `SC_AUDITOR` (auditoría). Roles: `SC_ROL_OPERADOR`, `SC_ROL_REPORTES`, `SC_ROL_AUDITOR`. Perfil de contraseñas: `SC_PERFIL_APP`.
