import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tEvent = 'event';
const tTask = 'task';
const tGuest = 'guest';
const tVendor = 'vendor';
const tBudget = 'budget';
const tRunsheet = 'runsheet';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tEvent, tTask, tGuest, tVendor, tBudget, tRunsheet, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tEvent};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const eventTypes = ['Wedding', 'Conference', 'Corporate', 'Birthday', 'Concert', 'Exhibition', 'Other'];
const eventStatuses = ['Planning', 'Confirmed', 'Live', 'Closed', 'Cancelled'];
const taskStatuses = ['To do', 'In progress', 'Blocked', 'Done'];
const categories = ['Guest', 'VIP', 'Speaker', 'Sponsor', 'Staff', 'Media'];
const rsvps = ['Invited', 'Yes', 'No', 'Maybe'];
const vendorKinds = ['Caterer', 'Decorator', 'Sound and light', 'Photographer', 'Venue', 'Transport', 'Other'];
const vendorStatuses = ['Quoted', 'Booked', 'Delivered', 'Cancelled'];
const budgetKinds = ['Cost', 'Income'];
const budgetCats = ['Venue', 'Food', 'Decor', 'Sound and light', 'Marketing', 'Staff', 'Tickets', 'Sponsorship', 'Other'];

final specUnit = Spec(
  type: tUnit, title: 'Branch', plural: 'Branches', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specEvent = Spec(
  type: tEvent, title: 'Event', plural: 'Events', icon: Icons.celebration_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('name', 'Event name', FT.text, req: true),
    Fld('type', 'Type', FT.choice, opts: eventTypes, def: 'Wedding'),
    Fld('date', 'Date', FT.date, req: true),
    Fld('venue', 'Venue', FT.text),
    Fld('client', 'Client', FT.text),
    Fld('clientMobile', 'Client mobile (logs in with this)', FT.phone),
    Fld('expected', 'Expected guests', FT.number),
    Fld('budget', 'Budget', FT.money),
    Fld('planned', 'Planned cost', FT.money, hint: 'Worked out from the budget'),
    Fld('actual', 'Actual cost', FT.money, hint: 'Worked out from the budget'),
    Fld('income', 'Income', FT.money, hint: 'Worked out from the budget'),
    Fld('status', 'Status', FT.choice, opts: eventStatuses, def: 'Planning'),
    Fld('summary', 'Final report / closure notes', FT.multiline),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('name'),
  subtitleOf: (r) => _joinNonEmpty([r.s('type'), fmtDate(r.s('date')), r.s('venue'), r.s('status')]),
  statusKey: 'status',
  dateKey: 'date',
  alert: (r) => eventAlert(r),
  beforeSave: eventBefore,
  actions: [
      RecAction('Confirm', Icons.check_circle_outline, (r) => r.s('status') == 'Planning', (r) => {'status': 'Confirmed'}, roles: {'org_admin', 'manager'}, ),
      RecAction('Go live', Icons.play_circle_outline, (r) => r.s('status') == 'Confirmed', (r) => {'status': 'Live'}, roles: {'org_admin', 'manager', 'coordinator'}, confirm: 'Start the event? Guest check-in opens.', ),
      RecAction('Close event', Icons.task_alt, (r) => r.s('status') == 'Live' || r.s('status') == 'Confirmed', (r) => {'status': 'Closed'}, roles: {'org_admin', 'manager'}, confirm: 'Close the event? Write the closure notes afterwards.', ),
      RecAction('Cancel', Icons.cancel_outlined, (r) => r.s('status') == 'Planning' || r.s('status') == 'Confirmed', (r) => {'status': 'Cancelled'}, roles: {'org_admin', 'manager'}, confirm: 'Cancel this event?', ),
    ],
  children: [ChildDef(tTask, 'eventId', 'Tasks'), ChildDef(tGuest, 'eventId', 'Guests'), ChildDef(tVendor, 'eventId', 'Vendors'), ChildDef(tBudget, 'eventId', 'Budget'), ChildDef(tRunsheet, 'eventId', 'Run sheet')],
);

final specTask = Spec(
  type: tTask, title: 'Task', plural: 'Tasks and timeline', icon: Icons.checklist_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('eventId', 'Event', FT.ref, ref: tEvent, req: true),
    Fld('task', 'Task', FT.text, req: true),
    Fld('owner', 'Owner', FT.text),
    Fld('ownerMobile', 'Owner mobile (logs in with this)', FT.phone),
    Fld('dueDate', 'Due date', FT.date),
    Fld('dependsOn', 'Depends on (task)', FT.ref, ref: tTask),
    Fld('status', 'Status', FT.choice, opts: taskStatuses, def: 'To do'),
    Fld('notes', 'Notes', FT.multiline),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('task'),
  subtitleOf: (r) => _joinNonEmpty([r.s('eventName'), r.s('owner'), fmtDate(r.s('dueDate')), r.s('status')]),
  statusKey: 'status',
  dateKey: 'dueDate',
  alert: (r) => taskAlert(r),
  beforeSave: taskBefore,
  actions: [
      RecAction('Start', Icons.play_arrow_rounded, (r) => r.s('status') == 'To do' || r.s('status') == 'Blocked', (r) => {'status': 'In progress'}, roles: {'org_admin', 'manager', 'coordinator', 'volunteer'}, ),
      RecAction('Blocked', Icons.block_rounded, (r) => r.s('status') == 'In progress', (r) => {'status': 'Blocked'}, roles: {'org_admin', 'manager', 'coordinator', 'volunteer'}, ),
      RecAction('Done', Icons.task_alt, (r) => r.s('status') != 'Done', (r) => {'status': 'Done'}, roles: {'org_admin', 'manager', 'coordinator', 'volunteer'}, ),
    ],
);

final specGuest = Spec(
  type: tGuest, title: 'Guest', plural: 'Guests and registration', icon: Icons.groups_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('eventId', 'Event', FT.ref, ref: tEvent, req: true),
    Fld('name', 'Guest name', FT.text, req: true),
    Fld('mobile', 'Mobile', FT.phone),
    Fld('category', 'Category', FT.choice, opts: categories, def: 'Guest'),
    Fld('rsvp', 'RSVP', FT.choice, opts: rsvps, def: 'Invited'),
    Fld('persons', 'Persons with this pass', FT.number, def: '1'),
    Fld('seat', 'Table / seat', FT.text),
    Fld('passNo', 'Pass number', FT.text, hint: 'Filled for you when the guest says yes'),
    Fld('checkedIn', 'Checked in at', FT.text, hint: 'Filled when checked in'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => r.s('name'),
  subtitleOf: (r) => _joinNonEmpty([r.s('eventName'), r.s('category'), r.s('rsvp'), r.s('seat'), r.s('checkedIn').isEmpty ? '' : 'in']),
  statusKey: 'rsvp',
  alert: (r) => r.s('checkedIn').isNotEmpty ? 1 : (r.s('rsvp') == 'No' ? 0 : 2),
  beforeSave: guestBefore,
  alertRecent: 2,
  actions: [
      RecAction('Check in', Icons.how_to_reg_rounded, (r) => r.s('checkedIn').isEmpty && r.s('rsvp') != 'No', (r) => {'checkedIn': nowIso(), 'rsvp': 'Yes'}, roles: {'org_admin', 'manager', 'coordinator', 'volunteer'}, confirm: 'Check this guest in?', ),
    ],
);

final specVendor = Spec(
  type: tVendor, title: 'Vendor booking', plural: 'Vendors and bookings', icon: Icons.storefront_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('eventId', 'Event', FT.ref, ref: tEvent, req: true),
    Fld('vendor', 'Vendor', FT.text, req: true),
    Fld('kind', 'Service', FT.choice, opts: vendorKinds, def: 'Caterer'),
    Fld('contact', 'Contact', FT.phone),
    Fld('quote', 'Quote', FT.money, req: true),
    Fld('advance', 'Advance paid', FT.money),
    Fld('balance', 'Balance', FT.money, hint: 'Worked out for you'),
    Fld('dueDate', 'Balance due on', FT.date),
    Fld('status', 'Status', FT.choice, opts: vendorStatuses, def: 'Quoted'),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('vendor'), r.s('kind')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('eventName'), 'quote ' + money(num_(r, 'quote')), 'balance ' + money(num_(r, 'balance')), r.s('status')]),
  statusKey: 'status',
  dateKey: 'dueDate',
  alert: (r) => vendorAlert(r),
  beforeSave: vendorBefore,
  afterSave: eventTotalsAfter,
  actions: [
      RecAction('Book', Icons.check_circle_outline, (r) => r.s('status') == 'Quoted', (r) => {'status': 'Booked'}, roles: {'org_admin', 'manager'}, confirm: 'Book this vendor?', ),
      RecAction('Delivered', Icons.task_alt, (r) => r.s('status') == 'Booked', (r) => {'status': 'Delivered'}, roles: {'org_admin', 'manager', 'coordinator'}, ),
    ],
);

