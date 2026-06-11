-- ============================================================
--  SuperCompras — Esquema lógico (3FN)
--  Ejecutar como SC_APP en PDB_SCDEV o PDB_SCPROD
-- ============================================================

-- ------------------------------------------------------------
--  Catálogo  [TS_CATALOGO]
-- ------------------------------------------------------------
CREATE TABLE categorias (
    id_categoria     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_categoria VARCHAR2(60)  NOT NULL,
    descripcion      VARCHAR2(200),
    CONSTRAINT uq_cat_nombre UNIQUE (nombre_categoria)
) TABLESPACE TS_CATALOGO;

CREATE TABLE productos (
    id_producto  NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo       VARCHAR2(20)   NOT NULL,
    nombre       VARCHAR2(120)  NOT NULL,
    descripcion  VARCHAR2(300),
    precio       NUMBER(10,2)   NOT NULL,
    id_categoria NUMBER         NOT NULL,
    CONSTRAINT uq_prod_codigo UNIQUE (codigo),
    CONSTRAINT fk_prod_cat FOREIGN KEY (id_categoria)
        REFERENCES categorias (id_categoria)
) TABLESPACE TS_CATALOGO;

-- ------------------------------------------------------------
--  Personal y sedes  [TS_PERSONAL]
-- ------------------------------------------------------------
CREATE TABLE sedes (
    id_sede   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre    VARCHAR2(100) NOT NULL,
    direccion VARCHAR2(200),
    telefono  VARCHAR2(20)
) TABLESPACE TS_PERSONAL;

CREATE TABLE clientes (
    id_cliente NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre     VARCHAR2(100) NOT NULL,
    email      VARCHAR2(150),
    telefono   VARCHAR2(20),
    direccion  VARCHAR2(200),
    CONSTRAINT uq_cli_email UNIQUE (email)
) TABLESPACE TS_PERSONAL;

CREATE TABLE empleados (
    id_empleado        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre             VARCHAR2(100) NOT NULL,
    puesto             VARCHAR2(60)  NOT NULL,
    fecha_contratacion DATE          NOT NULL,
    contacto           VARCHAR2(100),
    usuario_oracle     VARCHAR2(30),
    id_sede            NUMBER        NOT NULL,
    CONSTRAINT fk_emp_sede FOREIGN KEY (id_sede)
        REFERENCES sedes (id_sede)
) TABLESPACE TS_PERSONAL;

-- ------------------------------------------------------------
--  Inventario  [TS_INVENTARIO]
-- ------------------------------------------------------------
CREATE TABLE inventario (
    id_inventario    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_sede          NUMBER NOT NULL,
    id_producto      NUMBER NOT NULL,
    cantidad         NUMBER(10) DEFAULT 0 NOT NULL,
    umbral_min       NUMBER(10) DEFAULT 5,
    umbral_max       NUMBER(10) DEFAULT 500,
    ubicacion_bodega VARCHAR2(40),
    CONSTRAINT uq_inv_sede_prod UNIQUE (id_sede, id_producto),
    CONSTRAINT fk_inv_sede FOREIGN KEY (id_sede)
        REFERENCES sedes (id_sede),
    CONSTRAINT fk_inv_prod FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto),
    CONSTRAINT chk_inv_cant CHECK (cantidad >= 0)
) TABLESPACE TS_INVENTARIO;

CREATE TABLE trans_inventario (
    id_transaccion   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha_hora       TIMESTAMP NOT NULL,
    tipo_transaccion VARCHAR2(10) NOT NULL,
    id_producto      NUMBER NOT NULL,
    id_sede          NUMBER NOT NULL,
    cantidad         NUMBER(10) NOT NULL,
    observacion      VARCHAR2(200),
    CONSTRAINT chk_tipo_trans CHECK (
        tipo_transaccion IN ('ENTRADA', 'SALIDA', 'AJUSTE')
    ),
    CONSTRAINT fk_trans_prod FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto),
    CONSTRAINT fk_trans_sede FOREIGN KEY (id_sede)
        REFERENCES sedes (id_sede)
) TABLESPACE TS_INVENTARIO;

