-- ============================================================
--  SuperCompras — Informe de monitoreo final de la instancia
--  Ejecutar como SYS en PDB_SCPROD
--
--  Cierre del ciclo de monitoreo iniciado en el Avance 2: memoria de
--  la instancia, espacio asignado vs usado por tablespace (gestión
--  del crecimiento), consultas más costosas del esquema de la
--  aplicación, actividad acumulada y generación de archived logs
--  (evidencia de que el respaldo continuo sigue operando).
-- ============================================================

SET LINESIZE 150 PAGESIZE 100
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD HH24:MI:SS';

PROMPT === 1. Memoria de la instancia (SGA) ===
SELECT name, ROUND(bytes/1024/1024) AS mb
FROM v$sgainfo
WHERE name IN ('Maximum SGA Size', 'Shared Pool Size', 'Buffer Cache Size',
               'Redo Buffers', 'Free SGA Memory Available')
ORDER BY bytes DESC;

PROMPT === 2. Memoria PGA ===
SELECT name, ROUND(value/1024/1024, 1) AS mb
FROM v$pgastat
WHERE name IN ('aggregate PGA target parameter', 'total PGA allocated',
               'maximum PGA allocated');

PROMPT === 3. Datafiles: espacio asignado y autoextension ===
SELECT tablespace_name,
       ROUND(bytes/1024/1024)    AS mb_asignados,
       autoextensible,
       ROUND(maxbytes/1024/1024) AS mb_maximo
FROM dba_data_files
ORDER BY tablespace_name;

PROMPT === 4. Uso real vs espacio libre por tablespace ===
SELECT df.tablespace_name,
       ROUND(df.mb_total, 1)                 AS mb_total,
       ROUND(df.mb_total - NVL(fs.mb_libre, 0), 1) AS mb_usados,
       ROUND(NVL(fs.mb_libre, 0), 1)         AS mb_libres,
       ROUND(100 * (df.mb_total - NVL(fs.mb_libre, 0)) / df.mb_total) AS pct_uso
FROM (SELECT tablespace_name, SUM(bytes)/1024/1024 AS mb_total
      FROM dba_data_files GROUP BY tablespace_name) df
LEFT JOIN (SELECT tablespace_name, SUM(bytes)/1024/1024 AS mb_libre
           FROM dba_free_space GROUP BY tablespace_name) fs
  ON fs.tablespace_name = df.tablespace_name
ORDER BY pct_uso DESC;

PROMPT === 4b. Ajuste derivado del monitoreo: ampliar el techo de TS_VENTAS ===
-- El punto 4 muestra TS_VENTAS al 100 % de su espacio asignado (330 MB)
-- con autoextension limitada a 500 MB. Con la tasa de crecimiento medida
-- en la prueba de carga (~17 MB por cada 2 000 ventas), ese maximo se
-- agotaria en pocos meses: se amplia el limite del datafile a 2 GB.
SET SERVEROUTPUT ON
DECLARE
  v_file dba_data_files.file_name%TYPE;
BEGIN
  SELECT file_name INTO v_file
  FROM dba_data_files
  WHERE tablespace_name = 'TS_VENTAS' AND ROWNUM = 1;
  EXECUTE IMMEDIATE 'ALTER DATABASE DATAFILE ''' || v_file
    || ''' AUTOEXTEND ON NEXT 20M MAXSIZE 2G';
  DBMS_OUTPUT.PUT_LINE('Datafile ampliado: ' || v_file);
END;
/

PROMPT === Verificacion del nuevo limite ===
SELECT tablespace_name, ROUND(bytes/1024/1024) AS mb_asignados,
       autoextensible, ROUND(maxbytes/1024/1024) AS mb_maximo
FROM dba_data_files WHERE tablespace_name = 'TS_VENTAS';

PROMPT === 5. Top 5 consultas por E/S logica (esquema SC_APP) ===
SELECT sql_id, executions, buffer_gets,
       ROUND(elapsed_time/1000) AS ms,
       SUBSTR(sql_text, 1, 60)  AS sql_text
FROM v$sql
WHERE parsing_schema_name = 'SC_APP'
  AND sql_text NOT LIKE '%v$sql%'
ORDER BY buffer_gets DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT === 6. Actividad acumulada de la instancia ===
SELECT name, value
FROM v$sysstat
WHERE name IN ('user commits', 'user rollbacks', 'physical reads',
               'physical writes', 'redo size')
ORDER BY name;

PROMPT === 7. Archived logs: el respaldo continuo sigue activo ===
SELECT COUNT(*)        AS logs_archivados,
       MAX(first_time) AS ultimo_archivado
FROM v$archived_log;

PROMPT === 8. Sesiones conectadas ===
SELECT username, COUNT(*) AS sesiones, MAX(status) AS estado
FROM v$session
WHERE username IS NOT NULL
GROUP BY username
ORDER BY username;
