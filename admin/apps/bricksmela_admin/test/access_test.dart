import 'package:bricksmela_admin/api.dart';
import 'package:bricksmela_admin/app.dart';
import 'package:flutter_test/flutter_test.dart';

const _superAdmin = StaffUser(id: 's1', name: 'Owner Account', email: 'o@b.co', isSuperAdmin: true);

StaffUser _admin(Permissions permissions) =>
    StaffUser(id: 's3', name: 'Ravi Menon', email: 'r@b.co', isSuperAdmin: false, permissions: permissions);

String? _go(String location, {StaffUser? staff, bool loading = false, String? from}) => adminRedirect(
  location: Uri.parse(location).path,
  loading: loading,
  staff: staff,
  uri: location,
  from: from ?? Uri.parse(location).queryParameters['from'],
);

void main() {
  group('permissions (ADMIN-03)', () {
    test('a Super Admin can do everything', () {
      for (final feature in AdminFeature.values) {
        for (final action in AdminAction.values) {
          expect(_superAdmin.can(feature, action), isTrue);
        }
      }
    });

    test('an Admin can do only what was granted, per feature and per action', () {
      final admin = _admin({
        AdminFeature.tickets: {AdminAction.view, AdminAction.edit},
      });
      expect(admin.can(AdminFeature.tickets), isTrue);
      expect(admin.can(AdminFeature.tickets, AdminAction.edit), isTrue);
      expect(admin.can(AdminFeature.tickets, AdminAction.delete), isFalse);
      expect(admin.can(AdminFeature.refunds), isFalse);
      expect(admin.can(AdminFeature.staff), isFalse);
    });

    test('templates: Moderator, Support and Finance grant their own areas only', () {
      final moderator = _admin(StaffUser.template(PermissionTemplate.moderator));
      final support = _admin(StaffUser.template(PermissionTemplate.support));
      final finance = _admin(StaffUser.template(PermissionTemplate.finance));
      expect(moderator.can(AdminFeature.moderation, AdminAction.approve), isTrue);
      expect(moderator.can(AdminFeature.refunds), isFalse);
      expect(support.can(AdminFeature.tickets, AdminAction.edit), isTrue);
      expect(support.can(AdminFeature.users, AdminAction.delete), isFalse);
      expect(finance.can(AdminFeature.refunds, AdminAction.approve), isTrue);
      expect(finance.can(AdminFeature.prices, AdminAction.edit), isFalse);
      expect(finance.can(AdminFeature.moderation), isFalse);
      expect(StaffUser.template(PermissionTemplate.custom), isEmpty);
    });

    test('unknown features or actions from the server are ignored, never granted', () {
      final staff = staffFromJson({
        'id': 's9',
        'name': 'New Admin',
        'permissions': {
          'tickets': ['view', 'teleport'],
          'somethingNew': ['view'],
        },
      });
      expect(staff.permissions, {
        AdminFeature.tickets: {AdminAction.view},
      });
      expect(staff.isSuperAdmin, isFalse);
    });
  });

  group('route guard', () {
    test('nobody reaches the panel without signing in', () {
      expect(_go('/users'), '/login?from=%2Fusers');
      expect(_go('/settings'), '/login?from=%2Fsettings');
      expect(_go('/login'), isNull);
      expect(_go('/'), '/login');
      expect(_go('/users', loading: true), '/?from=%2Fusers');
    });

    test('a refresh or a bookmark returns to the same screen after sign-in', () {
      final moderator = _admin(StaffUser.template(PermissionTemplate.moderator));
      // Restoring the session, then signing in, keeps the destination.
      final waiting = _go('/moderation/q1?tab=photos', loading: true)!;
      expect(waiting, '/?from=%2Fmoderation%2Fq1%3Ftab%3Dphotos');
      expect(_go(waiting), '/login?from=%2Fmoderation%2Fq1%3Ftab%3Dphotos');
      expect(_go(waiting, staff: moderator), '/moderation/q1?tab=photos');
      expect(_go('/login?from=%2Fmoderation%2Fq1', staff: moderator), '/moderation/q1');
      // Never a section they may not open, an outside address or the sign-in page.
      for (final from in [
        '/refunds',
        '//evil.example.com',
        'https://evil.example.com',
        '/login',
        '/password',
        '/nope',
      ]) {
        expect(
          _go('/login', staff: moderator, from: from),
          '/dashboard',
          reason: from,
        );
      }
    });

    test('sections are matched by whole path segments', () {
      expect(AdminRoutes.within('/moderation/q1', AdminRoutes.moderation), isTrue);
      expect(AdminRoutes.within('/moderation', AdminRoutes.moderation), isTrue);
      expect(AdminRoutes.within('/moderationx', AdminRoutes.moderation), isFalse);
      expect(AdminRoutes.moderationCase('a/b'), '/moderation/a%2Fb');
    });

    test('after sign-in the first permitted section opens', () {
      expect(_go('/login', staff: _superAdmin), '/dashboard');
      final support = _admin(StaffUser.template(PermissionTemplate.support));
      expect(_go('/login', staff: support), '/dashboard');
      final ticketsOnly = _admin({
        AdminFeature.tickets: {AdminAction.view},
      });
      expect(_go('/', staff: ticketsOnly), '/tickets');
    });

    test('an Admin cannot open a section they were not granted, including by URL', () {
      final moderator = _admin(StaffUser.template(PermissionTemplate.moderator));
      expect(_go('/moderation', staff: moderator), isNull);
      expect(_go('/moderation/q1', staff: moderator), isNull);
      for (final path in ['/refunds', '/prices', '/settings', '/staff', '/audit', '/promo-codes']) {
        expect(_go(path, staff: moderator), '/dashboard', reason: path);
      }
    });

    test('an account with no permissions sees only the no-access page', () {
      final none = _admin(const {});
      expect(_go('/dashboard', staff: none), '/no-access');
      expect(_go('/no-access', staff: none), isNull);
      expect(_go('/no-access', staff: _superAdmin), '/dashboard');
    });
  });

  group('open-source licences', () {
    test('any signed-in staff member may open them, whatever their permissions', () {
      for (final staff in [_superAdmin, _admin(const {}), _admin(StaffUser.template(PermissionTemplate.support))]) {
        expect(_go(AdminRoutes.licences, staff: staff), isNull);
        expect(_go(AdminRoutes.licence('flutter'), staff: staff), isNull);
      }
    });

    test('signed out, they lead to sign-in first', () {
      expect(_go(AdminRoutes.licences), startsWith(AdminRoutes.login));
    });

    test('a temporary password still comes first', () {
      const fresh = StaffUser(
        id: 's2',
        name: 'New Admin',
        email: 'n@b.co',
        isSuperAdmin: false,
        mustChangePassword: true,
      );
      expect(_go(AdminRoutes.licences, staff: fresh), AdminRoutes.password);
    });
  });
}
