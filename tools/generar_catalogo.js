// Genera la migración V4 con el catálogo de productos de GestoPago a partir del CSV.
// GestoPago pide guardar el catálogo en la BD propia (getProductList solo 3 veces al día).
// Uso: node tools/generar_catalogo.js tools/catalogo_productos.csv > src/main/resources/db/migration/V4__catalogo_gestopago.sql
const fs = require('fs');

function parsearCsv(texto) {
  const filas = [];
  let fila = [], campo = '', comillas = false;
  for (let i = 0; i < texto.length; i++) {
    const c = texto[i];
    if (comillas) {
      if (c === '"') {
        if (texto[i + 1] === '"') { campo += '"'; i++; } else comillas = false;
      } else campo += c;
    } else if (c === '"') comillas = true;
    else if (c === ',') { fila.push(campo); campo = ''; }
    else if (c === '\n') { fila.push(campo.replace(/\r$/, '')); filas.push(fila); fila = []; campo = ''; }
    else campo += c;
  }
  if (campo || fila.length) { fila.push(campo); filas.push(fila); }
  return filas.filter(f => f.length > 1);
}

// Categoría según idCatTipoServicio (agrupada para el usuario)
const CATEGORIAS = {
  1: 'Recargas', 2: 'Recargas', 3: 'Recargas', 4: 'Recargas', 12: 'Recargas', 13: 'Recargas',
  5: 'Servicios', 15: 'Agua', 7: 'Gobierno', 8: 'Bancos y AFORE', 9: 'Venta por catálogo',
  10: 'Tarjetas de regalo', 11: 'Entretenimiento', 16: 'Apuestas', 18: 'Transporte',
  19: 'Internet', 50: 'Pagos digitales', 60: 'Envío de dinero',
};

const sql = v => v === null ? 'NULL' : `'${String(v).replace(/'/g, "''")}'`;
const num = v => Number(v).toFixed(2);

const [encabezado, ...datos] = parsearCsv(fs.readFileSync(process.argv[2], 'utf8'));
const productos = datos.map(f => Object.fromEntries(encabezado.map((k, i) => [k, f[i]])));

// Producto "Consulta de saldo" (tipoFront 4) de cada servicio: con él se llama verifyReference
const consultaPorServicio = {};
for (const p of productos) {
  if (p.tipoFront === '4' && !consultaPorServicio[p.idServicio]) consultaPorServicio[p.idServicio] = p.idProducto;
}

const filas = productos.map(p => {
  const tipoFront = Number(p.tipoFront);
  const cat = Number(p.idCatTipoServicio);
  const precio = Number(p.precio);
  let destino, minimo, maximo, permitidos = null, comision = 0, activo = true;

  if (tipoFront === 1) {
    // Recargas, pines y tarjetas de regalo: monto fijo = precio
    destino = (cat === 10 || cat === 11) ? 'NINGUNO' : (p.tipoReferencia === 'a' ? 'TELEFONO' : 'REFERENCIA');
    minimo = maximo = precio > 0 ? precio : 1;
    permitidos = num(minimo);
    activo = precio > 0;
  } else if (tipoFront === 2) {
    // Pago de servicios: el usuario captura referencia y monto; "precio" es la comisión
    destino = 'REFERENCIA';
    minimo = 1; maximo = 10000; comision = precio;
  } else {
    // 4 = consulta de saldo (solo verifyReference); 5, 30, 40 piden datos personales extra: no se venden
    destino = 'REFERENCIA'; minimo = 1; maximo = 10000; activo = false;
  }

  return '(' + [
    p.idProducto, p.idServicio, sql(p.nombreProducto), sql(destino), num(minimo), num(maximo), sql(permitidos),
    activo, sql(p.servicio), cat, sql(CATEGORIAS[cat] || 'Otros'), tipoFront, sql(p.tipoReferencia),
    num(comision), sql(p.legend || null), p.showAyuda === 'true', consultaPorServicio[p.idServicio] || 'NULL',
  ].join(', ') + ')';
});

console.log(`-- Catálogo de GestoPago (${productos.length} productos), generado con tools/generar_catalogo.js
-- a partir del CSV del catálogo. No editar a mano: regenerar desde el CSV.

ALTER TABLE catalogo_productos_pago DROP CONSTRAINT IF EXISTS ck_catalogo_destino;
ALTER TABLE catalogo_productos_pago ADD CONSTRAINT ck_catalogo_destino
    CHECK (tipo_destino IN ('TELEFONO', 'REFERENCIA', 'NINGUNO'));

ALTER TABLE catalogo_productos_pago
    ADD COLUMN IF NOT EXISTS servicio              TEXT,
    ADD COLUMN IF NOT EXISTS id_cat_tipo_servicio  INTEGER,
    ADD COLUMN IF NOT EXISTS categoria             TEXT,
    ADD COLUMN IF NOT EXISTS tipo_front            INTEGER,
    ADD COLUMN IF NOT EXISTS tipo_referencia       TEXT,
    ADD COLUMN IF NOT EXISTS comision              NUMERIC(15,2) NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS leyenda               TEXT,
    ADD COLUMN IF NOT EXISTS muestra_ayuda         BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS id_producto_consulta  INTEGER;

-- Productos de ejemplo que no existen en GestoPago (solo si nunca se usaron en un pago)
DELETE FROM catalogo_productos_pago c
 WHERE c.servicio IS NULL
   AND NOT EXISTS (SELECT 1 FROM pagos p WHERE p.id_producto = c.id_producto);

INSERT INTO catalogo_productos_pago (id_producto, id_servicio, nombre, tipo_destino, monto_minimo, monto_maximo,
    montos_permitidos, activo, servicio, id_cat_tipo_servicio, categoria, tipo_front, tipo_referencia, comision,
    leyenda, muestra_ayuda, id_producto_consulta)
VALUES
${filas.join(',\n')}
ON CONFLICT (id_producto) DO UPDATE SET
    id_servicio = EXCLUDED.id_servicio, nombre = EXCLUDED.nombre, tipo_destino = EXCLUDED.tipo_destino,
    monto_minimo = EXCLUDED.monto_minimo, monto_maximo = EXCLUDED.monto_maximo,
    montos_permitidos = EXCLUDED.montos_permitidos, activo = EXCLUDED.activo, servicio = EXCLUDED.servicio,
    id_cat_tipo_servicio = EXCLUDED.id_cat_tipo_servicio, categoria = EXCLUDED.categoria,
    tipo_front = EXCLUDED.tipo_front, tipo_referencia = EXCLUDED.tipo_referencia, comision = EXCLUDED.comision,
    leyenda = EXCLUDED.leyenda, muestra_ayuda = EXCLUDED.muestra_ayuda,
    id_producto_consulta = EXCLUDED.id_producto_consulta;

CREATE INDEX IF NOT EXISTS idx_catalogo_servicio  ON catalogo_productos_pago (id_servicio);
CREATE INDEX IF NOT EXISTS idx_catalogo_categoria ON catalogo_productos_pago (categoria, activo);`);
