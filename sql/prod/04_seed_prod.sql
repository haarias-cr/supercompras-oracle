-- ============================================================
--  SuperCompras — Datos simulados producción (PDB_SCPROD)
--  Ejecutar como SC_APP tras scripts shared en PDB_SCPROD
--  (Re-ejecutar 01_tablespaces con CONTAINER = PDB_SCPROD
--   y contraseña ScProd2026 para sc_app)
-- ============================================================

INSERT INTO categorias (nombre_categoria, descripcion) VALUES ('Lácteos', 'Leche y derivados');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES ('Abarrotes', 'Granos y enlatados');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES ('Bebidas', 'Gaseosas y jugos');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES ('Limpieza', 'Hogar');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES ('Panadería', 'Pan y repostería');

INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SC San José Centro', 'Av. 2, San José', '2221-5000');
INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SC Escazú', 'Multiplaza Escazú', '2220-1100');
INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SC Heredia', 'Heredia centro', '2237-4400');
INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SC Cartago', 'Cartago centro', '2551-2200');

INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-L-001', 'Leche 1L', 'Entera', 850, 1);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-L-002', 'Yogur natural', '500g', 980, 1);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-A-001', 'Arroz 2kg', 'Blanco', 2100, 2);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-A-002', 'Atún lata', '170g', 1350, 2);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-B-001', 'Cola 2L', 'Gaseosa', 2200, 3);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-B-002', 'Agua 600ml', 'Mineral', 650, 3);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-P-001', 'Pan blanco', 'Unidad', 1200, 5);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-P-002', 'Galletas', 'Paquete', 1800, 5);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-C-001', 'Detergente 1L', 'Líquido', 2900, 4);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-C-002', 'Cloro 1L', 'Desinfectante', 1200, 4);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-L-003', 'Queso 500g', 'Turrialba', 3200, 1);

INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Cliente A', 'cliente.a@mail.cr', '7000-0001', 'San José');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Cliente B', 'cliente.b@mail.cr', '7000-0002', 'Escazú');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Cliente C', 'cliente.c@mail.cr', '7000-0003', 'Heredia');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Cliente D', 'cliente.d@mail.cr', '7000-0004', 'Cartago');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Cliente E', 'cliente.e@mail.cr', '7000-0005', 'San José');

INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Emp SJO 1', 'Cajero', DATE '2022-01-10', 'e1@sc.cr', 'ESJO1', 1);
INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Emp ESC 1', 'Cajero', DATE '2023-05-20', 'e2@sc.cr', 'EESC1', 2);
INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Emp HER 1', 'Supervisor', DATE '2021-08-01', 'e3@sc.cr', 'EHER1', 3);
INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Emp CAR 1', 'Cajero', DATE '2024-02-14', 'e4@sc.cr', 'ECAR1', 4);

INSERT INTO metodos_pago (nombre) VALUES ('Efectivo');
INSERT INTO metodos_pago (nombre) VALUES ('Tarjeta');
INSERT INTO metodos_pago (nombre) VALUES ('SINPE');

-- Inventario distribuido en 4 sedes (muestra)
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega)
SELECT s.id_sede, p.id_producto,
       MOD(s.id_sede * p.id_producto, 80) + 10,
       15, 400, 'Z-' || MOD(p.id_producto, 9)
FROM sedes s CROSS JOIN productos p
WHERE MOD(s.id_sede + p.id_producto, 3) = 0;

INSERT INTO proveedores (nombre, contacto, terminos_contrato) VALUES
    ('Prov Nacional', 'ventas@prov.cr', '30 días');
INSERT INTO proveedores (nombre, contacto, terminos_contrato) VALUES
    ('Importadora ABC', 'abc@import.cr', '45 días');

INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra)
SELECT id_producto, 1, ROUND(precio * 0.72, 2) FROM productos WHERE id_producto <= 6;
INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra)
SELECT id_producto, 2, ROUND(precio * 0.68, 2) FROM productos WHERE id_producto > 6;

INSERT INTO promociones (nombre, tipo_descuento, valor_descuento, fecha_inicio, fecha_fin, condiciones) VALUES
    ('Junio panadería', 'PORCENTAJE', 15, DATE '2026-06-01', DATE '2026-06-30', 'Válido fines de semana');
INSERT INTO promocion_producto (id_promocion, id_producto) VALUES (1, 7);
INSERT INTO promocion_producto (id_promocion, id_producto) VALUES (1, 8);

INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-01 10:00:00', 1, 1, 1, 2, 5000);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-02 14:30:00', 2, 2, 2, 1, 3300);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-03 09:15:00', 3, 3, 3, 3, 4100);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-04 18:00:00', 4, 4, 4, 2, 2400);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-05 11:00:00', 5, 1, 1, 2, 6200);

INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (1, 1, 3, 850, 2550);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (1, 3, 1, 2100, 2100);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (1, 6, 1, 650, 650);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (2, 5, 1, 2200, 2200);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (2, 7, 1, 1200, 1200);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (3, 11, 1, 3200, 3200);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (3, 4, 1, 1350, 1350);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (4, 6, 2, 650, 1300);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (4, 8, 1, 1800, 1800);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (5, 10, 2, 2900, 5800);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES (5, 2, 1, 980, 980);

COMMIT;
PROMPT Datos de producción simulada cargados (4 sedes, 12 productos).
