import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/core/formatters.dart';

void main() {
  group('Formatters', () {
    test('nama dibersihkan', () {
      expect(Formatters.cleanName('  satria   gacor  '), 'satria gacor');
    });

    test('nama kembar dapat suffix dan tetap maksimal 12 karakter', () {
      expect(Formatters.uniqueName('Satria', []), 'Satria');
      expect(Formatters.uniqueName('Satria', ['satria']), 'Satria_2');
      expect(
          Formatters.uniqueName('Satria', ['satria', 'satria_2']), 'Satria_3');
      final long = Formatters.uniqueName('SatriaGacor', ['satriagacor']);
      expect(long.length, lessThanOrEqualTo(12));
    });

    test('label senjata', () {
      expect(Formatters.weaponLabel('botol_kecap'), 'Botol Kecap');
    });
  });
}
