-- ---------------------------------------------------------------------
-- pagos: datos que exige GestoPago
--   upc          identificador único de la operación (3 a 15 caracteres)
--   payload_tx   JSON exacto enviado a sendTx; confirmTx debe repetirlo igual
--   id_tx        ID_TX del ticket; folio_transaccion guarda NUM_AUTORIZACION
--   pin          PIN de tarjetas de regalo / entretenimiento
-- ---------------------------------------------------------------------
ALTER TABLE pagos
    ADD COLUMN IF NOT EXISTS upc                TEXT,
    ADD COLUMN IF NOT EXISTS payload_tx         TEXT,
    ADD COLUMN IF NOT EXISTS id_tx              TEXT,
    ADD COLUMN IF NOT EXISTS pin                TEXT,
    ADD COLUMN IF NOT EXISTS mensaje_proveedor  TEXT,
    ADD COLUMN IF NOT EXISTS comision           NUMERIC(15,2) NOT NULL DEFAULT 0;

CREATE UNIQUE INDEX IF NOT EXISTS uq_pagos_upc ON pagos (upc) WHERE upc IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_pagos_historial ON pagos (cliente_id, fecha_creacion DESC);

-- ---------------------------------------------------------------------
-- gestopago_bitacora: GestoPago exige guardar cada petición y respuesta
-- intercambiada (evidencia para aclaraciones). Nunca se guarda el token.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gestopago_bitacora (
    id            SERIAL     PRIMARY KEY,
    operacion     TEXT       NOT NULL,
    pago_id       INTEGER,
    http_status   INTEGER,
    peticion      TEXT,
    respuesta     TEXT,
    duracion_ms   BIGINT,
    fecha         TIMESTAMP  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_bitacora_pago  ON gestopago_bitacora (pago_id);
CREATE INDEX IF NOT EXISTS idx_bitacora_fecha ON gestopago_bitacora (fecha);

-- ---------------------------------------------------------------------
-- sesiones: una por dispositivo. Permite entrar con el mismo usuario desde
-- la web y desde el celular al mismo tiempo. Solo se guarda el hash del token.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sesiones (
    id                SERIAL     PRIMARY KEY,
    login_id          INTEGER    NOT NULL,
    token_hash        TEXT       NOT NULL,
    plataforma        TEXT       NOT NULL DEFAULT 'WEB',
    ultima_actividad  TIMESTAMP  NOT NULL DEFAULT NOW(),
    fecha_creacion    TIMESTAMP  NOT NULL DEFAULT NOW(),
    activa            BOOLEAN    NOT NULL DEFAULT TRUE,

    CONSTRAINT fk_sesiones_login FOREIGN KEY (login_id) REFERENCES login (id) ON DELETE CASCADE,
    CONSTRAINT uq_sesiones_token UNIQUE (token_hash),
    CONSTRAINT ck_sesiones_plataforma CHECK (plataforma IN ('WEB', 'MOVIL'))
);

CREATE INDEX IF NOT EXISTS idx_sesiones_login ON sesiones (login_id, activa);