final specBudget = Spec(
  type: tBudget, title: 'Budget line', plural: 'Budget and payments', icon: Icons.account_balance_wallet_rounded, color: const Color(0xFFE5484D),
  fields: [
    Fld('eventId', 'Event', FT.ref, ref: tEvent, req: true),
    Fld('kind', 'Cost or income', FT.choice, opts: budgetKinds, def: 'Cost'),
    Fld('category', 'Category', FT.choice, opts: budgetCats, def: 'Other'),
    Fld('item', 'Item', FT.text, req: true),
    Fld('planned', 'Planned', FT.money, req: true),
    Fld('actual', 'Actual', FT.money),
    Fld('paidOn', 'Paid / received on', FT.date),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('eventName'), r.s('item')], ' - '),
  subtitleOf: (r) => _joinNonEmpty([r.s('kind'), r.s('category'), 'planned ' + money(num_(r, 'planned')), 'actual ' + money(num_(r, 'actual'))]),
  dateKey: 'paidOn',
  alert: (r) => r.s('kind') == 'Cost' && num_(r, 'actual') > num_(r, 'planned') && num_(r, 'planned') > 0 ? 3 : 1,
  beforeSave: budgetBefore,
  afterSave: eventTotalsAfter,
);

final specRunsheet = Spec(
  type: tRunsheet, title: 'Run sheet item', plural: 'Schedule and run sheet', icon: Icons.schedule_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('eventId', 'Event', FT.ref, ref: tEvent, req: true),
    Fld('startTime', 'Start time', FT.time, req: true),
    Fld('endTime', 'End time', FT.time),
    Fld('programme', 'Programme', FT.text, req: true),
    Fld('speaker', 'Speaker / performer', FT.text),
    Fld('responsible', 'Responsible person', FT.text),
    Fld('notes', 'Notes', FT.text),
    Fld('unitId', 'Branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('startTime'), r.s('programme')], ' '),
  subtitleOf: (r) => _joinNonEmpty([r.s('eventName'), r.s('speaker'), r.s('responsible')]),
  alert: (r) => 0,
  beforeSave: runsheetBefore,
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tEvent: specEvent,
  tTask: specTask,
  tGuest: specGuest,
  tVendor: specVendor,
  tBudget: specBudget,
  tRunsheet: specRunsheet,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  if (spec.type == tEvent && f.key == 'status' && !Perms.hasAny({'org_admin', 'manager'})) return [for (final o in f.opts) if (o != 'Confirmed') o];
  if (spec.type == tEvent && f.key == 'status' && !Perms.hasAny({'org_admin', 'manager'})) return [for (final o in f.opts) if (o != 'Closed') o];
  if (spec.type == tVendor && f.key == 'status' && !Perms.hasAny({'org_admin', 'manager'})) return [for (final o in f.opts) if (o != 'Booked') o];
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}


// ====================================================================== event rules
void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

double _n(dynamic v) => double.tryParse('${v ?? ''}') ?? 0;

/// Light red = event date passed and not closed, orange = within 7 days.
int eventAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Closed' || s == 'Cancelled') return 0;
  if (r.s('date').isEmpty) return 1;
  final d = daysTo(r.s('date'));
  return d < 0 ? 3 : (d <= 7 ? 2 : 1);
}

