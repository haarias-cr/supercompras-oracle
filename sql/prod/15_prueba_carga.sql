-- ============================================================
--  SuperCompras — Prueba de carga y gestión del crecimiento
--  Ejecutar como SC_APP en PDB_SCPROD
--
--  Simula un mes adicional de operación: 2 000 ventas nuevas con sus
--  detalles, fechadas en los últimos 30 días. Sirve para verificar
--  con datos reales que (1) el particionamiento INTERVAL crea solo
--  las particiones nuevas que hagan falta, (2) el refresco rápido de
--  las vistas materializadas absorbe un delta masivo, y (3) los
--  índices siguen siendo efectivos tras recolectar estadísticas.
-- ============================================================

SET LINESIZE 150 PAGESIZE 100 SERVEROUTPUT ON
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

PROMPT === 1. Estado ANTES de la carga ===
SELECT (SELECT COUNT(*) FROM ventas)           AS ventas,
       (SELECT COUNT(*) FROM venta_detalle)    AS detalles,
       (SELECT COUNT(*) FROM user_tab_partitions
         WHERE table_name = 'VENTAS')          AS particiones_ventas
FROM dual;

SELECT tablespace_name, ROUND(SUM(bytes)/1024/1024, 2) AS mb_usados
FROM user_segments
WHERE tablespace_name IN ('TS_VENTAS', 'TS_INVENTARIO')
GROUP BY tablespace_name ORDER BY tablespace_name;

PROMPT === 2. Carga: 2000 ventas (con 1-3 detalles c/u) en los ultimos 30 dias ===
DECLARE
  TYPE t_num IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
  v_emp_id   t_num;  v_emp_sede t_num;  n_emp PLS_INTEGER := 0;
  v_prod_id  t_num;  v_prod_pre t_num;  n_prod PLS_INTEGER := 0;
  v_met_id   t_num;  n_met PLS_INTEGER := 0;
  v_cli_id   t_num;  n_cli PLS_INTEGER := 0;

  v_id      ventas.id_venta%TYPE;
  v_fecha   TIMESTAMP;
  v_total   NUMBER;
  v_sub     NUMBER;
  v_cant    PLS_INTEGER;
  v_ndet    PLS_INTEGER;
  e         PLS_INTEGER;
  p         PLS_INTEGER;
  t0        NUMBER;
  segundos  NUMBER;
BEGIN
  FOR r IN (SELECT id_empleado, id_sede FROM empleados) LOOP
    n_emp := n_emp + 1;
    v_emp_id(n_emp) := r.id_empleado;
    v_emp_sede(n_emp) := r.id_sede;
  END LOOP;
  FOR r IN (SELECT id_producto, precio FROM productos) LOOP
    n_prod := n_prod + 1;
    v_prod_id(n_prod) := r.id_producto;
    v_prod_pre(n_prod) := r.precio;
  END LOOP;
  FOR r IN (SELECT id_metodo FROM metodos_pago) LOOP
    n_met := n_met + 1;
    v_met_id(n_met) := r.id_metodo;
  END LOOP;
  FOR r IN (SELECT id_cliente FROM clientes) LOOP
    n_cli := n_cli + 1;
    v_cli_id(n_cli) := r.id_cliente;
  END LOOP;

  t0 := DBMS_UTILITY.GET_TIME;

  FOR i IN 1 .. 2000 LOOP
    e       := TRUNC(DBMS_RANDOM.VALUE(1, n_emp + 1));
    v_fecha := SYSTIMESTAMP
               - NUMTODSINTERVAL(DBMS_RANDOM.VALUE(0, 30 * 24 * 3600), 'SECOND');
    v_ndet  := TRUNC(DBMS_RANDOM.VALUE(1, 4));
    v_total := 0;

    INSERT INTO ventas (fecha_hora, id_cliente, id_empleado, id_sede, id_metodo, total)
    VALUES (v_fecha,
            CASE WHEN DBMS_RANDOM.VALUE < 0.4 THEN NULL
                 ELSE v_cli_id(TRUNC(DBMS_RANDOM.VALUE(1, n_cli + 1))) END,
            v_emp_id(e), v_emp_sede(e),
            v_met_id(TRUNC(DBMS_RANDOM.VALUE(1, n_met + 1))), 0)
    RETURNING id_venta INTO v_id;

    FOR j IN 1 .. v_ndet LOOP
      p      := TRUNC(DBMS_RANDOM.VALUE(1, n_prod + 1));
      v_cant := TRUNC(DBMS_RANDOM.VALUE(1, 6));
      v_sub  := v_cant * v_prod_pre(p);
      INSERT INTO venta_detalle (id_venta, id_producto, cantidad,
                                 precio_unitario, subtotal)
      VALUES (v_id, v_prod_id(p), v_cant, v_prod_pre(p), v_sub);
      v_total := v_total + v_sub;
    END LOOP;

    UPDATE ventas SET total = v_total WHERE id_venta = v_id;

    IF MOD(i, 500) = 0 THEN
      COMMIT;
    END IF;
  END LOOP;
  COMMIT;

  segundos := (DBMS_UTILITY.GET_TIME - t0) / 100;
  DBMS_OUTPUT.PUT_LINE('2000 ventas insertadas en ' || segundos || ' s ('
    || ROUND(2000 / segundos) || ' ventas/s)');
