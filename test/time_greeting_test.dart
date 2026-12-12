import 'package:flutter_test/flutter_test.dart';
import 'package:nama_project/utils/time_greeting.dart';

void main() {
  test('selects greeting for each local time range', () {
    expect(TimeGreeting.forDateTime(DateTime(2026, 1, 1, 4, 59)), 'Good Night');
    expect(TimeGreeting.forDateTime(DateTime(2026, 1, 1, 5)), 'Good Morning');
    expect(
      TimeGreeting.forDateTime(DateTime(2026, 1, 1, 10, 59)),
      'Good Morning',
    );
    expect(
      TimeGreeting.forDateTime(DateTime(2026, 1, 1, 11)),
      'Good Afternoon',
    );
    expect(
      TimeGreeting.forDateTime(DateTime(2026, 1, 1, 14, 59)),
      'Good Afternoon',
    );
    expect(TimeGreeting.forDateTime(DateTime(2026, 1, 1, 15)), 'Good Evening');
    expect(
      TimeGreeting.forDateTime(DateTime(2026, 1, 1, 18, 59)),
      'Good Evening',
    );
    expect(TimeGreeting.forDateTime(DateTime(2026, 1, 1, 19)), 'Good Night');
  });
}
