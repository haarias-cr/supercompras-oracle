# Instancias de desarrollo y producción — SuperCompras

## Decisión de diseño

Se usa **un CDB** con **dos PDB** pluggables. Cada PDB aísla tablespaces, usuarios y datos, aproximando dos entornos sin duplicar el consumo de memoria de dos CDB completos.

| Componente | PDB_SCDEV (desarrollo) | PDB_SCPROD (producción simulada) |
|------------|------------------------|----------------------------------|
| **Propósito** | Pruebas DDL/DML | Datos estables, consultas de negocio |
| **Usuario app** | `SC_APP` | `SC_APP` |
| **Usuario lectura** | — | `SC_REPORT` |
| **Tablespaces** | Seis dominios (catálogo, personal, inventario, ventas, proveedores, promociones) | Misma estructura |
| **Tamaño inicial** | 50 MB por tablespace | 100 MB por tablespace |
| **Datos** | 2 sedes | 4 sedes |
| **Archive log** | OFF (documentado) | ON (documentado para fases de backup) |
| **Service name** | `XEPDB1` (equiv. `PDB_SCDEV`) | `PDB_SCPROD` |

> En Oracle XE, el PDB de desarrollo usa **XEPDB1**. **PDB_SCPROD** se crea con `scripts/vm/setup_on_vm.sh`.

## Creación de PDB (SYSDBA)

```sql
CREATE PLUGGABLE DATABASE PDB_SCPROD
  ADMIN USER pdb_admin IDENTIFIED BY "<password_admin>";
ALTER PLUGGABLE DATABASE PDB_SCPROD OPEN;
ALTER PLUGGABLE DATABASE ALL SAVE STATE;
```

Si la VM no admite multitenancy, replicar la estructura con dos usuarios propietarios en un único PDB.

## Avance 2: volumen sintético en producción

`sql/prod/06_volumen_sintetico.sql` agrega ~3000 ventas, ~5950 líneas de
detalle y ~1800 movimientos de inventario a `PDB_SCPROD`, distribuidos en los
últimos 18 meses. Es necesario para que índices y particiones (ver
`sql/shared/06_indices.sql` y `sql/shared/08_particiones.sql`) tengan un
volumen de datos realista sobre el cual medir su efecto. `XEPDB1` (dev) se
mantiene con el seed original y pequeño.

## Validación rápida

```sql
SELECT name, open_mode FROM v$pdbs;
SELECT tablespace_name, status FROM user_tablespaces;
SELECT COUNT(*) FROM sedes;
```