END;
/

PROMPT === 3. Estado DESPUES: conteos y particiones creadas automaticamente ===
SELECT (SELECT COUNT(*) FROM ventas)           AS ventas,
       (SELECT COUNT(*) FROM venta_detalle)    AS detalles,
       (SELECT COUNT(*) FROM user_tab_partitions
         WHERE table_name = 'VENTAS')          AS particiones_ventas
FROM dual;

PROMPT === Ultimas 3 particiones de VENTAS (la de agosto 2026 es nueva) ===
SELECT partition_name, high_value
FROM user_tab_partitions
WHERE table_name = 'VENTAS'
  AND partition_position >= (SELECT MAX(partition_position) - 2
                             FROM user_tab_partitions WHERE table_name = 'VENTAS')
ORDER BY partition_position;

PROMPT === 4. Refresco FAST de las MV tras la carga masiva ===
DECLARE
  t0 NUMBER;
BEGIN
  t0 := DBMS_UTILITY.GET_TIME;
  DBMS_MVIEW.REFRESH('MV_VENTAS_PRODUCTO_SEDE', 'F');
  DBMS_OUTPUT.PUT_LINE('MV_VENTAS_PRODUCTO_SEDE refresco FAST: '
    || (DBMS_UTILITY.GET_TIME - t0) / 100 || ' s');
  t0 := DBMS_UTILITY.GET_TIME;
  DBMS_MVIEW.REFRESH('MV_STOCK_TOTAL_PRODUCTO', 'F');
  DBMS_OUTPUT.PUT_LINE('MV_STOCK_TOTAL_PRODUCTO refresco FAST: '
    || (DBMS_UTILITY.GET_TIME - t0) / 100 || ' s');
END;
/

SELECT mview_name, last_refresh_type, staleness FROM user_mviews ORDER BY mview_name;

PROMPT === 5. Reestadisticas del esquema tras la carga ===
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER)

PROMPT === 6. El indice de detalle sigue siendo el plan elegido tras la carga ===
SET AUTOTRACE TRACEONLY
SELECT * FROM venta_detalle WHERE id_venta = 5000;
SET AUTOTRACE OFF

PROMPT === 7. Crecimiento de espacio tras la carga ===
SELECT tablespace_name, ROUND(SUM(bytes)/1024/1024, 2) AS mb_usados
FROM user_segments
WHERE tablespace_name IN ('TS_VENTAS', 'TS_INVENTARIO')
GROUP BY tablespace_name ORDER BY tablespace_name;
