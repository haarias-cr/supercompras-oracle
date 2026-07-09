-- ============================================================
--  SuperCompras — Volumen sintético adicional (PDB_SCPROD)
--  Ejecutar como SC_APP, después de 04_seed_prod.sql
--
--  El seed original de producción trae solo 5 ventas. Para poder
--  demostrar de forma medible (EXPLAIN PLAN, particiones por mes,
--  vistas materializadas) el efecto de las estrategias del Avance 2
--  se genera aquí un volumen sintético adicional: ~3000 ventas con
--  su detalle y ~1800 movimientos de inventario, distribuidos en
--  los últimos 18 meses. Es idempotente: si ya hay más de 500
--  ventas no vuelve a insertar.
-- ============================================================

SET SERVEROUTPUT ON

DECLARE
    v_cnt          NUMBER;
    v_min_sede     NUMBER; v_max_sede     NUMBER;
    v_min_prod     NUMBER; v_max_prod     NUMBER;
    v_min_cli      NUMBER; v_max_cli      NUMBER;
    v_min_metodo   NUMBER; v_max_metodo   NUMBER;
    v_id_venta     NUMBER;
    v_fecha        TIMESTAMP;
    v_sede         NUMBER;
    v_metodo       NUMBER;
    v_cliente      NUMBER;
    v_empleado     NUMBER;
    v_total        NUMBER(12,2);
    v_num_items    NUMBER;
    v_prod         NUMBER;
    v_precio       NUMBER(10,2);
    v_cantidad     NUMBER;
    v_subtotal     NUMBER(12,2);
    v_tipo         VARCHAR2(10);
BEGIN
    SELECT COUNT(*) INTO v_cnt FROM ventas;
    IF v_cnt > 500 THEN
        DBMS_OUTPUT.PUT_LINE('Ya existe volumen sintetico (' || v_cnt || ' ventas). No se repite la carga.');
        RETURN;
    END IF;

    SELECT MIN(id_sede), MAX(id_sede) INTO v_min_sede, v_max_sede FROM sedes;
    SELECT MIN(id_producto), MAX(id_producto) INTO v_min_prod, v_max_prod FROM productos;
    SELECT MIN(id_cliente), MAX(id_cliente) INTO v_min_cli, v_max_cli FROM clientes;
    SELECT MIN(id_metodo), MAX(id_metodo) INTO v_min_metodo, v_max_metodo FROM metodos_pago;

    -- 1) Ventas + venta_detalle: 3000 ventas, 1-3 lineas cada una,
    --    fechas uniformes entre hace 18 meses y hoy.
    FOR i IN 1..3000 LOOP
        v_sede     := TRUNC(DBMS_RANDOM.VALUE(v_min_sede, v_max_sede + 1));
        v_empleado := v_sede; -- seed de prod: 1 empleado por sede, id_empleado = id_sede
        v_cliente  := CASE WHEN DBMS_RANDOM.VALUE < 0.85
                           THEN TRUNC(DBMS_RANDOM.VALUE(v_min_cli, v_max_cli + 1))
                           ELSE NULL END;
        v_metodo   := TRUNC(DBMS_RANDOM.VALUE(v_min_metodo, v_max_metodo + 1));
        v_fecha    := SYSTIMESTAMP - NUMTODSINTERVAL(DBMS_RANDOM.VALUE(0, 548), 'DAY');

        INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
        VALUES (v_fecha, v_cliente, v_empleado, v_sede, v_metodo, 0)
        RETURNING id_venta INTO v_id_venta;

        v_total := 0;
        v_num_items := TRUNC(DBMS_RANDOM.VALUE(1, 4));
        FOR j IN 1..v_num_items LOOP
            v_prod     := TRUNC(DBMS_RANDOM.VALUE(v_min_prod, v_max_prod + 1));
            v_cantidad := TRUNC(DBMS_RANDOM.VALUE(1, 6));
            SELECT precio INTO v_precio FROM productos WHERE id_producto = v_prod;
            v_subtotal := v_precio * v_cantidad;
            v_total := v_total + v_subtotal;

            INSERT INTO venta_detalle (id_venta, id_producto, cantidad, precio_unitario, subtotal)
            VALUES (v_id_venta, v_prod, v_cantidad, v_precio, v_subtotal);
        END LOOP;

        UPDATE ventas SET total = v_total WHERE id_venta = v_id_venta;

        IF MOD(i, 500) = 0 THEN
            COMMIT;
            DBMS_OUTPUT.PUT_LINE(i || ' ventas generadas...');
        END IF;
    END LOOP;
    COMMIT;

    -- 2) trans_inventario: 1800 movimientos, mismo horizonte de 18 meses.
    FOR i IN 1..1800 LOOP
        v_prod  := TRUNC(DBMS_RANDOM.VALUE(v_min_prod, v_max_prod + 1));
        v_sede  := TRUNC(DBMS_RANDOM.VALUE(v_min_sede, v_max_sede + 1));
        v_fecha := SYSTIMESTAMP - NUMTODSINTERVAL(DBMS_RANDOM.VALUE(0, 548), 'DAY');
        v_tipo  := CASE
                     WHEN DBMS_RANDOM.VALUE < 0.40 THEN 'ENTRADA'
                     WHEN DBMS_RANDOM.VALUE < 0.95 THEN 'SALIDA'
                     ELSE 'AJUSTE'
                   END;
        v_cantidad := TRUNC(DBMS_RANDOM.VALUE(1, 40));

        INSERT INTO trans_inventario (fecha_hora, tipo_transaccion, id_producto, id_sede, cantidad, observacion)
        VALUES (v_fecha, v_tipo, v_prod, v_sede, v_cantidad, 'Carga sintetica Avance 2');

        IF MOD(i, 500) = 0 THEN
            COMMIT;
        END IF;
    END LOOP;
    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Volumen sintetico cargado: 3000 ventas, trans_inventario +1800.');
END;
/

PROMPT === Resumen de volumen ===
SELECT (SELECT COUNT(*) FROM ventas) AS ventas,
       (SELECT COUNT(*) FROM venta_detalle) AS detalle,
       (SELECT COUNT(*) FROM trans_inventario) AS movimientos_inventario
FROM dual;
