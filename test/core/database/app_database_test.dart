import 'package:flutter_test/flutter_test.dart';
import 'package:formlab/core/database/app_database.dart';
import 'package:formlab/core/database/database_tables.dart';
import 'package:formlab/core/database/models/daily_checkin.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    db = AppDatabase.forTesting(
      databaseFactory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('stores, reads, updates and removes user_preferences', () async {
    expect(await db.getPreference(PreferenceKeys.themeMode), isNull);

    await db.setPreference(PreferenceKeys.themeMode, 'dark');
    expect(await db.getPreference(PreferenceKeys.themeMode), 'dark');

    await db.setPreference(PreferenceKeys.themeMode, 'light');
    expect(await db.getPreference(PreferenceKeys.themeMode), 'light');

    await db.removePreference(PreferenceKeys.themeMode);
    expect(await db.getPreference(PreferenceKeys.themeMode), isNull);
  });

  test('upserts and queries daily_checkins ordered by date', () async {
    final now = DateTime.utc(2026, 12, 18, 8, 0);
    final checkin = DailyCheckin(
      checkinDate: '2026-12-18',
      sleepHours: 7.5,
      energyLevel: 4,
      sorenessLevel: 2,
      readinessStatus: ReadinessLevel.optimal,
      notes: 'Buen descanso',
      createdAt: now,
      updatedAt: now,
    );

    await db.upsertDailyCheckin(checkin);

    final loaded = await db.getCheckinByDate('2026-12-18');
    expect(loaded, isNotNull);
    expect(loaded!.sleepHours, 7.5);
    expect(loaded.energyLevel, 4);
    expect(loaded.sorenessLevel, 2);
    expect(loaded.readinessStatus, ReadinessLevel.optimal);

    final recent = await db.getRecentCheckins();
    expect(recent, hasLength(1));
    expect(recent.first.checkinDate, '2026-12-18');
  });
}
