-- Roles y permisos (conectar directo al PDB como SYS)
WHENEVER SQLERROR EXIT SQL.SQLCODE

BEGIN EXECUTE IMMEDIATE 'CREATE ROLE sc_rol_operador'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1921 THEN RAISE; END IF; END;
/
BEGIN EXECUTE IMMEDIATE 'CREATE ROLE sc_rol_reportes'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1921 THEN RAISE; END IF; END;
/

GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.sedes TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.categorias TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.productos TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.clientes TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.empleados TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.inventario TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.trans_inventario TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.metodos_pago TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.ventas TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.venta_detalle TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.proveedores TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.producto_proveedor TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.promociones TO sc_rol_operador;
GRANT SELECT, INSERT, UPDATE, DELETE ON sc_app.promocion_producto TO sc_rol_operador;

GRANT SELECT ON sc_app.sedes TO sc_rol_reportes;
GRANT SELECT ON sc_app.productos TO sc_rol_reportes;
GRANT SELECT ON sc_app.inventario TO sc_rol_reportes;
GRANT SELECT ON sc_app.ventas TO sc_rol_reportes;
GRANT SELECT ON sc_app.venta_detalle TO sc_rol_reportes;
GRANT SELECT ON sc_app.promociones TO sc_rol_reportes;

BEGIN
  EXECUTE IMMEDIATE 'CREATE USER sc_report IDENTIFIED BY ScReport2026 DEFAULT TABLESPACE TS_CATALOGO TEMPORARY TABLESPACE TEMP';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1920 THEN RAISE; END IF;
END;
/

GRANT CREATE SESSION TO sc_report;
GRANT sc_rol_reportes TO sc_report;

PROMPT Roles configurados.
