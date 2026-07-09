-- ============================================================
--  SuperCompras — Ampliación de usuarios y roles (ejecutar como SYS)
--
--  El Avance 1 dejó SC_APP (propietario), SC_REPORT (lectura) y los
--  roles SC_ROL_OPERADOR / SC_ROL_REPORTES. Este script agrega:
--    1) Un PROFILE con política de contraseñas y límites de sesión,
--       asignado a los usuarios existentes (antes usaban DEFAULT,
--       sin expiración ni bloqueo por intentos fallidos).
--    2) Un rol y usuario de auditoría (SC_ROL_AUDITOR / sc_auditor),
--       con acceso de solo lectura a datos de negocio y al rastro
--       de auditoría unificada (AUDIT_VIEWER), separado del rol
--       operativo para cumplir separación de funciones.
-- ============================================================

WHENEVER SQLERROR CONTINUE

BEGIN
  EXECUTE IMMEDIATE q'[
    CREATE PROFILE sc_perfil_app LIMIT
      FAILED_LOGIN_ATTEMPTS 5
      PASSWORD_LOCK_TIME    1
      PASSWORD_LIFE_TIME    90
      PASSWORD_GRACE_TIME   7
      PASSWORD_REUSE_TIME   365
      PASSWORD_REUSE_MAX    5
      SESSIONS_PER_USER     10
      IDLE_TIME             30
  ]';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -2379 THEN RAISE; END IF;
END;
/

ALTER USER sc_app PROFILE sc_perfil_app;
ALTER USER sc_report PROFILE sc_perfil_app;

BEGIN EXECUTE IMMEDIATE 'CREATE ROLE sc_rol_auditor'; EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1921 THEN RAISE; END IF; END;
/

GRANT SELECT ON sc_app.clientes TO sc_rol_auditor;
GRANT SELECT ON sc_app.empleados TO sc_rol_auditor;
GRANT SELECT ON sc_app.ventas TO sc_rol_auditor;
GRANT SELECT ON sc_app.venta_detalle TO sc_rol_auditor;
GRANT SELECT ON sc_app.trans_inventario TO sc_rol_auditor;
GRANT AUDIT_VIEWER TO sc_rol_auditor;

BEGIN
  EXECUTE IMMEDIATE 'CREATE USER sc_auditor IDENTIFIED BY "ScAuditor2026!" PROFILE sc_perfil_app DEFAULT TABLESPACE TS_CATALOGO TEMPORARY TABLESPACE TEMP';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1920 THEN RAISE; END IF;
END;
/

GRANT CREATE SESSION TO sc_auditor;
GRANT sc_rol_auditor TO sc_auditor;

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Perfiles asignados ===
SELECT username, profile, account_status FROM dba_users
WHERE username IN ('SC_APP','SC_REPORT','SC_AUDITOR') ORDER BY username;

PROMPT === Límites del perfil SC_PERFIL_APP ===
SELECT resource_name, limit FROM dba_profiles WHERE profile = 'SC_PERFIL_APP' ORDER BY resource_name;

PROMPT === Roles y usuarios que los tienen asignados ===
SELECT grantee, granted_role FROM dba_role_privs
WHERE granted_role IN ('SC_ROL_OPERADOR','SC_ROL_REPORTES','SC_ROL_AUDITOR')
ORDER BY granted_role, grantee;
