import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data.dart';
import 'mensajes_cobro.dart';
import 'theme.dart';

Color get _verdeWhatsapp => CrediColors.whatsapp;

/// Nombre de quien cobra, para firmar los mensajes.
String nombreDelPrestamista() {
  if (store.nombre.trim().isNotEmpty) return store.nombre.trim();
  return Supabase.instance.client.auth.currentUser?.userMetadata?['nombre']
          ?.toString()
          .trim() ??
      '';
}

/// Abre WhatsApp en el chat del cliente con el mensaje ya escrito.
/// Solo falta tocar «Enviar»; el texto se puede corregir antes.
Future<void> abrirWhatsapp(
  BuildContext context,
  String telefono,
  String mensaje,
) => abrirWhatsappCon(ScaffoldMessenger.of(context), telefono, mensaje);

/// Igual que [abrirWhatsapp], para usarlo cuando la pantalla ya se cerró (por ejemplo desde un SnackBar).
Future<void> abrirWhatsappCon(
  ScaffoldMessengerState messenger,
  String telefono,
  String mensaje,
) async {
  void decir(String texto) =>
      messenger.showSnackBar(SnackBar(content: Text(texto)));

  final numero = telefonoParaWhatsapp(telefono);
  if (numero == null) {
    decir('Este cliente no tiene un celular válido. Corrígelo en su ficha.');
    return;
  }
  final enlace = Uri.parse(
    'https://wa.me/$numero?text=${Uri.encodeComponent(mensaje)}',
  );
  try {
    final abierto = await launchUrl(
      enlace,
      mode: LaunchMode.externalApplication,
    );
    if (!abierto)
      decir('No se pudo abrir WhatsApp. Revisa que esté instalado.');
  } catch (_) {
    decir('No se pudo abrir WhatsApp. Revisa que esté instalado.');
  }
}

Future<void> llamarCliente(BuildContext context, String telefono) async {
  final messenger = ScaffoldMessenger.of(context);
  final numero = telefonoParaWhatsapp(telefono);
  if (numero == null) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Este cliente no tiene un celular válido. Corrígelo en su ficha.',
        ),
      ),
    );
    return;
  }
  try {
    final abierto = await launchUrl(Uri(scheme: 'tel', path: '+$numero'));
    if (!abierto) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo abrir el teléfono.')),
      );
    }
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('No se pudo abrir el teléfono.')),
    );
  }
}

String mensajeDeCuota(Cliente cliente, Prestamo prestamo, Cuota cuota) {
  final vence = parseFecha(cuota.fecha) ?? DateTime.now();
  return mensajeRecordatorio(
    cliente: cliente.nombre,
    prestamista: nombreDelPrestamista(),
    codigo: prestamo.codigo,
    cuotaNumero: cuota.numero,
    vence: vence,
    saldo: cuota.saldoPendiente,
    ahora: DateTime.now(),
  );
}

/// Dos botones: recordar por WhatsApp (mensaje listo) y llamar.
class AccionesContacto extends StatelessWidget {
  const AccionesContacto({
    super.key,
    required this.cliente,
    required this.prestamo,
    required this.cuota,
  });

  final Cliente cliente;
  final Prestamo prestamo;
  final Cuota cuota;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: _verdeWhatsapp,
              side: BorderSide(color: _verdeWhatsapp),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => abrirWhatsapp(
              context,
              cliente.telefono,
              mensajeDeCuota(cliente, prestamo, cuota),
            ),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: const Text('Recordar por WhatsApp'),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Llamar',
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: CrediColors.vino,
              side: BorderSide(color: CrediColors.vino),
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            onPressed: () => llamarCliente(context, cliente.telefono),
            child: const Icon(Icons.call_outlined, size: 20),
          ),
        ),
      ],
    );
  }
}
