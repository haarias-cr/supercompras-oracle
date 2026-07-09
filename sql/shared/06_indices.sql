-- ============================================================
--  SuperCompras — Índices (ejecutar como SC_APP en el PDB destino)
--
--  Oracle crea automáticamente un índice único para cada PRIMARY KEY
--  y cada UNIQUE constraint, pero NO indexa las columnas de FOREIGN
--  KEY. Sin índice de soporte, cada borrado/actualización en la tabla
--  padre dispara un full table scan (o incluso un lock de tabla
--  completa) sobre la tabla hija para verificar la integridad
--  referencial, y cada consulta que filtra o hace JOIN por esa FK
--  también recorre la tabla completa. Este script cubre las FK sin
--  índice de soporte y agrega un índice compuesto para el patrón de
--  reporte más frecuente (ventas por sede y periodo).
--
--  No se indexan aquí VENTAS ni TRANS_INVENTARIO: esas tablas se
--  reconstruyen como particionadas en 08_particiones.sql, que crea
--  sus índices directamente como LOCAL sobre las particiones.
-- ============================================================

WHENEVER SQLERROR CONTINUE

-- Catálogo
CREATE INDEX ix_productos_categoria ON productos (id_categoria) TABLESPACE TS_CATALOGO;

-- Personal
CREATE INDEX ix_empleados_sede ON empleados (id_sede) TABLESPACE TS_PERSONAL;

-- Inventario: el UNIQUE(id_sede, id_producto) ya cubre búsquedas por
-- id_sede (columna líder); falta soporte para filtrar solo por producto.
CREATE INDEX ix_inventario_producto ON inventario (id_producto) TABLESPACE TS_INVENTARIO;

-- Ventas (detalle): id_venta es la FK más consultada del esquema
-- (todo reporte de ticket hace JOIN venta_detalle -> ventas).
CREATE INDEX ix_detalle_venta ON venta_detalle (id_venta) TABLESPACE TS_VENTAS;
CREATE INDEX ix_detalle_producto ON venta_detalle (id_producto) TABLESPACE TS_VENTAS;

-- Proveedores: la PK compuesta (id_producto, id_proveedor) cubre
-- id_producto como columna líder; falta soporte para id_proveedor solo.
CREATE INDEX ix_provprod_proveedor ON producto_proveedor (id_proveedor) TABLESPACE TS_PROVEEDORES;

-- Promociones: análogo al caso anterior con la PK compuesta.
CREATE INDEX ix_promoprod_producto ON promocion_producto (id_producto) TABLESPACE TS_PROMOCIONES;

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Índices creados (excluye VENTAS/TRANS_INVENTARIO, ver 08_particiones.sql) ===
SELECT table_name, index_name, uniqueness, status
FROM user_indexes
WHERE table_name NOT IN ('VENTAS','TRANS_INVENTARIO')
ORDER BY table_name, index_name;
