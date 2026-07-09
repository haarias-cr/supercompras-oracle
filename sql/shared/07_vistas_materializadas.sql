-- ============================================================
--  SuperCompras — Vistas materializadas (ejecutar como SC_APP)
--
--  Estrategia preliminar de desnormalización: en vez de recalcular
--  agregaciones de ventas e inventario en cada consulta (varios JOIN
--  + GROUP BY sobre tablas que ya crecieron a miles de filas), se
--  precomputan y almacenan físicamente en dos vistas materializadas.
-- ============================================================

WHENEVER SQLERROR CONTINUE

-- ------------------------------------------------------------
--  MV_STOCK_TOTAL_PRODUCTO
--  Denormaliza el stock disperso por sede en INVENTARIO a un total
--  por producto. Log de MV con ROWID + SEQUENCE habilita REFRESH
--  FAST (solo aplica el delta de INVENTARIO, no recalcula todo).
-- ------------------------------------------------------------
CREATE MATERIALIZED VIEW LOG ON inventario
  WITH ROWID, SEQUENCE (id_producto, cantidad)
  INCLUDING NEW VALUES;

CREATE MATERIALIZED VIEW mv_stock_total_producto
  BUILD IMMEDIATE
  REFRESH FAST ON DEMAND
  AS
  SELECT id_producto,
         SUM(cantidad)   AS stock_total,
         COUNT(*)        AS num_sedes,
         COUNT(cantidad) AS cnt_cantidad
  FROM inventario
  GROUP BY id_producto;

CREATE UNIQUE INDEX ix_mv_stock_producto ON mv_stock_total_producto (id_producto);

-- ------------------------------------------------------------
--  MV_VENTAS_PRODUCTO_SEDE
--  Denormaliza ventas + venta_detalle + productos + sedes en una
--  sola fila por (sede, producto) con unidades e ingresos. Al ser
--  un join de 4 tablas con agregación, el refresco rápido exigiría
--  logs de MV en las cuatro tablas base con columnas de join —
--  se documenta REFRESH COMPLETE ON DEMAND como estrategia
--  preliminar; el paso siguiente (fase de optimización) es agregar
--  los MV logs necesarios para habilitar FAST REFRESH también aquí.
-- ------------------------------------------------------------
CREATE MATERIALIZED VIEW mv_ventas_producto_sede
  BUILD IMMEDIATE
  REFRESH COMPLETE ON DEMAND
  AS
  SELECT v.id_sede, s.nombre AS sede,
         d.id_producto, p.codigo, p.nombre AS producto,
         SUM(d.cantidad)          AS unidades_vendidas,
         SUM(d.subtotal)          AS ingresos,
         COUNT(DISTINCT v.id_venta) AS num_ventas
  FROM ventas v
  JOIN venta_detalle d ON d.id_venta = v.id_venta
  JOIN productos p     ON p.id_producto = d.id_producto
  JOIN sedes s         ON s.id_sede = v.id_sede
  GROUP BY v.id_sede, s.nombre, d.id_producto, p.codigo, p.nombre;

CREATE INDEX ix_mv_ventas_sede ON mv_ventas_producto_sede (id_sede);
CREATE INDEX ix_mv_ventas_producto ON mv_ventas_producto_sede (id_producto);

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Vistas materializadas creadas ===
SELECT mview_name, refresh_mode, refresh_method, staleness, last_refresh_type
FROM user_mviews ORDER BY mview_name;

PROMPT === Muestra MV_STOCK_TOTAL_PRODUCTO (top 5) ===
SELECT * FROM mv_stock_total_producto FETCH FIRST 5 ROWS ONLY;

PROMPT === Muestra MV_VENTAS_PRODUCTO_SEDE (top 5 por ingresos) ===
SELECT * FROM mv_ventas_producto_sede ORDER BY ingresos DESC FETCH FIRST 5 ROWS ONLY;
