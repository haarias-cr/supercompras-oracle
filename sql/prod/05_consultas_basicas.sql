-- ============================================================
--  SuperCompras — Consultas básicas (PDB_SCPROD)
--  Mismas consultas de negocio; datos de mayor volumen
-- ============================================================

PROMPT === 1. Catálogo con categoría ===
SELECT p.codigo, p.nombre, c.nombre_categoria, p.precio
FROM productos p JOIN categorias c ON p.id_categoria = c.id_categoria
ORDER BY p.nombre;

PROMPT === 2. Stock por sede (top 20 filas) ===
SELECT s.nombre AS sede, p.nombre AS producto, i.cantidad
FROM inventario i
JOIN sedes s ON i.id_sede = s.id_sede
JOIN productos p ON i.id_producto = p.id_producto
ORDER BY s.nombre, i.cantidad DESC
FETCH FIRST 20 ROWS ONLY;

PROMPT === 3. Alertas de reabastecimiento ===
SELECT s.nombre, p.codigo, i.cantidad, i.umbral_min
FROM inventario i
JOIN sedes s ON i.id_sede = s.id_sede
JOIN productos p ON i.id_producto = p.id_producto
WHERE i.cantidad < i.umbral_min;

PROMPT === 4. Ventas por sede ===
SELECT s.nombre AS sede, COUNT(v.id_venta) AS num_ventas, SUM(v.total) AS monto
FROM ventas v JOIN sedes s ON v.id_sede = s.id_sede
GROUP BY s.nombre ORDER BY monto DESC;

PROMPT === 5. Ranking productos vendidos ===
SELECT p.nombre, SUM(d.cantidad) AS unidades, SUM(d.subtotal) AS ingresos
FROM venta_detalle d JOIN productos p ON d.id_producto = p.id_producto
GROUP BY p.id_producto, p.nombre ORDER BY ingresos DESC;

PROMPT === 6. Promociones activas ===
SELECT pr.nombre, p.nombre AS producto
FROM promociones pr
JOIN promocion_producto pp ON pr.id_promocion = pp.id_promocion
JOIN productos p ON pp.id_producto = p.id_producto
WHERE SYSDATE BETWEEN pr.fecha_inicio AND pr.fecha_fin;
