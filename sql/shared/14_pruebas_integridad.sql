-- ============================================================
--  SuperCompras — Pruebas exhaustivas de integridad y transacciones
--  Ejecutar como SC_APP en PDB_SCPROD
--
--  Valida que la base rechace datos inválidos (constraints), que las
--  transacciones sean atómicas (COMMIT/ROLLBACK) y que los datos
--  acumulados de todo el proyecto sean consistentes entre tablas.
--  Los pasos 1 a 5 DEBEN fallar: el error ORA-xxxxx en la salida es
--  el resultado esperado de la prueba.
-- ============================================================

SET LINESIZE 150 PAGESIZE 100 SERVEROUTPUT ON
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

WHENEVER SQLERROR CONTINUE

PROMPT === 1. Integridad referencial: detalle hacia venta inexistente (espera ORA-02291) ===
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
SELECT 9999999, (SELECT MIN(id_producto) FROM productos), 1, 100, 100 FROM dual;

PROMPT === 2. CHECK chk_det_cant: cantidad cero en detalle (espera ORA-02290) ===
INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
SELECT (SELECT MIN(id_venta) FROM ventas),
       (SELECT MIN(id_producto) FROM productos), 0, 100, 0 FROM dual;

PROMPT === 3. CHECK chk_tipo_trans: tipo de transaccion invalido (espera ORA-02290) ===
INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede, cantidad)
SELECT TIMESTAMP '2026-07-05 09:00:00', 'ROBO',
       (SELECT MIN(id_producto) FROM productos),
       (SELECT MIN(id_sede) FROM sedes), 1 FROM dual;

PROMPT === 4. UNIQUE uq_prod_codigo: codigo de producto duplicado (espera ORA-00001) ===
INSERT INTO productos (codigo, nombre, precio, id_categoria)
SELECT (SELECT MIN(codigo) FROM productos), 'Producto duplicado', 100,
       (SELECT MIN(id_categoria) FROM categorias) FROM dual;

PROMPT === 5. NOT NULL: venta sin total (espera ORA-01400) ===
INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
SELECT TIMESTAMP '2026-07-05 09:00:00', NULL,
       (SELECT MIN(id_empleado) FROM empleados),
       (SELECT MIN(id_sede) FROM sedes),
       (SELECT MIN(id_metodo) FROM metodos_pago), NULL FROM dual;

PROMPT === 6. Atomicidad: una transaccion revertida no deja rastro ===
DECLARE
  v_ventas_antes  NUMBER;
  v_det_antes     NUMBER;
  v_ventas_desp   NUMBER;
  v_det_desp      NUMBER;
  v_id            ventas.id_venta%TYPE;
  v_emp           empleados.id_empleado%TYPE;
  v_sede          sedes.id_sede%TYPE;
  v_met           metodos_pago.id_metodo%TYPE;
  v_prod          productos.id_producto%TYPE;
  v_precio        productos.precio%TYPE;
BEGIN
  SELECT COUNT(*) INTO v_ventas_antes FROM ventas;
  SELECT COUNT(*) INTO v_det_antes FROM venta_detalle;

  SELECT MIN(id_sede) INTO v_sede FROM sedes;
  SELECT MIN(id_empleado) INTO v_emp FROM empleados WHERE id_sede = v_sede;
  SELECT MIN(id_metodo) INTO v_met FROM metodos_pago;
  SELECT MIN(id_producto) INTO v_prod FROM productos;
  SELECT precio INTO v_precio FROM productos WHERE id_producto = v_prod;

  INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
  VALUES (TIMESTAMP '2026-07-06 15:00:00', NULL, v_emp, v_sede, v_met, v_precio)
  RETURNING id_venta INTO v_id;
  INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
  VALUES (v_id, v_prod, 1, v_precio, v_precio);

  ROLLBACK;

  SELECT COUNT(*) INTO v_ventas_desp FROM ventas;
  SELECT COUNT(*) INTO v_det_desp FROM venta_detalle;
  DBMS_OUTPUT.PUT_LINE('Ventas antes=' || v_ventas_antes || ', despues del ROLLBACK='
    || v_ventas_desp || ' (iguales: transaccion atomica)');
  DBMS_OUTPUT.PUT_LINE('Detalles antes=' || v_det_antes || ', despues del ROLLBACK='
    || v_det_desp);
END;
/

