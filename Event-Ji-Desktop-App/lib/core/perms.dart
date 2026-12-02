import 'app_state.dart';
import 'db.dart';

/// Role-based access control. A person can hold several roles; the admin (Super Admin, who created the organisation) holds all of them.
/// The same matrix is enforced by the spreadsheet script (google-apps-script/Code.gs): a device never receives a record its roles
/// and assignments may not read, and the sheet refuses writes the roles may not make. Hiding screens is never the only control.
const roleLabels = <String, String>{
  'org_admin': 'Organisation Admin',
  'manager': 'Event Manager',
  'coordinator': 'Coordinator',
  'finance': 'Finance',
  'volunteer': 'Volunteer / Team Member',
  'client': 'Client',
};

const roleHelp = <String, String>{
  'org_admin': 'Everything: events, budget, vendors, guests, users and reports.',
  'manager': 'All data and budget, approvals, reports.',
  'coordinator': 'Tasks, vendors, guests, schedule and check-in.',
  'finance': 'Budget lines, vendor payments and reports.',
  'volunteer': 'Own assigned tasks and guest check-in.',
  'client': 'Own event: progress, tasks and schedule.',
};

/// Record types. `null` = every approved user.
const _read = <String, Set<String>?>{
  'unit': null,
  'event': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer', 'client'},
  'task': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer', 'client'},
  'guest': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer'},
  'vendor': {'org_admin', 'manager', 'coordinator', 'finance'},
  'budget': {'org_admin', 'manager', 'coordinator', 'finance'},
  'runsheet': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer', 'client'},
  'settings': null, 'audit': null,
};
const _write = <String, Set<String>?>{
  'unit': {'org_admin', 'manager'},
  'event': {'org_admin', 'manager', 'coordinator'},
  'task': {'org_admin', 'manager', 'coordinator', 'volunteer'},
  'guest': {'org_admin', 'manager', 'coordinator', 'volunteer'},
  'vendor': {'org_admin', 'manager', 'coordinator'},
  'budget': {'org_admin', 'manager', 'finance'},
  'runsheet': {'org_admin', 'manager', 'coordinator'},
  'settings': <String>{}, 'audit': null,
};

/// Types whose records belong to one branch / department (`unitId`); a person only sees the units they are assigned to.
const scopedTypes = <String>{'event', 'task', 'guest', 'vendor', 'budget', 'runsheet'};
/// Types a person may always read when they created the record themselves.
const ownReadTypes = <String>{'event', 'task', 'runsheet'};
/// For these types only the listed roles see every record; anyone else with access to the type sees only the records they created
/// or that are about them (`mobile` equals their number).
const readAllRoles = <String, Set<String>>{
  'event': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer'},
  'task': {'org_admin', 'manager', 'coordinator', 'finance'},
  'runsheet': {'org_admin', 'manager', 'coordinator', 'finance', 'volunteer'}
};
/// Roles that see every unit's records of a type.
const allUnitsFor = <String, Set<String>>{
  'event': {'manager', 'coordinator', 'finance', 'volunteer'},
  'task': {'manager', 'coordinator', 'finance', 'volunteer'},
  'guest': {'manager', 'coordinator', 'finance', 'volunteer'},
  'vendor': {'manager', 'coordinator', 'finance', 'volunteer'},
  'budget': {'manager', 'coordinator', 'finance', 'volunteer'},
  'runsheet': {'manager', 'coordinator', 'finance', 'volunteer'}
};

class Perms {
  static AppState get _a => AppState.instance;

  static bool _has(Set<String>? allowed) {
    if (_a.isAdmin) return true;
    if (allowed == null) return true;
    return _a.roles.any(allowed.contains);
  }

  static bool hasRole(String r) => _a.isAdmin || _a.roles.contains(r);
  static bool hasAny(Set<String> r) => _a.isAdmin || _a.roles.any(r.contains);
  static bool get seesAllUnits => _a.isAdmin || _a.roles.contains('org_admin') || _a.roles.contains('auditor');

  static bool canRead(String type) => _has(_read[type]) || ownReadTypes.contains(type);
  static bool canWrite(String type) => _has(_write[type]);

  /// Record-level rule (mirror of visible_() in Code.gs).
  static bool canSee(Rec r) {
    final t = r.type;
    if (_a.isAdmin) return true;
    if (ownReadTypes.contains(t) && r.by == _a.mobile) return true;
    if (!_has(_read[t])) return false;
    final all = readAllRoles[t];
    if (all != null && !_a.roles.any(all.contains)) {
      if (r.by != _a.mobile && r.s('mobile') != _a.mobile) return false;
    }
    if (scopedTypes.contains(t)) return _inScope(r);
    return true;
  }

  static bool _inScope(Rec r) {
    final m = r.s('unitId');
    if (m.isEmpty || seesAllUnits) return true;
    final all = allUnitsFor[r.type];
    if (all != null && _a.roles.any(all.contains)) return true;
    return _a.scope.contains(m);
  }

  static bool get manageUsers => _a.isAdmin;
  static bool get reports => _a.isAdmin || _a.roles.any(const {'org_admin', 'manager', 'coordinator', 'finance'}.contains);

  static String rolesText(List<String> r) => r.isEmpty ? roleLabels['volunteer'] ?? '' : r.map((x) => roleLabels[x] ?? x).join(', ');
}
