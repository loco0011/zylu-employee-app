import 'dart:convert';

import 'package:employee_app/models/employee.dart';
import 'package:employee_app/screens/directory_screen.dart';
import 'package:employee_app/services/employee_api.dart';
import 'package:employee_app/theme/app_theme.dart';
import 'package:employee_app/widgets/employee_card.dart';
import 'package:employee_app/widgets/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _json({
  int id = 1,
  String name = 'Aarav Mehta',
  bool active = true,
  bool highlighted = true,
}) => {
  'id': id,
  'employee_code': 'ZY-000$id',
  'name': name,
  'email': 'e$id@zylu.test',
  'designation': 'Engineer',
  'department': 'Engineering',
  'joining_date': '2017-03-14',
  'is_active': active,
  'years_of_service': 9.7,
  'tenure_label': '9 yrs 8 mos',
  'is_highlighted': highlighted,
};

Glass _cardGlass(WidgetTester t, int id) =>
    t.widget<Glass>(find.byKey(ValueKey('card-glass-$id')));

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 380, height: 300, child: child)),
);

void main() {
  group('Employee.fromJson', () {
    test('parses every field', () {
      final e = Employee.fromJson(_json());
      expect(e.id, 1);
      expect(e.employeeCode, 'ZY-0001');
      expect(e.joiningDate, DateTime(2017, 3, 14));
      expect(e.isActive, isTrue);
      expect(e.yearsOfService, 9.7);
      expect(e.isHighlighted, isTrue);
      expect(e.initials, 'AM');
    });

    test('query maps the 5+ filter to highlighted=1', () {
      const q = EmployeeQuery(status: StatusFilter.highlighted);
      expect(q.toQueryParameters(), {'highlighted': '1', 'sort': 'name'});
    });
  });

  group('EmployeeCard (AC7)', () {
    testWidgets('highlighted employee is green with a badge', (t) async {
      await t.pumpWidget(
        _host(
          EmployeeCard(
            employee: Employee.fromJson(_json(id: 1, highlighted: true)),
          ),
        ),
      );
      final g = _cardGlass(t, 1);
      expect(g.fill, AppColors.highlightFill);
      expect(g.border, AppColors.green);
      expect(find.byKey(const ValueKey('veteran-badge')), findsOneWidget);
    });

    testWidgets('non-highlighted employee is not green', (t) async {
      await t.pumpWidget(
        _host(
          EmployeeCard(
            employee: Employee.fromJson(
              _json(id: 2, active: false, highlighted: false),
            ),
          ),
        ),
      );
      final g = _cardGlass(t, 2);
      expect(g.fill, AppColors.glassFill);
      expect(g.border, isNot(AppColors.green));
      expect(find.byKey(const ValueKey('veteran-badge')), findsNothing);
      expect(find.text('Inactive'), findsOneWidget);
    });
  });

  // Android lays out its very first frame at 0 px wide. The stat bar used to
  // compute a negative tile width there and crash. Only "no crash" matters here.
  testWidgets('screen survives a 0 px wide first frame', (t) async {
    t.view.physicalSize = const Size(0, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final client = MockClient(
      (req) async => http.Response(
        jsonEncode(
          req.url.path.endsWith('/stats')
              ? {
                  'data': {
                    'total': 0,
                    'active': 0,
                    'inactive': 0,
                    'highlighted': 0,
                    'departments': <String>[],
                  },
                }
              : {
                  'data': [],
                  'meta': {'count': 0},
                },
        ),
        200,
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: DirectoryScreen(
          api: EmployeeApi(client: client, baseUrl: 'http://test/api'),
        ),
      ),
    );
    await _settle(t);
    expect(t.takeException(), isNull);
  });

  // AC9: desktop, tablet and a 360 px phone. Any overflow fails the test.
  for (final size in const [
    Size(1300, 1400),
    Size(800, 1200),
    Size(360, 800),
  ]) {
    testWidgets('screen lists all employees from the API at '
        '${size.width.toInt()} px (AC1, AC7, AC9)', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      final client = MockClient((req) async {
        if (req.url.path.endsWith('/stats')) {
          return http.Response(
            jsonEncode({
              'data': {
                'total': 2,
                'active': 1,
                'inactive': 1,
                'highlighted': 1,
                'departments': ['Engineering'],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              _json(id: 1, name: 'Veteran Vee'),
              _json(id: 2, name: 'Newbie Nia', highlighted: false),
            ],
            'meta': {'count': 2},
          }),
          200,
        );
      });

      await t.pumpWidget(
        MaterialApp(
          home: DirectoryScreen(
            api: EmployeeApi(client: client, baseUrl: 'http://test/api'),
          ),
        ),
      );
      await _settle(t);

      expect(find.text('Veteran Vee'), findsOneWidget);
      expect(find.text('Newbie Nia'), findsOneWidget);
      expect(find.text('2 employees'), findsOneWidget);
      expect(find.byKey(const ValueKey('veteran-badge')), findsOneWidget);
    });
  }

  testWidgets('shows error panel with retry when API fails (AC8)', (t) async {
    final client = MockClient((_) async => http.Response('boom', 500));
    await t.pumpWidget(
      MaterialApp(
        home: DirectoryScreen(
          api: EmployeeApi(client: client, baseUrl: 'http://test/api'),
        ),
      ),
    );
    await _settle(t);
    expect(find.text('Could not load employees'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  group('performance', () {
    late List<String> paths;

    MockClient countingClient() {
      paths = [];
      return MockClient((req) async {
        paths.add(req.url.path);
        if (req.url.path.endsWith('/stats')) {
          return http.Response(
            jsonEncode({
              'data': {
                'total': 2,
                'active': 1,
                'inactive': 1,
                'highlighted': 1,
                'departments': ['Engineering'],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              _json(id: 1, name: 'Veteran Vee'),
              _json(id: 2, name: 'Newbie Nia', highlighted: false),
            ],
            'meta': {'count': 2},
          }),
          200,
        );
      });
    }

    Future<void> pumpScreen(WidgetTester t) async {
      t.view.physicalSize = const Size(1300, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: DirectoryScreen(
            api: EmployeeApi(client: countingClient(), baseUrl: 'http://t/api'),
          ),
        ),
      );
      await _settle(t);
    }

    testWidgets('a filter change refetches only the list, not the stats', (
      t,
    ) async {
      await pumpScreen(t);
      expect(paths, ['/api/employees', '/api/employees/stats']);

      paths.clear();
      await t.tap(find.text('Active 5+ yrs')); // stat tile → 5+ filter
      await _settle(t);
      expect(paths, ['/api/employees']); // 1 request, not 2

      paths.clear();
      await t.tap(find.byTooltip('Refresh')); // explicit refresh = full reload
      await _settle(t);
      expect(paths, ['/api/employees', '/api/employees/stats']);
    });

    testWidgets('only the top bar uses a live blur, not every card', (t) async {
      await pumpScreen(t);
      expect(find.byType(EmployeeCard), findsNWidgets(2));
      expect(find.byType(BackdropFilter), findsOneWidget); // the top bar
    });
  });
}

/// The live dots and badge sheen loop forever, so pumpAndSettle would never
/// return. Advance far enough for every entrance / count-up to finish.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 30; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}
