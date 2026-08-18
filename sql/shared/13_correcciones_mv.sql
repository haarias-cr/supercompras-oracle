-- ============================================================
--  SuperCompras — Correcciones sobre avances previos
--  Ejecutar como SC_APP en PDB_SCPROD (aplica igual en XEPDB1)
--
--  El Avance 2 dejó MV_VENTAS_PRODUCTO_SEDE con REFRESH COMPLETE y
--  documentó como pendiente habilitar el refresco rápido. Dos cosas
--  lo bloqueaban: (1) faltaban los logs de MV en las cuatro tablas
--  base y (2) la MV usaba COUNT(DISTINCT), agregación que Oracle no
--  soporta en MVs de refresco rápido. Se recrea la vista sin esa
--  columna, con los contadores auxiliares que exige el refresco
--  rápido (COUNT(*) y COUNT(col) por cada SUM) y con ENABLE QUERY
--  REWRITE para que el optimizador pueda reescribir consultas
--  agregadas contra la MV (ver 16_optimizacion_consultas.sql).
-- ============================================================

SET LINESIZE 150 PAGESIZE 100 SERVEROUTPUT ON
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

WHENEVER SQLERROR CONTINUE

PROMPT === 1. Logs de MV sobre las cuatro tablas base ===
CREATE MATERIALIZED VIEW LOG ON ventas
  WITH ROWID, SEQUENCE (id_venta, id_sede)
  INCLUDING NEW VALUES;

CREATE MATERIALIZED VIEW LOG ON venta_detalle
  WITH ROWID, SEQUENCE (id_venta, id_producto, cantidad, subtotal)
  INCLUDING NEW VALUES;

CREATE MATERIALIZED VIEW LOG ON productos
  WITH ROWID, SEQUENCE (id_producto, codigo, nombre)
  INCLUDING NEW VALUES;

CREATE MATERIALIZED VIEW LOG ON sedes
  WITH ROWID, SEQUENCE (id_sede, nombre)
  INCLUDING NEW VALUES;

PROMPT === 2. Recrear la MV con refresco rapido y query rewrite ===
DROP MATERIALIZED VIEW mv_ventas_producto_sede;

CREATE MATERIALIZED VIEW mv_ventas_producto_sede
  BUILD IMMEDIATE
  REFRESH FAST ON DEMAND
  ENABLE QUERY REWRITE
  AS
  SELECT v.id_sede, s.nombre AS sede,
         d.id_producto, p.codigo, p.nombre AS producto,
         SUM(d.cantidad)   AS unidades_vendidas,
         COUNT(d.cantidad) AS cnt_cantidad,
         SUM(d.subtotal)   AS ingresos,
         COUNT(d.subtotal) AS cnt_subtotal,
         COUNT(*)          AS num_lineas
  FROM ventas v, venta_detalle d, productos p, sedes s
  WHERE d.id_venta    = v.id_venta
    AND p.id_producto = d.id_producto
    AND s.id_sede     = v.id_sede
  GROUP BY v.id_sede, s.nombre, d.id_producto, p.codigo, p.nombre;

CREATE INDEX ix_mv_ventas_sede ON mv_ventas_producto_sede (id_sede);
CREATE INDEX ix_mv_ventas_producto ON mv_ventas_producto_sede (id_producto);

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === 3. Verificacion: ambas MV quedan con metodo FAST ===
SELECT mview_name, refresh_mode, refresh_method, staleness, rewrite_enabled
FROM user_mviews ORDER BY mview_name;

PROMPT === 4. Demostracion: una venta nueva y refresco rapido ===
DECLARE
  v_sede    sedes.id_sede%TYPE;
  v_prod    productos.id_producto%TYPE;
  v_precio  productos.precio%TYPE;
  v_emp     empleados.id_empleado%TYPE;
  v_met     metodos_pago.id_metodo%TYPE;
  v_id      ventas.id_venta%TYPE;
  v_antes   NUMBER;
  v_despues NUMBER;
  t0        NUMBER;
BEGIN
  SELECT MIN(id_sede) INTO v_sede FROM sedes;
  SELECT MIN(id_producto) INTO v_prod FROM productos;
  SELECT precio INTO v_precio FROM productos WHERE id_producto = v_prod;
  SELECT MIN(id_empleado) INTO v_emp FROM empleados WHERE id_sede = v_sede;
  SELECT MIN(id_metodo) INTO v_met FROM metodos_pago;

  SELECT NVL(MAX(unidades_vendidas), 0) INTO v_antes
  FROM mv_ventas_producto_sede
  WHERE id_sede = v_sede AND id_producto = v_prod;

  -- Venta de 3 unidades con fecha dentro del rango ya particionado
  INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
  VALUES (TIMESTAMP '2026-07-05 10:30:00', NULL, v_emp, v_sede, v_met, 3 * v_precio)
  RETURNING id_venta INTO v_id;

  INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
  VALUES (v_id, v_prod, 3, v_precio, 3 * v_precio);
  COMMIT;

  t0 := DBMS_UTILITY.GET_TIME;
  DBMS_MVIEW.REFRESH('MV_VENTAS_PRODUCTO_SEDE', 'F');
  DBMS_OUTPUT.PUT_LINE('Refresco FAST aplicado en '
    || (DBMS_UTILITY.GET_TIME - t0) || ' centisegundos');

  SELECT unidades_vendidas INTO v_despues
  FROM mv_ventas_producto_sede
  WHERE id_sede = v_sede AND id_producto = v_prod;

  DBMS_OUTPUT.PUT_LINE('Unidades vendidas (sede ' || v_sede || ', producto '
    || v_prod || '): antes=' || v_antes || ', despues=' || v_despues);
END;
/

PROMPT === 5. El ultimo refresco debe registrarse como FAST ===
SELECT mview_name, last_refresh_type, staleness
FROM user_mviews WHERE mview_name = 'MV_VENTAS_PRODUCTO_SEDE';
