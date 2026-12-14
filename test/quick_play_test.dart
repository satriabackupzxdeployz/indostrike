import 'package:flutter_test/flutter_test.dart';
import 'package:indo_strike/models/room.dart';

void main() {
  group('Kode room umum FFA', () {
    test('selalu 5 karakter, diawali Q, dan stabil dalam jendela yang sama',
        () {
      final a = RoomCode.quickFfa();
      final b = RoomCode.quickFfa();
      expect(a.length, 5);
      expect(a.startsWith('Q'), isTrue);
      expect(a, b);
    });

    test('percobaan berbeda menghasilkan kode berbeda', () {
      expect(
          RoomCode.quickFfa(attempt: 0), isNot(RoomCode.quickFfa(attempt: 1)));
    });

    test('kode acak manual tetap 5 karakter', () {
      expect(RoomCode.generate().length, 5);
    });
  });

  group('Room', () {
    test('copyWith mengubah state tanpa membuang field lain', () {
      const room = Room(code: 'A7K2M', hostId: 'satria', mode: GameMode.ffa);
      final playing = room.copyWith(state: RoomState.main, isQuick: true);
      expect(playing.code, 'A7K2M');
      expect(playing.hostId, 'satria');
      expect(playing.mode, GameMode.ffa);
      expect(playing.state, RoomState.main);
      expect(playing.isQuick, isTrue);
    });

    test('deskripsi mode nggak kosong', () {
      for (final mode in GameMode.values) {
        expect(mode.description.trim(), isNotEmpty);
      }
    });
  });
}