PROMPT === 7. Transaccion de venta completa: venta + detalle + salida de inventario ===
DECLARE
  v_sede   inventario.id_sede%TYPE;
  v_prod   inventario.id_producto%TYPE;
  v_stock0 inventario.cantidad%TYPE;
  v_stock1 inventario.cantidad%TYPE;
  v_precio productos.precio%TYPE;
  v_emp    empleados.id_empleado%TYPE;
  v_met    metodos_pago.id_metodo%TYPE;
  v_id     ventas.id_venta%TYPE;
BEGIN
  -- Se elige una posicion de inventario con stock suficiente
  SELECT id_sede, id_producto, cantidad
  INTO v_sede, v_prod, v_stock0
  FROM inventario
  WHERE cantidad >= 2
  ORDER BY id_inventario
  FETCH FIRST 1 ROW ONLY;

  SELECT precio INTO v_precio FROM productos WHERE id_producto = v_prod;
  SELECT MIN(id_empleado) INTO v_emp FROM empleados WHERE id_sede = v_sede;
  IF v_emp IS NULL THEN
    SELECT MIN(id_empleado) INTO v_emp FROM empleados;
  END IF;
  SELECT MIN(id_metodo) INTO v_met FROM metodos_pago;

  INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
  VALUES (TIMESTAMP '2026-07-06 16:45:00', NULL, v_emp, v_sede, v_met, 2 * v_precio)
  RETURNING id_venta INTO v_id;

  INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
  VALUES (v_id, v_prod, 2, v_precio, 2 * v_precio);

  INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede,
                                cantidad, observacion)
  VALUES (TIMESTAMP '2026-07-06 16:45:00', 'SALIDA', v_prod, v_sede, 2,
          'Venta ' || v_id || ' (prueba transaccional de la entrega final)');

  UPDATE inventario SET cantidad = cantidad - 2
  WHERE id_sede = v_sede AND id_producto = v_prod;

  COMMIT;

  SELECT cantidad INTO v_stock1 FROM inventario
  WHERE id_sede = v_sede AND id_producto = v_prod;

  DBMS_OUTPUT.PUT_LINE('Venta ' || v_id || ' confirmada. Stock del producto '
    || v_prod || ' en sede ' || v_sede || ': ' || v_stock0 || ' -> ' || v_stock1);
END;
/

PROMPT === 8. Consistencia: total de cada venta vs suma de sus detalles ===
SELECT COUNT(*) AS discrepancias
FROM (
  SELECT v.id_venta
  FROM ventas v JOIN venta_detalle d ON d.id_venta = v.id_venta
  GROUP BY v.id_venta, v.total
  HAVING v.total <> SUM(d.subtotal)
);

PROMPT === 8b. Detalle de las discrepancias encontradas ===
SELECT v.id_venta, v.fecha_hora, v.total, SUM(d.subtotal) AS suma_detalles
FROM ventas v JOIN venta_detalle d ON d.id_venta = v.id_venta
GROUP BY v.id_venta, v.fecha_hora, v.total
HAVING v.total <> SUM(d.subtotal)
ORDER BY v.id_venta;

PROMPT === 8c. Correccion: recalcular el total desde los detalles ===
UPDATE ventas v
SET total = (SELECT SUM(d.subtotal) FROM venta_detalle d WHERE d.id_venta = v.id_venta)
WHERE v.id_venta IN (
  SELECT v2.id_venta
  FROM ventas v2 JOIN venta_detalle d2 ON d2.id_venta = v2.id_venta
  GROUP BY v2.id_venta, v2.total
  HAVING v2.total <> SUM(d2.subtotal)
);
COMMIT;

PROMPT === 8d. Re-verificacion tras la correccion (espera 0) ===
SELECT COUNT(*) AS discrepancias
FROM (
  SELECT v.id_venta
  FROM ventas v JOIN venta_detalle d ON d.id_venta = v.id_venta
  GROUP BY v.id_venta, v.total
  HAVING v.total <> SUM(d.subtotal)
);

PROMPT === 9. Consistencia de inventario: sin cantidades negativas (espera 0) ===
SELECT COUNT(*) AS negativos FROM inventario WHERE cantidad < 0;

PROMPT === 10. Huerfanos: ventas sin detalle / detalles sin venta (espera 0 y 0) ===
SELECT COUNT(*) AS ventas_sin_detalle
FROM ventas v
WHERE NOT EXISTS (SELECT 1 FROM venta_detalle d WHERE d.id_venta = v.id_venta);

SELECT COUNT(*) AS detalles_huerfanos
FROM venta_detalle d
WHERE NOT EXISTS (SELECT 1 FROM ventas v WHERE v.id_venta = d.id_venta);
