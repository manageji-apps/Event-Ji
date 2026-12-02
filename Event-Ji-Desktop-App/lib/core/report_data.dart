import 'db.dart';
import 'store.dart';
import 'util.dart';

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> notes;
  ReportTable(this.title, this.headers, this.rows, {this.notes = const []});
}

class DateRange {
  final DateTime from, to; // inclusive
  const DateRange(this.from, this.to);
  bool has(String? s) {
    final d = parseDate(s);
    return d != null && !d.isBefore(from) && !d.isAfter(to);
  }

  String get label => '${fmtDate(dateStr(from))} to ${fmtDate(dateStr(to))}';
}

String _n(num v) => v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(1);
String d(Rec x, String k) => x.s(k).isEmpty ? '' : fmtDate(x.s(k));

/// The reports of the requirements document. Every figure is calculated from the recorded data, not typed in.
const reportNames = ['Event summary', 'Budget vs actual', 'Task status', 'Guest list and RSVP', 'Vendor payments', 'Run sheet'];

Future<ReportTable> buildReport(String name, DateRange r) async {
  switch (name) {
    case 'Event summary':
      final rows = [for (final x in await Store.sorted(tEvent)) if (r.has(x.s('date'))) [x.s('name'), d(x, 'date'), x.s('venue'), x.s('expected'), x.s('budget'), x.s('planned'), x.s('actual'), x.s('income'), x.s('status')]];
      return ReportTable(name, ['Event', 'Date', 'Venue', 'Expected', 'Budget', 'Planned cost', 'Actual cost', 'Income', 'Status'], rows, notes: []);
    case 'Budget vs actual':
      final rows = [for (final x in await Store.sorted(tBudget)) if (true) [x.s('eventName'), x.s('kind'), x.s('category'), x.s('item'), x.s('planned'), x.s('actual'), '${(num_(x, 'actual') - num_(x, 'planned')).toStringAsFixed(2)}']];
      return ReportTable(name, ['Event', 'Type', 'Category', 'Item', 'Planned', 'Actual', 'Difference'], rows, notes: []);
    case 'Task status':
      final rows = [for (final x in await Store.sorted(tTask)) if (r.has(x.s('dueDate'))) [x.s('eventName'), x.s('task'), x.s('owner'), d(x, 'dueDate'), x.s('status')]];
      return ReportTable(name, ['Event', 'Task', 'Owner', 'Due', 'Status'], rows, notes: []);
    case 'Guest list and RSVP':
      final rows = [for (final x in await Store.sorted(tGuest)) if (true) [x.s('eventName'), x.s('name'), x.s('category'), x.s('rsvp'), x.s('persons'), x.s('passNo'), x.s('seat'), x.s('checkedIn')]];
      return ReportTable(name, ['Event', 'Guest', 'Category', 'RSVP', 'Persons', 'Pass', 'Seat', 'Checked in'], rows, notes: []);
    case 'Vendor payments':
      final rows = [for (final x in await Store.sorted(tVendor)) if (r.has(x.s('dueDate')) && (x.s('status') != 'Cancelled')) [x.s('eventName'), x.s('vendor'), x.s('kind'), x.s('quote'), x.s('advance'), x.s('balance'), d(x, 'dueDate')]];
      return ReportTable(name, ['Event', 'Vendor', 'Service', 'Quote', 'Advance', 'Balance', 'Due'], rows, notes: []);
    case 'Run sheet':
      final rows = [for (final x in await Store.sorted(tRunsheet)) if (true) [x.s('eventName'), x.s('startTime'), x.s('endTime'), x.s('programme'), x.s('speaker'), x.s('responsible')]];
      return ReportTable(name, ['Event', 'Start', 'End', 'Programme', 'Speaker', 'Responsible'], rows, notes: []);
  }
  return ReportTable(name, ['Report'], const [], notes: ['Unknown report']);
}
