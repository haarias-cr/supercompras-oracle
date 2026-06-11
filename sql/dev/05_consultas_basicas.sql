-- ============================================================
--  SuperCompras — Consultas básicas (PDB_SCDEV)
--  Ejecutar como SC_APP
-- ============================================================

PROMPT === 1. Catálogo con categoría ===
SELECT
    p.codigo,
    p.nombre,
    c.nombre_categoria AS categoria,
    p.precio
FROM productos p
JOIN categorias c ON p.id_categoria = c.id_categoria
ORDER BY c.nombre_categoria, p.nombre;

PROMPT === 2. Stock por sede ===
SELECT
    s.nombre AS sede,
    p.codigo,
    p.nombre AS producto,
    i.cantidad,
    i.ubicacion_bodega
FROM inventario i
JOIN sedes s ON i.id_sede = s.id_sede
JOIN productos p ON i.id_producto = p.id_producto
ORDER BY s.nombre, p.nombre;

PROMPT === 3. Productos bajo umbral mínimo ===
SELECT
    s.nombre AS sede,
    p.codigo,
    p.nombre AS producto,
    i.cantidad,
    i.umbral_min
FROM inventario i
JOIN sedes s ON i.id_sede = s.id_sede
JOIN productos p ON i.id_producto = p.id_producto
WHERE i.cantidad < i.umbral_min
ORDER BY s.nombre;

PROMPT === 4. Ventas con cliente, empleado y sede ===
SELECT
    v.id_venta,
    v.fecha_hora,
    NVL(cl.nombre, 'Cliente general') AS cliente,
    e.nombre AS empleado,
    s.nombre AS sede,
    m.nombre AS metodo_pago,
    v.total
FROM ventas v
JOIN empleados e ON v.id_empleado = e.id_empleado
JOIN sedes s ON v.id_sede = s.id_sede
JOIN metodos_pago m ON v.id_metodo = m.id_metodo
LEFT JOIN clientes cl ON v.id_cliente = cl.id_cliente
ORDER BY v.fecha_hora DESC;

PROMPT === 5. Detalle de venta ===
SELECT
    v.id_venta,
    p.codigo,
    p.nombre AS producto,
    d.cantidad,
    d.precio_unitario,
    d.subtotal
FROM venta_detalle d
JOIN ventas v ON d.id_venta = v.id_venta
JOIN productos p ON d.id_producto = p.id_producto
WHERE v.id_venta = 1
ORDER BY d.id_detalle;

PROMPT === 6. Productos más vendidos ===
SELECT
    p.codigo,
    p.nombre,
    SUM(d.cantidad) AS unidades_vendidas,
    SUM(d.subtotal) AS ingreso_total
FROM venta_detalle d
JOIN productos p ON d.id_producto = p.id_producto
GROUP BY p.id_producto, p.codigo, p.nombre
ORDER BY unidades_vendidas DESC;

PROMPT === 7. Proveedores por producto ===
SELECT
    p.codigo,
    p.nombre AS producto,
    pr.nombre AS proveedor,
    pp.precio_compra,
    pr.terminos_contrato
FROM producto_proveedor pp
JOIN productos p ON pp.id_producto = p.id_producto
JOIN proveedores pr ON pp.id_proveedor = pr.id_proveedor
ORDER BY p.nombre;

PROMPT === 8. Promociones vigentes ===
SELECT
    pr.nombre AS promocion,
    pr.tipo_descuento,
    pr.valor_descuento,
    p.codigo,
    p.nombre AS producto
FROM promociones pr
JOIN promocion_producto pp ON pr.id_promocion = pp.id_promocion
JOIN productos p ON pp.id_producto = p.id_producto
WHERE SYSDATE BETWEEN pr.fecha_inicio AND pr.fecha_fin
ORDER BY pr.nombre, p.nombre;

PROMPT === 9. Integridad referencial (debe ser 0) ===
SELECT COUNT(*) AS huerfanos_detalle
FROM venta_detalle d
LEFT JOIN ventas v ON d.id_venta = v.id_venta
WHERE v.id_venta IS NULL;
