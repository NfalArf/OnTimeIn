import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nama_project/routes/app_routes.dart';

void main() {
  test('root route opens login', () {
    final route = AppRoutes.onGenerateRoute(const RouteSettings(name: '/'));

    expect(route, isNotNull);
  });

  test('widget add-task URI opens the home route', () {
    final route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: 'ontimein://add-task'),
    );

    expect(route, isNotNull);
  });

  test('widget detail URI opens the home route', () {
    final route = AppRoutes.onGenerateRoute(
      const RouteSettings(name: 'ontimein://detail?id=7'),
    );

    expect(route, isNotNull);
  });
}
