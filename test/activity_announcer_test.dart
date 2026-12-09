import 'package:fake_async/fake_async.dart';
import 'package:fitness_tracker/features/activity/domain/activity_announcer.dart';
import 'package:fitness_tracker/features/auth/domain/entities/step_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const walking = ActivityType.walking;
  const running = ActivityType.running;
  const still = ActivityType.stationary;

  test('anuncia un estado solo tras mantenerse 2 s', () {
    fakeAsync((async) {
      final said = <String>[];
      final a = ActivityAnnouncer(onAnnounce: (m) async => said.add(m));

      a.onActivity(walking);
      async.elapse(const Duration(milliseconds: 1900));
      expect(said, isEmpty);

      async.elapse(const Duration(milliseconds: 200));
      expect(said, ['Estás caminando']);
    });
  });

  test('un parpadeo breve no dispara aviso', () {
    fakeAsync((async) {
      final said = <String>[];
      final a = ActivityAnnouncer(onAnnounce: (m) async => said.add(m));

      a.onActivity(walking);
      async.elapse(const Duration(seconds: 3)); // anuncia caminando
      said.clear();

      a.onActivity(running); // parpadeo
      async.elapse(const Duration(seconds: 1));
      a.onActivity(walking); // vuelve al estado ya anunciado
      async.elapse(const Duration(seconds: 5));

      expect(said, isEmpty);
    });
  });

  test('no repite el mismo estado ya anunciado', () {
    fakeAsync((async) {
      final said = <String>[];
      final a = ActivityAnnouncer(onAnnounce: (m) async => said.add(m));

      for (var i = 0; i < 20; i++) {
        a.onActivity(walking); // el detector repite cada 500 ms
        async.elapse(const Duration(milliseconds: 500));
      }

      expect(said, ['Estás caminando']);
    });
  });

  test('cambio real de caminar a correr y de vuelta', () {
    fakeAsync((async) {
      final said = <String>[];
      final a = ActivityAnnouncer(onAnnounce: (m) async => said.add(m));

      a.onActivity(walking);
      async.elapse(const Duration(seconds: 3));
      a.onActivity(running);
      async.elapse(const Duration(seconds: 3));
      a.onActivity(walking);
      async.elapse(const Duration(seconds: 3));
      a.onActivity(still);
      async.elapse(const Duration(seconds: 3));

      expect(said, [
        'Estás caminando',
        'Estás corriendo',
        'Cambiaste a caminata',
        'Te has detenido',
      ]);
    });
  });

  test('reset permite anunciar de nuevo el primer estado', () {
    fakeAsync((async) {
      final said = <String>[];
      final a = ActivityAnnouncer(onAnnounce: (m) async => said.add(m));

      a.onActivity(still);
      async.elapse(const Duration(seconds: 3));
      a.reset();
      a.onActivity(still);
      async.elapse(const Duration(seconds: 3));

      expect(said, ['Estás quieto', 'Estás quieto']);
    });
  });
}
