import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

class Campo extends StatelessWidget {
  const Campo({
    super.key,
    required this.label,
    required this.controller,
    this.obscure = false,
    this.keyboard,
    this.suffix,
    this.readOnly = false,
    this.onTap,
    this.locked = false,
    this.validator,
    this.suffixIcon,
    this.prefixIcon,
    this.onChanged,
    this.inputFormatters,
    this.autofillHints,
    this.hint,
    this.ayuda,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboard;
  final String? suffix;
  final bool readOnly;
  final VoidCallback? onTap;
  final bool locked;
  final String? Function(String?)? validator;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final String? hint;
  final String? ayuda;

  /// Mensaje en rojo debajo del campo, calculado por la pantalla mientras se escribe.
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboard,
            inputFormatters: inputFormatters,
            autofillHints: autofillHints,
            readOnly: readOnly || locked,
            onTap: onTap,
            validator: validator,
            onChanged: onChanged,
            style: TextStyle(
              color: locked ? CrediColors.muted : CrediColors.texto,
            ),
            decoration: InputDecoration(
              hintText: hint,
              helperText: ayuda,
              helperMaxLines: 2,
              errorText: error,
              errorMaxLines: 2,
              helperStyle: TextStyle(color: CrediColors.muted, fontSize: 12),
              suffixText: suffix,
              prefixIcon: prefixIcon,
              suffixIcon: locked
                  ? const Icon(Icons.lock_outline, size: 20)
                  : suffixIcon,
              fillColor: locked ? CrediColors.superficieAlt : null,
            ),
          ),
        ],
      ),
    );
  }
}

class CampoClave extends StatefulWidget {
  const CampoClave({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.onChanged,
    this.locked = false,
    this.autofillHints,
    this.hint,
    this.requisitos = false,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool locked;
  final Iterable<String>? autofillHints;
  final String? hint;
  final bool requisitos;

  @override
  State<CampoClave> createState() => _CampoClaveState();
}

class _CampoClaveState extends State<CampoClave> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Campo(
          label: widget.label,
          controller: widget.controller,
          obscure: !_visible,
          locked: widget.locked,
          validator: widget.validator,
          hint: widget.hint,
          onChanged: (valor) {
            if (widget.requisitos) setState(() {});
            widget.onChanged?.call(valor);
          },
          autofillHints: widget.autofillHints,
          prefixIcon: const Icon(Icons.lock_outline),
          keyboard: _visible
              ? TextInputType.visiblePassword
              : TextInputType.text,
          suffixIcon: IconButton(
            tooltip: _visible ? 'Ocultar contraseña' : 'Mostrar contraseña',
            onPressed: widget.locked
                ? null
                : () => setState(() => _visible = !_visible),
            // El ojo muestra lo que está pasando: abierto = se ve, tachado = está oculta.
            icon: Icon(
              _visible
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        if (widget.requisitos) RequisitosClave(clave: widget.controller.text),
      ],
    );
  }
}

class RequisitosClave extends StatelessWidget {
  const RequisitosClave({super.key, required this.clave});

  final String clave;

