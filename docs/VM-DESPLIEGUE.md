# SuperCompras — Despliegue en VM lab

Oracle XE se ejecuta en **Podman** (contenedor `supercompras-xe`).

## Requisitos

- Acceso SSH a la VM del laboratorio
- Podman instalado
- Carpeta del proyecto en `~/supercompras-oracle/`

## Pasos

### 1. Copiar archivos a la VM

```bash
scp -r sql/ <usuario>@<vm-host>:~/supercompras-oracle/
scp -r scripts/vm/ <usuario>@<vm-host>:~/supercompras-oracle/scripts/
```

### 2. Ejecutar setup

```bash
cd ~/supercompras-oracle
export ORACLE_PASSWORD="<contraseña_sys_contenedor>"
chmod +x scripts/vm/setup_on_vm.sh
bash scripts/vm/setup_on_vm.sh
```

La primera ejecución descarga la imagen Oracle (~1.5 GB).

### 3. Re-ejecutar solo SQL

```bash
SQL_ONLY=1 bash scripts/vm/setup_on_vm.sh
```

## Conexiones

| Entorno | Service | Usuario Oracle |
|---------|---------|----------------|
| Desarrollo | `XEPDB1` | `sc_app` |
| Producción simulada | `PDB_SCPROD` | `sc_app` |
| Solo lectura (prod) | `PDB_SCPROD` | `sc_report` |

```bash
podman exec -it supercompras-xe sqlplus sc_app/<password>@localhost/XEPDB1
```

## Nomenclatura dev/prod

**PDB_SCDEV** es el nombre lógico del entorno de desarrollo.
En Oracle XE se implementa como **XEPDB1** (PDB por defecto).
**PDB_SCPROD** se crea con `CREATE PLUGGABLE DATABASE`.

## Validación

```bash
podman exec supercompras-xe bash -lc \
  "echo \"SELECT COUNT(*) FROM sc_app.sedes;\" | sqlplus -s sc_app/<password>@localhost/XEPDB1"
```

Resultado esperado: **2** sedes en dev, **4** en prod.

## Notas técnicas

- No usar `ORACLE_DATABASE=XE` en Podman (ORA-65149).
- `PDB_SCPROD` requiere `FILE_NAME_CONVERT` al crear.
- Conectar al PDB directamente (`@localhost/XEPDB1`).
- Datafiles con prefijo `{PDB}_ts_*` para evitar colisiones entre PDBs.
