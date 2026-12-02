import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:event_ji/core/app_state.dart';
import 'package:event_ji/core/db.dart';
import 'package:event_ji/core/report_data.dart';
import 'package:event_ji/core/store.dart';
import 'package:event_ji/core/util.dart';
import 'package:event_ji/screens/dashboard.dart';
import 'package:event_ji/screens/forms.dart';
import 'package:event_ji/screens/notifications_screen.dart';
import 'package:event_ji/screens/reports_screen.dart';
import 'package:event_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tEvent: {"name": "Rao Wedding", "type": "Wedding", "date": "2030-02-14", "venue": "Grand Hall", "client": "Suresh Rao", "clientMobile": "9555555601", "expected": 400, "budget": 1500000, "status": "Planning"},
    tTask: {"eventName": "Rao Wedding", "task": "Book caterer", "owner": "Anil", "dueDate": "2030-01-10", "status": "To do"},
    tGuest: {"eventName": "Rao Wedding", "name": "Dr Nair", "mobile": "9555555602", "category": "VIP", "rsvp": "Yes", "persons": 2, "passNo": "EVT-0001"},
    tVendor: {"eventName": "Rao Wedding", "vendor": "Sri Caterers", "kind": "Caterer", "quote": 300000, "advance": 50000, "balance": 250000, "status": "Quoted"},
    tBudget: {"eventName": "Rao Wedding", "kind": "Cost", "category": "Food", "item": "Catering", "planned": 300000, "actual": 0},
    tRunsheet: {"eventName": "Rao Wedding", "startTime": "09:00", "endTime": "09:30", "programme": "Guest arrival", "responsible": "Anil"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });

  test('event: task dependency, guest limit and budget totals', () async {
    final e = await Store.save(tEvent, data: {'name': 'T', 'date': '2031-01-01', 'expected': 3, 'status': 'Planning', 'clientMobile': '9555555601'});
    final t1 = await Store.save(tTask, data: {'eventId': e.id, 'task': 'First', 'status': 'To do'});
    expect(await taskBefore({'eventId': e.id, 'task': 'Second', 'dependsOn': t1.id, 'status': 'Done'}, null), isNull);
    expect(await taskBefore({'eventId': e.id, 'task': 'Second', 'dependsOn': t1.id, 'status': 'To do'}, null), isNotNull);
    expect(await eventBefore({'name': 'T', 'status': 'Closed'}, e), isNull);
    final g = await guestBefore({'eventId': e.id, 'name': 'A', 'rsvp': 'Yes', 'persons': 2}, null);
    expect(g!['passNo'], 'EVT-0001');
    await Store.save(tGuest, data: g);
    expect(await guestBefore({'eventId': e.id, 'name': 'B', 'rsvp': 'Yes', 'persons': 2}, null), isNull);
    final b = await budgetBefore({'eventId': e.id, 'kind': 'Cost', 'item': 'Food', 'planned': 100, 'actual': 120}, null);
    await Store.save(tBudget, data: b!);
    expect(num_((await Store.get(e.id))!, 'actual'), 120);
    final v = await vendorBefore({'eventId': e.id, 'vendor': 'V', 'quote': 500, 'advance': 100}, null);
    expect(v!['balance'], 400);
  });
}
