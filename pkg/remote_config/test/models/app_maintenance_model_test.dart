import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:remote_config/models/app_maintenance_model.dart';

void main() {
  final startsAt = DateTime.utc(2026, 12, 5, 21, 30);
  final until = DateTime.utc(2026, 12, 5, 22);
  final announceFrom = DateTime.utc(2026, 12, 5, 20);

  AppMaintenanceModel announced() => AppMaintenanceModel(
    isActive: false,
    message: const {'en': 'Server upgrade', 'de': 'Server-Upgrade'},
    until: until,
    announceFrom: announceFrom,
    startsAt: startsAt,
  );

  group('AppMaintenanceModel', () {
    test('def factory is inactive', () {
      expect(
        AppMaintenanceModel.def(),
        const AppMaintenanceModel(isActive: false),
      );
    });

    test('fromMap defaults isActive to false', () {
      expect(
        AppMaintenanceModel.fromMap(const {}),
        const AppMaintenanceModel(isActive: false),
      );
    });

    test('fromJson reads the legacy value with no extra fields', () {
      expect(
        AppMaintenanceModel.fromJson('{"isActive":true}'),
        const AppMaintenanceModel(isActive: true),
      );
    });

    test('fromJson reads message, until, announceFrom and startsAt', () {
      final model = AppMaintenanceModel.fromJson(
        jsonEncode({
          'isActive': false,
          'message': {'en': ' Server upgrade ', 'de': 'Server-Upgrade'},
          'until': '2026-12-05T22:00:00Z',
          'announceFrom': '2026-12-05T21:00:00+01:00',
          'startsAt': '2026-12-05T21:30:00.000Z',
        }),
      );

      expect(model, announced());
      expect(model.until!.isUtc, isTrue);
    });

    test('a non-bool isActive reads as inactive', () {
      expect(
        AppMaintenanceModel.fromMap(const {'isActive': 'true'}).isActive,
        isFalse,
      );
    });

    test('dates without a zone, malformed or of another type are dropped', () {
      final model = AppMaintenanceModel.fromMap(const {
        'isActive': true,
        'until': '2026-12-05T22:00:00',
        'announceFrom': '2026-12-05',
        'startsAt': 1733434200000,
      });

      expect(model.until, isNull);
      expect(model.announceFrom, isNull);
      expect(model.startsAt, isNull);
      expect(
        AppMaintenanceModel.fromMap(const {'until': '2026-13-45T99:99:99Z'})
            .until,
        isNull,
      );
      expect(
        AppMaintenanceModel.fromMap(const {'until': '2026-02-31T10:00:00Z'})
            .until,
        isNull,
      );
      expect(
        AppMaintenanceModel.fromMap(const {'until': 'tomorrow Z'}).until,
        isNull,
      );
    });

    test('an instant without seconds is read', () {
      expect(
        AppMaintenanceModel.fromMap(const {'until': '2026-12-05T22:00Z'}).until,
        DateTime.utc(2026, 12, 5, 22),
      );
    });

    test('message keeps only non-blank string entries', () {
      final model = AppMaintenanceModel.fromMap(const {
        'message': {'en': 'Hi', 'de': '  ', 'el': 3, 'fr': null},
      });
      expect(model.message, const {'en': 'Hi'});
      expect(
        AppMaintenanceModel.fromMap(const {'message': 'Hi'}).message,
        isEmpty,
      );
    });

    test('round-trips through map and json', () {
      for (final model in [
        const AppMaintenanceModel(isActive: true),
        announced(),
      ]) {
        expect(AppMaintenanceModel.fromMap(model.toMap()), model);
        expect(AppMaintenanceModel.fromJson(model.toJson()), model);
        expect(json.decode(model.toJson()), model.toMap());
      }
    });

    test('toMap omits the fields that are not set', () {
      expect(AppMaintenanceModel.def().toMap(), {'isActive': false});
      expect(AppMaintenanceModel.def().toJson(), '{"isActive":false}');
    });

    test('toMap writes the instants in UTC', () {
      final model = AppMaintenanceModel(
        isActive: true,
        until: DateTime.utc(2026, 12, 5, 22).toLocal(),
      );
      expect(model.toMap()['until'], '2026-12-05T22:00:00.000Z');
    });

    test('copyWith overrides each field', () {
      const model = AppMaintenanceModel(isActive: false);
      expect(
        model.copyWith(isActive: true),
        const AppMaintenanceModel(isActive: true),
      );
      expect(
        model.copyWith(
          message: const {'en': 'Server upgrade', 'de': 'Server-Upgrade'},
          until: until,
          announceFrom: announceFrom,
          startsAt: startsAt,
        ),
        announced(),
      );
      expect(announced().copyWith(), announced());
    });

    test('props include every field', () {
      expect(
        const AppMaintenanceModel(isActive: true) ==
            const AppMaintenanceModel(isActive: false),
        isFalse,
      );
      expect(announced() == announced().copyWith(until: startsAt), isFalse);
      expect(
        announced() == announced().copyWith(message: const {'en': 'Other'}),
        isFalse,
      );
    });

    test('messageFor picks the language, then en, then nothing', () {
      expect(announced().messageFor('de'), 'Server-Upgrade');
      expect(announced().messageFor('ru'), 'Server upgrade');
      expect(
        const AppMaintenanceModel(
          isActive: true,
          message: {'de': 'Server-Upgrade'},
        ).messageFor('ru'),
        isNull,
      );
      expect(AppMaintenanceModel.def().messageFor('en'), isNull);
    });

    test('isAnnouncedAt holds from announceFrom until startsAt', () {
      final model = announced();
      expect(
        model.isAnnouncedAt(announceFrom.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(model.isAnnouncedAt(announceFrom), isTrue);
      expect(
        model.isAnnouncedAt(startsAt.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(model.isAnnouncedAt(startsAt), isFalse);
    });

    test('isAnnouncedAt is false while active or without a window', () {
      final now = announceFrom.add(const Duration(minutes: 1));
      expect(announced().copyWith(isActive: true).isAnnouncedAt(now), isFalse);
      expect(
        AppMaintenanceModel(
          isActive: false,
          startsAt: startsAt,
        ).isAnnouncedAt(now),
        isFalse,
      );
      expect(
        AppMaintenanceModel(
          isActive: false,
          announceFrom: announceFrom,
        ).isAnnouncedAt(now),
        isFalse,
      );
    });

    test('expectedDuration runs from startsAt to until', () {
      expect(announced().expectedDuration, const Duration(minutes: 30));
      expect(
        AppMaintenanceModel(isActive: false, until: until).expectedDuration,
        isNull,
      );
      expect(
        AppMaintenanceModel(
          isActive: false,
          startsAt: startsAt,
        ).expectedDuration,
        isNull,
      );
      expect(
        AppMaintenanceModel(
          isActive: false,
          startsAt: until,
          until: startsAt,
        ).expectedDuration,
        isNull,
      );
    });
  });
}
