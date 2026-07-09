-- ============================================================
--  SuperCompras — Monitoreo de rendimiento
--  AWR/ASH requieren Diagnostics Pack (no licenciado en XE), así que
--  el monitoreo se apoya en vistas dinámicas de uso libre: V$SQL,
--  V$SESSION, USER_SEGMENTS y autotrace por statistics (I/O lógico
--  real, no solo el costo estimado del optimizador).
--
--  Secciones 1-3: ejecutar como SC_APP (vistas USER_*, alcance del
--  propio esquema). Secciones 4-5: ejecutar como SYS/DBA (V$SQL y
--  V$SESSION requieren SELECT_CATALOG_ROLE, que SC_APP no tiene por
--  diseño — separación entre quien opera los datos y quien monitorea
--  la instancia).
-- ============================================================

SET LINESIZE 150 PAGESIZE 100

PROMPT === 1. E/S logica real: consistent gets antes vs despues del indice ===
PROMPT (comparar contra la corrida de 06_indices.sql: FULL SCAN de venta_detalle)
SET AUTOTRACE TRACEONLY STATISTICS
SELECT * FROM venta_detalle WHERE id_venta = 1500;
SET AUTOTRACE OFF

PROMPT === 2. Espacio por tabla/particion (gestion de crecimiento) ===
SELECT segment_name, partition_name, segment_type,
       ROUND(bytes/1024/1024, 2) AS mb
FROM user_segments
WHERE segment_name IN ('VENTAS','VENTA_DETALLE','TRANS_INVENTARIO')
ORDER BY segment_name, partition_name;

PROMPT === 3. Uso de tablespaces (dominio con mayor crecimiento) ===
SELECT tablespace_name,
       ROUND(SUM(bytes)/1024/1024, 2) AS mb_usados
FROM user_segments
GROUP BY tablespace_name
ORDER BY mb_usados DESC;

PROMPT === 4. Consultas mas costosas en el cursor cache (V$SQL) ===
SELECT sql_id, executions, buffer_gets, elapsed_time/1000 AS ms,
       SUBSTR(sql_text, 1, 60) AS sql_text
FROM v$sql
WHERE parsing_schema_name = 'SC_APP'
  AND sql_text NOT LIKE '%v$sql%'
ORDER BY buffer_gets DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT === 5. Sesiones activas ===
SELECT sid, serial#, username, status, sql_id
FROM v$session
WHERE username = 'SC_APP';
