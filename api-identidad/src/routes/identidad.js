const express = require('express');
const { supabaseGet } = require('../db');

const router = express.Router();

function validarDocumento(tipo, numero) {
  const t = (tipo || '').trim().toLowerCase();
  const n = (numero || '').trim();

  if (t !== 'dni' && t !== 'carnet') {
    return { error: 'tipo debe ser dni o carnet' };
  }
  if (t === 'dni') {
    if (!/^\d{8}$/.test(n)) {
      return { error: 'El DNI debe tener 8 dígitos' };
    }
  } else if (!/^[A-Za-z0-9]{9}$/.test(n)) {
    return { error: 'El carné de extranjería tiene 9 caracteres' };
  }
  return { tipo: t, numero: n };
}

function nombreCompleto(fila) {
  return [fila.nombres, fila.apellido_paterno, fila.apellido_materno]
    .map((p) => (p || '').trim())
    .filter(Boolean)
    .join(' ');
}

router.get('/', async (req, res) => {
  const validacion = validarDocumento(req.query.tipo, req.query.numero);
  if (validacion.error) {
    return res.status(400).json({
      encontrado: false,
      mensaje: validacion.error,
    });
  }

  try {
    const filas = await supabaseGet('personas', {
      select:
        'tipo_documento,numero_documento,nombres,apellido_paterno,apellido_materno,telefono,direccion,estado',
      tipo_documento: `eq.${validacion.tipo}`,
      numero_documento: `eq.${validacion.numero}`,
      estado: 'eq.activo',
      limit: '1',
    });

    const fila = Array.isArray(filas) ? filas[0] : null;
    if (!fila) {
      return res.status(404).json({
        encontrado: false,
        mensaje: 'No se encontró una persona activa con ese documento',
      });
    }

    return res.json({
      encontrado: true,
      tipo: fila.tipo_documento,
      numero: fila.numero_documento,
      nombres: fila.nombres,
      apellidoPaterno: fila.apellido_paterno,
      apellidoMaterno: fila.apellido_materno,
      nombreCompleto: nombreCompleto(fila),
      telefono: fila.telefono || '',
      direccion: fila.direccion || '',
      estado: fila.estado,
    });
  } catch (e) {
    console.error('Error consultando personas:', e.message);
    return res.status(503).json({
      encontrado: false,
      mensaje: 'No se pudo consultar el servicio de identidad',
    });
  }
});

module.exports = router;
