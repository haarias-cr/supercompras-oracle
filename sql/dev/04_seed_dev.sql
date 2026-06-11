-- ============================================================
--  SuperCompras — Datos de prueba (PDB_SCDEV)
--  Ejecutar como SC_APP
-- ============================================================

INSERT INTO categorias (nombre_categoria, descripcion) VALUES
    ('Lácteos', 'Leche, queso, yogur');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES
    ('Abarrotes', 'Arroz, frijoles, enlatados');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES
    ('Bebidas', 'Jugos, gaseosas, agua');
INSERT INTO categorias (nombre_categoria, descripcion) VALUES
    ('Limpieza', 'Detergentes y desinfectantes');

INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SuperCompras Escazú', 'Centro Comercial Multiplaza, Escazú', '2220-1100');
INSERT INTO sedes (nombre, direccion, telefono) VALUES
    ('SuperCompras Heredia', 'Av. Central, Heredia', '2237-4400');

INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-LAC-001', 'Leche entera 1L', 'Leche pasteurizada', 850, 1);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-LAC-002', 'Queso Turrialba 500g', 'Queso semiduro', 3200, 1);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-ABR-001', 'Arroz CR 2kg', 'Arroz blanco', 2100, 2);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-ABR-002', 'Frijoles negros 900g', 'Frijoles secos', 1450, 2);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-BEB-001', 'Jugo naranja 1L', '100% natural', 1800, 3);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-BEB-002', 'Agua mineral 600ml', 'Sin gas', 650, 3);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-LIM-001', 'Detergente líquido 1L', 'Ropa de color', 2900, 4);
INSERT INTO productos (codigo, nombre, descripcion, precio, id_categoria) VALUES
    ('SC-LIM-002', 'Cloro 1L', 'Desinfectante', 1200, 4);

INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Laura Méndez', 'laura.mendez@email.cr', '8888-1001', 'San José');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Roberto Solís', 'roberto.solis@email.cr', '8888-1002', 'Escazú');
INSERT INTO clientes (nombre, email, telefono, direccion) VALUES
    ('Ana Chaves', 'ana.chaves@email.cr', '8888-1003', 'Heredia');

INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('María González', 'Cajera', DATE '2024-03-01', 'mgonzalez@supercompras.cr', 'MGONZALEZ', 1);
INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Carlos Ramírez', 'Supervisor', DATE '2023-06-15', 'cramirez@supercompras.cr', 'CRAMIREZ', 1);
INSERT INTO empleados (nombre, puesto, fecha_contratacion, contacto, usuario_oracle, id_sede) VALUES
    ('Valeria Mora', 'Cajera', DATE '2025-01-10', 'vmora@supercompras.cr', 'VMORA', 2);

INSERT INTO metodos_pago (nombre) VALUES ('Efectivo');
INSERT INTO metodos_pago (nombre) VALUES ('Tarjeta débito');
INSERT INTO metodos_pago (nombre) VALUES ('Tarjeta crédito');
INSERT INTO metodos_pago (nombre) VALUES ('SINPE móvil');

INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (1, 1, 120, 20, 300, 'A-01');
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (1, 2, 45, 10, 150, 'A-02');
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (1, 3, 8, 15, 200, 'B-01');
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (2, 1, 90, 20, 300, 'A-01');
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (2, 5, 60, 10, 150, 'C-01');
INSERT INTO inventario (id_sede, id_producto, cantidad, umbral_min, umbral_max, ubicacion_bodega) VALUES
    (2, 7, 3, 10, 100, 'D-01');

INSERT INTO proveedores (nombre, contacto, terminos_contrato) VALUES
    ('Lácteos del Valle S.A.', 'ventas@lacteosvalle.cr', 'Pago 30 días');
INSERT INTO proveedores (nombre, contacto, terminos_contrato) VALUES
    ('Distribuidora CR Foods', 'compras@crfoods.cr', 'Pago 15 días');

INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra) VALUES (1, 1, 620);
INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra) VALUES (2, 1, 2400);
INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra) VALUES (3, 2, 1650);
INSERT INTO producto_proveedor (id_producto, id_proveedor, precio_compra) VALUES (4, 2, 1100);

INSERT INTO promociones (nombre, tipo_descuento, valor_descuento, fecha_inicio, fecha_fin, condiciones) VALUES
    ('Semana lácteos', 'PORCENTAJE', 10, DATE '2026-06-01', DATE '2026-06-30', 'Mínimo 2 unidades');
INSERT INTO promociones (nombre, tipo_descuento, valor_descuento, fecha_inicio, fecha_fin, condiciones) VALUES
    ('Descuento limpieza', 'MONTO_FIJO', 500, DATE '2026-06-10', DATE '2026-06-20', 'Un producto por ticket');

INSERT INTO promocion_producto (id_promocion, id_producto) VALUES (1, 1);
INSERT INTO promocion_producto (id_promocion, id_producto) VALUES (1, 2);
INSERT INTO promocion_producto (id_promocion, id_producto) VALUES (2, 7);

INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-05 09:15:00', 1, 1, 1, 2, 4900);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-05 11:30:00', 2, 1, 1, 1, 3550);
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total) VALUES
    (TIMESTAMP '2026-06-06 16:45:00', 3, 3, 2, 4, 2450);

INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (1, 1, 2, 850, 1700);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (1, 2, 1, 3200, 3200);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (2, 3, 1, 2100, 2100);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (2, 4, 1, 1450, 1450);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (3, 5, 1, 1800, 1800);
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal) VALUES
    (3, 6, 1, 650, 650);

INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede, cantidad, observacion) VALUES
    (TIMESTAMP '2026-06-05 09:14:00', 'SALIDA', 1, 1, 2, 'Venta #1');
INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede, cantidad, observacion) VALUES
    (TIMESTAMP '2026-06-05 09:14:00', 'SALIDA', 2, 1, 1, 'Venta #1');
INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede, cantidad, observacion) VALUES
    (TIMESTAMP '2026-06-04 08:00:00', 'ENTRADA', 3, 1, 50, 'Recepción proveedor');

COMMIT;
PROMPT Datos de desarrollo cargados (2 sedes, 8 productos).
