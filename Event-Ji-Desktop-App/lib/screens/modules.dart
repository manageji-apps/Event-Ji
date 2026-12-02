import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';


/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.celebration_rounded, 'Events', const Color(0xFF8B6CF0), () => Perms.canRead(tEvent), () => EntityListScreen(spec: specEvent, prefill: {'status': 'Planning'})),
      Module(Icons.checklist_rounded, 'Tasks and timeline', const Color(0xFF2F6AE0), () => Perms.canRead(tTask), () => EntityListScreen(spec: specTask, prefill: {'status': 'To do'})),
      Module(Icons.groups_rounded, 'Guests and check-in', const Color(0xFF2EA66B), () => Perms.canRead(tGuest), () => EntityListScreen(spec: specGuest, prefill: {'rsvp': 'Invited'})),
      Module(Icons.storefront_rounded, 'Vendors', const Color(0xFFF08A24), () => Perms.canRead(tVendor), () => EntityListScreen(spec: specVendor, prefill: {'status': 'Quoted'})),
      Module(Icons.account_balance_wallet_rounded, 'Budget and payments', const Color(0xFFE5484D), () => Perms.canRead(tBudget), () => EntityListScreen(spec: specBudget)),
      Module(Icons.schedule_rounded, 'Run sheet', const Color(0xFF8B6CF0), () => Perms.canRead(tRunsheet), () => EntityListScreen(spec: specRunsheet)),

      Module(Icons.apartment_rounded, 'Branches', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tEvent)) (Icons.celebration_rounded, 'New event', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specEvent, prefill: {'status': 'Planning'})),
      if (Perms.canWrite(tTask)) (Icons.checklist_rounded, 'Add a task', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specTask, prefill: {'status': 'To do'})),
      if (Perms.canWrite(tGuest)) (Icons.groups_rounded, 'Add a guest', const Color(0xFF2EA66B), () => EntityEditScreen(spec: specGuest, prefill: {'rsvp': 'Invited'})),
      if (Perms.canWrite(tVendor)) (Icons.storefront_rounded, 'Vendor quote', const Color(0xFFF08A24), () => EntityEditScreen(spec: specVendor, prefill: {'status': 'Quoted'})),

    ];
