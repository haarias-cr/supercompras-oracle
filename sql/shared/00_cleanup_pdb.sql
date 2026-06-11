-- Limpieza idempotente (conectar directo al PDB destino como SYS)
WHENEVER SQLERROR CONTINUE

BEGIN
  FOR t IN (SELECT username FROM dba_users WHERE username = 'SC_APP') LOOP
    EXECUTE IMMEDIATE 'DROP USER sc_app CASCADE';
  END LOOP;
END;
/

BEGIN
  FOR t IN (SELECT username FROM dba_users WHERE username = 'SC_REPORT') LOOP
    EXECUTE IMMEDIATE 'DROP USER sc_report CASCADE';
  END LOOP;
END;
/

BEGIN
  FOR ts IN (
    SELECT tablespace_name FROM dba_tablespaces
    WHERE tablespace_name IN (
      'TS_CATALOGO','TS_PERSONAL','TS_INVENTARIO',
      'TS_VENTAS','TS_PROVEEDORES','TS_PROMOCIONES')
  ) LOOP
    EXECUTE IMMEDIATE 'DROP TABLESPACE ' || ts.tablespace_name || ' INCLUDING CONTENTS AND DATAFILES';
  END LOOP;
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

PROMPT Limpieza completada.
