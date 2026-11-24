import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/features/agenda/domain/activity.dart';

Activity _activity(
  String id,
  DateTime date,
  String start, {
  ActivityCategory category = ActivityCategory.cleaning,
  String title = 'Actividad',
}) => Activity(
  id: id,
  flatId: 'flat-1',
  createdBy: 'paula',
  title: title,
  date: date,
  startTime: LocalTime.parse(start),
  category: category,
);

void main() {
  group('LocalTime', () {
    test('parses database times and formats them as HH:mm', () {
      final time = LocalTime.parse('09:05:00');
      expect(time, const LocalTime(9, 5));
      expect(time.format(), '09:05');
      expect(time.toDb(), '09:05:00');
      expect(LocalTime.parse('17:30').format(), '17:30');
    });

    test('compares by hour and minute', () {
      expect(const LocalTime(9, 0).isBefore(const LocalTime(9, 1)), isTrue);
      expect(const LocalTime(18, 0).isBefore(const LocalTime(17, 59)), isFalse);
    });
  });

  test('the agenda is grouped by day and ordered by time', () {
    final days = groupAgenda([
      _activity('c', DateTime(2026, 10, 6), '18:00'),
      _activity('a', DateTime(2026, 10, 5), '10:00'),
      _activity('b', DateTime(2026, 10, 6), '09:30'),
    ]);

    expect(days.map((d) => d.date), [
      DateTime(2026, 10, 5),
      DateTime(2026, 10, 6),
    ]);
    expect(days.last.activities.map((a) => a.id), ['b', 'c']);
  });

  test('the category filter keeps only that category and drops empty days', () {
    final days = groupAgenda([
      _activity('a', DateTime(2026, 10, 5), '10:00'),
      _activity(
        'b',
        DateTime(2026, 10, 6),
        '17:00',
        category: ActivityCategory.technician,
      ),
    ], category: ActivityCategory.technician);

    expect(days, hasLength(1));
    expect(days.single.activities.single.id, 'b');
  });

  test('a selected day keeps only that day', () {
    final days = groupAgenda([
      _activity('a', DateTime(2026, 10, 5), '10:00'),
      _activity('b', DateTime(2026, 10, 6), '17:00'),
    ], day: DateTime(2026, 10, 6));

    expect(days.single.activities.single.id, 'b');
  });

  test('categories map to the database values', () {
    expect(ActivityCategory.parse('technician'), ActivityCategory.technician);
    expect(ActivityCategory.technician.dbValue, 'technician');
    expect(() => ActivityCategory.parse('party'), throwsArgumentError);
  });

  test('the day picker opens on today when there are activities today', () {
    final activities = [
      _activity('past', DateTime(2026, 10, 1), '09:00'),
      _activity('today', DateTime(2026, 10, 6), '08:00'),
      _activity('later', DateTime(2026, 10, 9), '09:00'),
    ];
    // At 20:00 the 08:00 activity of today still counts as today.
    expect(
      pickerStartDay(activities, DateTime(2026, 10, 6, 20)),
      DateTime(2026, 10, 6),
    );
    expect(
      pickerStartDay(activities, DateTime(2026, 10, 20)),
      DateTime(2026, 10, 9),
    );
    expect(
      pickerStartDay(const [], DateTime(2026, 10, 6, 20)),
      DateTime(2026, 10, 6),
    );
  });

  group('upcomingActivities', () {
    test('keeps what has not finished yet, soonest first', () {
      final now = DateTime(2026, 10, 6, 12, 30);
      final activities = [
        _activity('later', DateTime(2026, 10, 8), '09:00'),
        _activity('past-day', DateTime(2026, 10, 5), '20:00'),
        _activity('this-morning', DateTime(2026, 10, 6), '09:00'),
        _activity('this-evening', DateTime(2026, 10, 6), '17:00'),
      ];

      expect(upcomingActivities(activities, now).map((a) => a.id), [
        'this-evening',
        'later',
      ]);
    });

    test('an activity in progress counts until its end time', () {
      final now = DateTime(2026, 10, 6, 12, 30);
      final ongoing = Activity(
        id: 'ongoing',
        flatId: 'flat-1',
        createdBy: 'paula',
        title: 'Limpieza',
        date: DateTime(2026, 10, 6),
        startTime: const LocalTime(12, 0),
        endTime: const LocalTime(13, 0),
        category: ActivityCategory.cleaning,
      );

      expect(upcomingActivities([ongoing], now), [ongoing]);
      expect(
        upcomingActivities([ongoing], DateTime(2026, 10, 6, 13, 1)),
        isEmpty,
      );
    });
  });
}
