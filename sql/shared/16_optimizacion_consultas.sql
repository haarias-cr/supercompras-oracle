-- ============================================================
--  SuperCompras — Análisis y optimización de consultas
--  Ejecutar como SC_APP en PDB_SCPROD
--
--  Dos optimizaciones medidas con AUTOTRACE (E/S lógica real):
--  1) Query rewrite: el reporte agregado de ventas por producto y
--     sede se reescribe automáticamente contra la vista materializada
--     (habilitada en 13_correcciones_mv.sql) en lugar de unir y
--     agregar las cuatro tablas base en cada ejecución.
--  2) Predicados sargables: TRUNC(fecha_hora) impide usar la poda de
--     particiones y los índices; reescribir el filtro como rango
--     equivalente restituye ambos.
--  Se cierra validando que la poda de particiones y el índice
--  compuesto siguen operando con el volumen final de datos.
-- ============================================================

SET LINESIZE 150 PAGESIZE 100 SERVEROUTPUT ON
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

-- La MV debe estar fresca para que el optimizador pueda reescribir
EXEC DBMS_MVIEW.REFRESH('MV_VENTAS_PRODUCTO_SEDE', 'F')

PROMPT === 1a. Reporte agregado SIN query rewrite (une las 4 tablas base) ===
ALTER SESSION SET QUERY_REWRITE_ENABLED = FALSE;
SET AUTOTRACE TRACEONLY
SELECT v.id_sede, s.nombre AS sede, d.id_producto, p.codigo, p.nombre AS producto,
       SUM(d.cantidad) AS unidades_vendidas, SUM(d.subtotal) AS ingresos
FROM ventas v, venta_detalle d, productos p, sedes s
WHERE d.id_venta    = v.id_venta
  AND p.id_producto = d.id_producto
  AND s.id_sede     = v.id_sede
GROUP BY v.id_sede, s.nombre, d.id_producto, p.codigo, p.nombre;
SET AUTOTRACE OFF

PROMPT === 1b. La misma consulta CON query rewrite (usa la MV) ===
ALTER SESSION SET QUERY_REWRITE_ENABLED = TRUE;
SET AUTOTRACE TRACEONLY
SELECT v.id_sede, s.nombre AS sede, d.id_producto, p.codigo, p.nombre AS producto,
       SUM(d.cantidad) AS unidades_vendidas, SUM(d.subtotal) AS ingresos
FROM ventas v, venta_detalle d, productos p, sedes s
WHERE d.id_venta    = v.id_venta
  AND p.id_producto = d.id_producto
  AND s.id_sede     = v.id_sede
GROUP BY v.id_sede, s.nombre, d.id_producto, p.codigo, p.nombre;
SET AUTOTRACE OFF

PROMPT === 2a. Predicado NO sargable: TRUNC(fecha_hora) recorre TODAS las particiones ===
SET AUTOTRACE TRACEONLY
SELECT id_venta, fecha_hora, id_sede, total
FROM ventas
WHERE TRUNC(fecha_hora) = DATE '2026-08-10';
SET AUTOTRACE OFF

PROMPT === 2b. Predicado sargable equivalente: rango explicito, poda a UNA particion ===
SET AUTOTRACE TRACEONLY
SELECT id_venta, fecha_hora, id_sede, total
FROM ventas
WHERE fecha_hora >= TIMESTAMP '2026-08-10 00:00:00'
  AND fecha_hora <  TIMESTAMP '2026-08-11 00:00:00';
SET AUTOTRACE OFF

PROMPT === 3. Validacion final: indice compuesto + poda con el volumen completo ===
SET AUTOTRACE TRACEONLY
SELECT COUNT(*) AS ventas_sede, SUM(total) AS ingresos
FROM ventas
WHERE id_sede = 2
  AND fecha_hora >= TIMESTAMP '2026-08-01 00:00:00'
  AND fecha_hora <  TIMESTAMP '2026-09-01 00:00:00';
SET AUTOTRACE OFF