int taskAlert(Rec r) {
  if (r.s('status') == 'Done') return 1;
  if (r.s('status') == 'Blocked') return 3;
  return r.s('dueDate').isEmpty ? 1 : dateAlert(r.s('dueDate'), 3);
}

int vendorAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Cancelled' || s == 'Quoted') return 0;
  if (num_(r, 'balance') <= 0.5) return 1;
  return r.s('dueDate').isEmpty ? 2 : dateAlert(r.s('dueDate'), 7);
}

Future<Map<String, dynamic>?> _eventOf(Map<String, dynamic> data) async {
  final e = await Store.get('${data['eventId'] ?? ''}');
  if (e == null) {
    _say('Choose the event.');
    return null;
  }
  if (e.s('status') == 'Cancelled') {
    _say('This event is cancelled.');
    return null;
  }
  data['mobile'] = e.s('mobile');
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = e.s('unitId');
  return data;
}

Future<Map<String, dynamic>?> eventBefore(Map<String, dynamic> data, Rec? existing) async {
  data['clientMobile'] = normMobile('${data['clientMobile'] ?? ''}');
  data['mobile'] = data['clientMobile'];
  if (_n(data['budget']) < 0) {
    _say('Budget cannot be negative.');
    return null;
  }
  if ('${data['status']}' == 'Closed' && existing != null) {
    final open = (await Store.list(tTask)).where((t) => t.s('eventId') == existing.id && t.s('status') != 'Done').length;
    if (open > 0) {
      _say('$open tasks are not done yet. Finish them before closing the event.');
      return null;
    }
  }
  return data;
}

