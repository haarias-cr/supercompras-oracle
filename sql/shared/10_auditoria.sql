-- ============================================================
--  SuperCompras — Auditoría unificada (ejecutar como SYS)
--  Oracle 21c usa exclusivamente Unified Auditing (la auditoría
--  tradicional quedó desoportada). Se definen dos políticas:
--    1) Sobre datos sensibles: SELECT/UPDATE/DELETE en CLIENTES
--       (PII) y UPDATE/DELETE en VENTAS (integridad financiera).
--    2) Sobre acciones administrativas de alto impacto: creación/
--       alteración de usuarios y concesión de privilegios.
--  Solo AUDIT_VIEWER (otorgado a SC_ROL_AUDITOR en 09_*.sql) puede
--  consultar UNIFIED_AUDIT_TRAIL; SC_APP no tiene ese privilegio,
--  lo que separa quien opera los datos de quien audita su acceso.
-- ============================================================

WHENEVER SQLERROR CONTINUE

BEGIN
  EXECUTE IMMEDIATE q'[
    CREATE AUDIT POLICY sc_audit_datos_sensibles
      ACTIONS SELECT ON sc_app.clientes,
              UPDATE ON sc_app.clientes,
              DELETE ON sc_app.clientes,
              INSERT ON sc_app.clientes,
              UPDATE ON sc_app.ventas,
              DELETE ON sc_app.ventas
  ]';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -46383 THEN RAISE; END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE q'[
    CREATE AUDIT POLICY sc_audit_administracion
      PRIVILEGES CREATE USER, ALTER USER, DROP USER,
                 GRANT ANY ROLE, GRANT ANY PRIVILEGE, DROP ANY TABLE
  ]';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -46383 THEN RAISE; END IF;
END;
/

AUDIT POLICY sc_audit_datos_sensibles;
AUDIT POLICY sc_audit_administracion BY sys, sc_app, sc_report, sc_auditor;

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Políticas de auditoría habilitadas ===
SELECT policy_name, enabled_option, entity_name, success, failure
FROM audit_unified_enabled_policies
WHERE policy_name LIKE 'SC_AUDIT%'
ORDER BY policy_name;
