import 'package:crediapp/cronograma_preview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('S/ 1,000 al 20% en 4 semanas son cuatro letras de S/ 300', () {
    final letras = letrasDelPrestamo(
      monto: 1000,
      tasa: 20,
      cuotas: 4,
      frecuencia: 'Semanal',
      emision: DateTime(2026, 12, 2),
    );

    expect(totalADevolver(letras), 1200);
    expect(letras.map((l) => l.monto).toList(), [300, 300, 300, 300]);
    expect(letras.first.fecha, DateTime(2026, 12, 9));
    expect(letras.last.fecha, DateTime(2026, 12, 30));
    expect(fechaLetra(letras.first.fecha), 'miércoles, 09 dic. 2026');
    expect(avisoPrimeraCuota('Semanal'), contains('7 días'));
    expect(avisoPrimeraCuota('Semanal'), contains('misma hora'));
  });

  test('Diaria: una cuota por día, a la misma hora, hasta 60', () {
    final letras = letrasDelPrestamo(
      monto: 500,
      tasa: 10,
      cuotas: 5,
      frecuencia: 'Diaria',
      emision: DateTime(2026, 12, 2, 15, 30),
    );

    expect(letras.length, 5);
    expect(totalADevolver(letras), 550);
    expect(letras.first.fecha, DateTime(2026, 12, 3, 15, 30));
    expect(letras.last.fecha, DateTime(2026, 12, 7, 15, 30));
    expect(topeCuotas('Diaria'), 60);
    expect(avisoPrimeraCuota('Diaria'), contains('1 día'));
    expect(
      letrasDelPrestamo(
        monto: 500,
        tasa: 10,
        cuotas: 61,
        frecuencia: 'Diaria',
        emision: DateTime(2026, 12, 2),
      ),
      isEmpty,
    );
  });

  test('La hora de entrega se conserva en cada vencimiento', () {
    final letras = letrasDelPrestamo(
      monto: 1000,
      tasa: 20,
      cuotas: 2,
      frecuencia: 'Semanal',
      emision: DateTime(2026, 12, 2, 17, 40),
    );

    expect(letras.first.fecha, DateTime(2026, 12, 9, 17, 40));
    expect(letras.last.fecha, DateTime(2026, 12, 16, 17, 40));
    expect(fechaLetra(letras.first.fecha), 'miércoles, 09 dic. 2026, 17:40');
  });

  test(
    'Quincenal y mensual mueven la fecha un periodo, sin cambiar el total',
    () {
      final quincenal = letrasDelPrestamo(
        monto: 1000,
        tasa: 20,
        cuotas: 2,
        frecuencia: 'Quincenal',
        emision: DateTime(2026, 12, 2),
      );
      final mensual = letrasDelPrestamo(
        monto: 1000,
        tasa: 20,
        cuotas: 2,
        frecuencia: 'Mensual',
        emision: DateTime(2026, 12, 2),
      );

      expect(quincenal.first.fecha, DateTime(2026, 12, 16));
      expect(mensual.first.fecha, DateTime(2027, 1, 2));
      expect(totalADevolver(quincenal), 1200);
      expect(totalADevolver(mensual), 1200);
      expect(
        letrasDelPrestamo(
          monto: 1000,
          tasa: 20,
          cuotas: 13,
          frecuencia: 'Mensual',
          emision: DateTime(2026, 12, 2),
        ),
        isEmpty,
      );
    },
  );
}