-- ------------------------------------------------------------
--  Ventas  [TS_VENTAS]
-- ------------------------------------------------------------
CREATE TABLE metodos_pago (
    id_metodo NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre    VARCHAR2(40) NOT NULL,
    CONSTRAINT uq_metodo_nombre UNIQUE (nombre)
) TABLESPACE TS_VENTAS;

CREATE TABLE ventas (
    id_venta    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha_hora  TIMESTAMP    NOT NULL,
    id_cliente  NUMBER,
    id_empleado NUMBER       NOT NULL,
    id_sede     NUMBER       NOT NULL,
    id_metodo   NUMBER       NOT NULL,
    total       NUMBER(12,2) NOT NULL,
    CONSTRAINT fk_venta_cli FOREIGN KEY (id_cliente)
        REFERENCES clientes (id_cliente),
    CONSTRAINT fk_venta_emp FOREIGN KEY (id_empleado)
        REFERENCES empleados (id_empleado),
    CONSTRAINT fk_venta_sede FOREIGN KEY (id_sede)
        REFERENCES sedes (id_sede),
    CONSTRAINT fk_venta_metodo FOREIGN KEY (id_metodo)
        REFERENCES metodos_pago (id_metodo),
    CONSTRAINT chk_venta_total CHECK (total >= 0)
) TABLESPACE TS_VENTAS;

CREATE TABLE venta_detalle (
    id_detalle      NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_venta        NUMBER NOT NULL,
    id_producto     NUMBER NOT NULL,
    cantidad        NUMBER(10)   NOT NULL,
    precio_unitario NUMBER(10,2) NOT NULL,
    subtotal        NUMBER(12,2) NOT NULL,
    CONSTRAINT fk_det_venta FOREIGN KEY (id_venta)
        REFERENCES ventas (id_venta),
    CONSTRAINT fk_det_prod FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto),
    CONSTRAINT chk_det_cant CHECK (cantidad > 0)
) TABLESPACE TS_VENTAS;

-- ------------------------------------------------------------
--  Proveedores  [TS_PROVEEDORES]
-- ------------------------------------------------------------
CREATE TABLE proveedores (
    id_proveedor     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre           VARCHAR2(120) NOT NULL,
    contacto         VARCHAR2(100),
    terminos_contrato VARCHAR2(200)
) TABLESPACE TS_PROVEEDORES;

CREATE TABLE producto_proveedor (
    id_producto   NUMBER NOT NULL,
    id_proveedor  NUMBER NOT NULL,
    precio_compra NUMBER(10,2),
    CONSTRAINT pk_prod_prov PRIMARY KEY (id_producto, id_proveedor),
    CONSTRAINT fk_pp_prod FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto),
    CONSTRAINT fk_pp_prov FOREIGN KEY (id_proveedor)
        REFERENCES proveedores (id_proveedor)
) TABLESPACE TS_PROVEEDORES;

-- ------------------------------------------------------------
--  Promociones  [TS_PROMOCIONES]
-- ------------------------------------------------------------
CREATE TABLE promociones (
    id_promocion    NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre          VARCHAR2(80) NOT NULL,
    tipo_descuento  VARCHAR2(15) NOT NULL,
    valor_descuento NUMBER(10,2) NOT NULL,
    fecha_inicio    DATE NOT NULL,
    fecha_fin       DATE NOT NULL,
    condiciones     VARCHAR2(300),
    CONSTRAINT chk_prom_tipo CHECK (
        tipo_descuento IN ('PORCENTAJE', 'MONTO_FIJO')
    ),
    CONSTRAINT chk_prom_fechas CHECK (fecha_fin >= fecha_inicio)
) TABLESPACE TS_PROMOCIONES;

CREATE TABLE promocion_producto (
    id_promocion NUMBER NOT NULL,
    id_producto  NUMBER NOT NULL,
    CONSTRAINT pk_prom_prod PRIMARY KEY (id_promocion, id_producto),
    CONSTRAINT fk_prprom_prom FOREIGN KEY (id_promocion)
        REFERENCES promociones (id_promocion),
    CONSTRAINT fk_prprom_prod FOREIGN KEY (id_producto)
        REFERENCES productos (id_producto)
) TABLESPACE TS_PROMOCIONES;

PROMPT Esquema SuperCompras creado (14 tablas, 3FN).
