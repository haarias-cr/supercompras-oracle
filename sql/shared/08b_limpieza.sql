-- ============================================================
--  SuperCompras — Limpieza post-particionado (ejecutar como SC_APP)
--  Correr SOLO después de validar que los conteos de 08_particiones.sql
--  coinciden entre las tablas *_old y las nuevas particionadas.
-- ============================================================

WHENEVER SQLERROR EXIT SQL.SQLCODE

DROP INDEX ix_detalle_venta_old;
DROP INDEX ix_detalle_producto_old;
DROP TABLE venta_detalle_old PURGE;
DROP TABLE ventas_old PURGE;
DROP TABLE trans_inventario_old PURGE;

PROMPT Tablas antiguas eliminadas. Particionado confirmado.
