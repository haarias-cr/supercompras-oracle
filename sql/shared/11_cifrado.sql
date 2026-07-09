-- ============================================================
--  SuperCompras — Cifrado de datos sensibles (ejecutar como SC_APP)
--  Requiere: GRANT EXECUTE ON DBMS_CRYPTO TO sc_app; (ejecutar antes
--  como SYS, ver bloque al final de este comentario).
--
--  TDE (tablespace/columna) es Advanced Security Option y no está
--  disponible en Oracle XE. Como aproximación educativa equivalente
--  se cifra a nivel de aplicación con DBMS_CRYPTO (AES-256-CBC),
--  encapsulado en un paquete que oculta la llave: ni SC_ROL_OPERADOR
--  ni SC_ROL_REPORTES pueden leer la tabla de la llave, solo invocar
--  las funciones ENCRIPTAR/DESENCRIPTAR con EXECUTE. La limitación
--  frente a un TDE real con Oracle Wallet queda documentada: aquí la
--  llave vive en una tabla del propio esquema, protegida solo por
--  grants, no por un módulo de gestión de llaves externo.
-- ============================================================

WHENEVER SQLERROR CONTINUE

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE tb_llave_maestra PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE tb_llave_maestra (
    id_llave NUMBER PRIMARY KEY,
    llave    RAW(32) NOT NULL
) TABLESPACE TS_PERSONAL;

INSERT INTO tb_llave_maestra VALUES (1, DBMS_CRYPTO.RANDOMBYTES(32));
COMMIT;

-- Ningún rol de negocio recibe privilegios sobre esta tabla: solo el
-- paquete (definer rights) la puede leer.

CREATE OR REPLACE PACKAGE pkg_criptografia AS
    FUNCTION encriptar(p_texto IN VARCHAR2) RETURN RAW;
    FUNCTION desencriptar(p_cifrado IN RAW) RETURN VARCHAR2;
END pkg_criptografia;
/

CREATE OR REPLACE PACKAGE BODY pkg_criptografia AS

    FUNCTION obtener_llave RETURN RAW IS
        v_llave RAW(32);
    BEGIN
        SELECT llave INTO v_llave FROM tb_llave_maestra WHERE id_llave = 1;
        RETURN v_llave;
    END obtener_llave;

    FUNCTION encriptar(p_texto IN VARCHAR2) RETURN RAW IS
        v_tipo   PLS_INTEGER := DBMS_CRYPTO.ENCRYPT_AES256
                               + DBMS_CRYPTO.CHAIN_CBC
                               + DBMS_CRYPTO.PAD_PKCS5;
    BEGIN
        IF p_texto IS NULL THEN
            RETURN NULL;
        END IF;
        RETURN DBMS_CRYPTO.ENCRYPT(
                 src => UTL_I18N.STRING_TO_RAW(p_texto, 'AL32UTF8'),
                 typ => v_tipo,
                 key => obtener_llave());
    END encriptar;

    FUNCTION desencriptar(p_cifrado IN RAW) RETURN VARCHAR2 IS
        v_tipo PLS_INTEGER := DBMS_CRYPTO.ENCRYPT_AES256
                             + DBMS_CRYPTO.CHAIN_CBC
                             + DBMS_CRYPTO.PAD_PKCS5;
    BEGIN
        IF p_cifrado IS NULL THEN
            RETURN NULL;
        END IF;
        RETURN UTL_I18N.RAW_TO_CHAR(
                 DBMS_CRYPTO.DECRYPT(src => p_cifrado, typ => v_tipo, key => obtener_llave()),
                 'AL32UTF8');
    END desencriptar;

END pkg_criptografia;
/

GRANT EXECUTE ON pkg_criptografia TO sc_rol_operador;

-- ------------------------------------------------------------
--  Migración: columna cifrada para el teléfono de clientes (PII)
-- ------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE clientes ADD telefono_enc RAW(2000)';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -1430 THEN RAISE; END IF;
END;
/

UPDATE clientes SET telefono_enc = pkg_criptografia.encriptar(telefono)
WHERE telefono_enc IS NULL;
COMMIT;

WHENEVER SQLERROR EXIT SQL.SQLCODE

PROMPT === Cifrado/descifrado verificado (columna original vs. round-trip) ===
SELECT id_cliente,
       telefono,
       telefono_enc,
       pkg_criptografia.desencriptar(telefono_enc) AS telefono_descifrado
FROM clientes
FETCH FIRST 3 ROWS ONLY;
