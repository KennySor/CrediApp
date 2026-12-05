const crypto = require('crypto');

// Por defecto: misma publishable key de Supabase (lib/supabase_auth_service.dart).
const API_KEY_DEFAULT = 'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG';

function apiKeyMiddleware(req, res, next) {
  const esperada = process.env.API_KEY || API_KEY_DEFAULT;
  const recibida =
    req.header('x-api-key') ||
    (req.header('authorization') || '').replace(/^Bearer\s+/i, '').trim() ||
    '';

  const a = Buffer.from(recibida);
  const b = Buffer.from(esperada);

  if (!recibida || a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
    return res.status(401).json({
      encontrado: false,
      mensaje:
        'API key inválida o ausente. Envía el header x-api-key con la publishable key de Supabase.',
    });
  }

  return next();
}

module.exports = { apiKeyMiddleware };