  @override
  Widget build(BuildContext context) {
    final reglas = <(String, bool)>[
      ('Mínimo 8 caracteres', clave.length >= 8),
      ('Una letra mayúscula', RegExp(r'[A-Z]').hasMatch(clave)),
      ('Un número', RegExp(r'\d').hasMatch(clave)),
      ('Un símbolo, como ! @ #', RegExp(r'[^A-Za-z0-9]').hasMatch(clave)),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tu contraseña debe tener:',
            style: TextStyle(
              color: CrediColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...reglas.map((regla) {
            final cumple = regla.$2;
            final color = cumple ? CrediColors.verde : CrediColors.muted;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    cumple ? Icons.check_circle : Icons.circle_outlined,
                    size: 16,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    regla.$1,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cumple ? CrediColors.verde : CrediColors.muted,
                      fontWeight: cumple ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class BotonVino extends StatelessWidget {
  const BotonVino({
    super.key,
    required this.texto,
    required this.onPressed,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final bloqueado = cargando || onPressed == null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: CrediColors.vinoBoton,
          disabledBackgroundColor: CrediColors.vinoBoton.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: bloqueado ? null : onPressed,
        child: cargando
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Text(
                texto,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

class ChipEstado extends StatelessWidget {
  const ChipEstado({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final atrasado =
        texto.contains('ATRAS') ||
        texto.contains('VENC') ||
        texto.contains('RETRAS') ||
        texto.contains('RECHAZ');
    final pendiente =
        texto.contains('PEND') ||
        texto.contains('PARCIAL') ||
        texto.contains('ABONO');
    final cancelado =
        texto.contains('CANCEL') ||
        (texto.contains('SIN') &&
            !texto.contains('SIN RETRAS') &&
            !texto.contains('AL DÍA'));
    final informativo = texto.contains('COMPAR') || texto.contains('INFO');
    final color = atrasado
        ? CrediColors.rojo
        : pendiente
        ? CrediColors.ambar
        : cancelado
        ? CrediColors.azul
        : informativo
        ? CrediColors.azul
        : CrediColors.verde;
    final fondo = atrasado
        ? CrediColors.rojoSuave
        : pendiente
        ? CrediColors.ambarSuave
        : cancelado || informativo
        ? CrediColors.azulSuave
        : CrediColors.verdeSuave;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AvatarIni extends StatelessWidget {
  const AvatarIni({super.key, required this.texto, this.radio = 22});

  final String texto;
  final double radio;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radio,
      backgroundColor: CrediColors.vinoOscuro,
      child: Text(
        texto,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class Tarjeta extends StatelessWidget {
  const Tarjeta({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.franja,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  /// Franja de color a la izquierda: rojo para lo vencido, verde para lo al día.
  final Color? franja;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? CrediColors.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: CrediColors.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: franja == null
              ? null
              : BoxDecoration(
                  border: Border(left: BorderSide(color: franja!, width: 5)),
                ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: CrediColors.texto),
            child: Padding(padding: const EdgeInsets.all(14), child: child),
          ),
        ),
      ),
    );
  }
}

PreferredSizeWidget barra(
  String titulo, {
  List<Widget>? actions,
  bool atras = true,
}) {
  return AppBar(
    automaticallyImplyLeading: atras,
    elevation: 0,
    centerTitle: true,
    title: Text(
      titulo,
      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
    ),
    actions: actions,
  );
}

void aviso(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
}

Color get rojoAlerta => CrediColors.rojo;

/// Barra «3 de 8 cuotas pagadas».
class BarraAvance extends StatelessWidget {
  const BarraAvance({super.key, required this.pagadas, required this.total});

  final int pagadas;
  final int total;

  @override
  Widget build(BuildContext context) {
    final valor = total <= 0 ? 0.0 : (pagadas / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: valor,
            minHeight: 6,
            color: CrediColors.verde,
            backgroundColor: CrediColors.borde,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$pagadas de $total cuotas pagadas',
          style: TextStyle(color: CrediColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}

/// Mensaje amable cuando una lista está vacía, con un botón para empezar.
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.detalle,
    this.textoBoton,
    this.onBoton,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final String? textoBoton;
  final VoidCallback? onBoton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: CrediColors.rosaSuave,
              shape: BoxShape.circle,
            ),
            child: Icon(icono, size: 34, color: CrediColors.vino),
          ),
          const SizedBox(height: 14),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            detalle,
            textAlign: TextAlign.center,
            style: TextStyle(color: CrediColors.muted, height: 1.4),
          ),
          if (textoBoton != null && onBoton != null) ...[
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CrediColors.vinoBoton,
              ),
              onPressed: onBoton,
              child: Text(textoBoton!),
            ),
          ],
        ],
      ),
    );
  }
}

class FiltroChip extends StatelessWidget {
  const FiltroChip({
    super.key,
    required this.texto,
    required this.activo,
    required this.onTap,
  });

  final String texto;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(texto),
        selected: activo,
        selectedColor: CrediColors.vinoBoton,
        labelStyle: TextStyle(
          color: activo ? Colors.white : CrediColors.texto,
          fontWeight: FontWeight.w700,
        ),
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
