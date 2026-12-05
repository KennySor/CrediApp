// Mismas credenciales públicas que lib/supabase_auth_service.dart / lib/main.dart
const supabaseUrl = (
  process.env.SUPABASE_URL ||
  'https://ijlqgyvjqnrdinolekil.supabase.co'
).replace(/\/$/, '');

const supabaseKey =
  process.env.SUPABASE_KEY ||
  'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG';

/** Cabeceras para PostgREST (solo lectura HTTP; sin Realtime/WebSocket). */
function supabaseHeaders() {
  return {
    apikey: supabaseKey,
    Authorization: `Bearer ${supabaseKey}`,
    Accept: 'application/json',
  };
}

/**
 * GET a una tabla vía REST de Supabase.
 * @param {string} tabla
 * @param {Record<string, string>} query
 */
async function supabaseGet(tabla, query) {
  const url = new URL(`${supabaseUrl}/rest/v1/${tabla}`);
  for (const [clave, valor] of Object.entries(query)) {
    url.searchParams.set(clave, valor);
  }

  const respuesta = await fetch(url, {
    method: 'GET',
    headers: supabaseHeaders(),
  });

  const texto = await respuesta.text();
  let data = null;
  if (texto) {
    try {
      data = JSON.parse(texto);
    } catch {
      data = texto;
    }
  }

  if (!respuesta.ok) {
    const mensaje =
      (data && data.message) ||
      (data && data.error) ||
      `Supabase HTTP ${respuesta.status}`;
    const error = new Error(mensaje);
    error.status = respuesta.status;
    error.data = data;
    throw error;
  }

  return data;
}

module.exports = { supabaseUrl, supabaseGet };
