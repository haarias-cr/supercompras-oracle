# SuperCompras — Avance 1

**Administración de Base de Datos** · Universidad Fidelitas · Cuatrimestre II 2026

---

## ¿Qué es este proyecto?

**SuperCompras** es una cadena de supermercados ficticia. Este repositorio contiene el **Avance 1** del trabajo final: el diseño e implementación inicial de su base de datos **Oracle**, lista para inventario multisede, ventas, proveedores y promociones.

No es una aplicación web: es la **capa de datos** — tablas, tablespaces, usuarios, dos entornos (desarrollo y producción simulada) y consultas SQL de recuperación.

## ¿Qué incluye?

| Componente | Descripción |
|------------|-------------|
| **Esquema 3FN** | 14 tablas normalizadas (catálogo, personal, inventario, ventas, proveedores, promociones) |
| **Tablespaces** | 6 tablespaces por dominio de negocio |
| **Dev / Prod** | Dos PDB: `XEPDB1` (desarrollo) y `PDB_SCPROD` (producción simulada) |
| **Consultas** | SELECT con JOINs, filtros y agregaciones sobre datos de prueba |
| **Diagramas** | ER, mapa de arquitectura y flujo venta → inventario (`fig1`–`fig3`) |

## Estructura del repositorio

```
supercompras-oracle/
├── sql/
│   ├── shared/     → Tablespaces, DDL, roles
│   ├── dev/        → Seeds y consultas (desarrollo)
│   └── prod/       → Seeds y consultas (producción)
├── docs/           → Instancias dev/prod y despliegue en VM
├── scripts/vm/     → setup_on_vm.sh (Oracle XE en Podman)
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

Detalle completo en [`docs/VM-DESPLIEGUE.md`](docs/VM-DESPLIEGUE.md).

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

## Esquema resumido

**Dominios:** catálogo, personal (sedes/clientes/empleados), inventario, ventas, proveedores, promociones.

**Tablespaces:** `TS_CATALOGO`, `TS_PERSONAL`, `TS_INVENTARIO`, `TS_VENTAS`, `TS_PROVEEDORES`, `TS_PROMOCIONES`.

**Usuarios:** `SC_APP` (aplicación), `SC_REPORT` (solo lectura en prod), roles `SC_ROL_OPERADOR` y `SC_ROL_REPORTES`.