Future<void> eventTotalsAfter(Rec r) async {
  final e = await Store.get(r.s('eventId'));
  if (e == null) return;
  var planned = 0.0, actual = 0.0, income = 0.0;
  for (final b in await Store.list(tBudget)) {
    if (b.s('eventId') != e.id) continue;
    if (b.s('kind') == 'Income') {
      income += num_(b, 'actual');
    } else {
      planned += num_(b, 'planned');
      actual += num_(b, 'actual');
    }
  }
  if (_n(e.s('planned')) != planned || _n(e.s('actual')) != actual || _n(e.s('income')) != income) {
    await Store.save(tEvent, id: e.id, data: {...e.data, 'planned': planned, 'actual': actual, 'income': income}, audit: false);
  }
}

Future<Map<String, dynamic>?> taskBefore(Map<String, dynamic> data, Rec? existing) async {
  if (await _eventOf(data) == null) return null;
  data['mobile'] = normMobile('${data['ownerMobile'] ?? ''}').isNotEmpty ? normMobile('${data['ownerMobile']}') : data['mobile'];
  data['ownerMobile'] = normMobile('${data['ownerMobile'] ?? ''}');
  if ('${data['dependsOn'] ?? ''}'.isNotEmpty) {
    if (existing != null && '${data['dependsOn']}' == existing.id) {
      _say('A task cannot depend on itself.');
      return null;
    }
    final dep = await Store.get('${data['dependsOn']}');
    if (dep != null && '${data['status']}' == 'Done' && dep.s('status') != 'Done') {
      _say('"${dep.s('task')}" must be done first.');
      return null;
    }
    if (dep != null && '${data['status']}' == 'In progress' && dep.s('status') != 'Done') {
      _say('"${dep.s('task')}" must be done before this task starts.');
      return null;
    }
  }
  return data;
}

Future<Map<String, dynamic>?> guestBefore(Map<String, dynamic> data, Rec? existing) async {
  final e = await Store.get('${data['eventId'] ?? ''}');
  if (e == null) {
    _say('Choose the event.');
    return null;
  }
  if ('${data['unitId'] ?? ''}'.isEmpty) data['unitId'] = e.s('unitId');
  data['mobile'] = normMobile('${data['mobile'] ?? ''}');
  final all = (await Store.list(tGuest)).where((g) => g.s('eventId') == e.id).toList();
  if (existing == null && '${data['mobile']}'.isNotEmpty && all.any((g) => g.s('mobile') == '${data['mobile']}')) {
    _say('This guest is already on the list.');
    return null;
  }
  final persons = int.tryParse('${data['persons'] ?? ''}') ?? 1;
  data['persons'] = persons;
  final expected = int.tryParse(e.s('expected')) ?? 0;
  if ('${data['rsvp']}' == 'Yes' && expected > 0) {
    final yes = all.where((g) => g.id != existing?.id && g.s('rsvp') == 'Yes').fold<int>(0, (a, g) => a + (int.tryParse(g.s('persons')) ?? 1));
    if (yes + persons > expected) {
      _say('This would be more than the $expected guests expected.');
      return null;
    }
  }
  if ('${data['rsvp']}' == 'Yes' && '${data['passNo'] ?? ''}'.isEmpty) {
    final n = all.where((g) => g.s('passNo').isNotEmpty).length + 1;
    data['passNo'] = 'EVT-${n.toString().padLeft(4, '0')}';
  }
  if ('${data['checkedIn'] ?? ''}'.isNotEmpty && e.s('status') != 'Live' && e.s('status') != 'Confirmed') {
    _say('Check-in opens when the event is confirmed or live.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> vendorBefore(Map<String, dynamic> data, Rec? existing) async {
  final e = await _eventOf(data);
  if (e == null) return null;
  if (_n(data['advance']) > _n(data['quote'])) {
    _say('Advance is more than the quote.');
    return null;
  }
  data['balance'] = double.parse((_n(data['quote']) - _n(data['advance'])).toStringAsFixed(2));
  return data;
}

Future<Map<String, dynamic>?> budgetBefore(Map<String, dynamic> data, Rec? existing) async {
  if (await _eventOf(data) == null) return null;
  if (_n(data['planned']) < 0 || _n(data['actual']) < 0) {
    _say('Amounts cannot be negative.');
    return null;
  }
  return data;
}

Future<Map<String, dynamic>?> runsheetBefore(Map<String, dynamic> data, Rec? existing) async {
  if (await _eventOf(data) == null) return null;
  final st = '${data['startTime']}', en = '${data['endTime'] ?? ''}';
  if (en.isNotEmpty && en.compareTo(st) < 0) {
    _say('End time is before start time.');
    return null;
  }
  return data;
}
