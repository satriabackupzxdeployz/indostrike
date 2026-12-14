import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/models/vec3.dart';

void main() {
  group('Vec3', () {
    test('operasi vektor dasar', () {
      const a = Vec3(1, 2, 3);
      const b = Vec3(4, 5, 6);
      expect(a + b, const Vec3(5, 7, 9));
      expect(b - a, const Vec3(3, 3, 3));
      expect(a * 2, const Vec3(2, 4, 6));
      expect(a.dot(b), 32);
    });

    test('normalisasi tidak membagi dengan nol', () {
      expect(Vec3.zero.normalized(), Vec3.zero);
      expect(const Vec3(0, 0, -5).normalized().length, closeTo(1, 1e-9));
    });

    test('serialisasi bolak-balik', () {
      const v = Vec3(1.25, -3.5, 9);
      expect(Vec3.from(v.toJson()), v);
      expect(Vec3.tryFrom('bukan map'), isNull);
    });

    test('dipakai buat jarak spatial audio', () {
      expect(const Vec3(0, 0, 0).distanceTo(const Vec3(3, 4, 0)), 5);
    });
  });
}
