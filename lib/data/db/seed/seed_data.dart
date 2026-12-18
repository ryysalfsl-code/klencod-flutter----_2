import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

class SeedData {
  static Future<void> seed(DatabaseExecutor db) async {
    await _seedRoles(db);
    await _seedPermissions(db);
    await _seedRolePermissions(db);
    await _seedChartOfAccounts(db);
    await _seedSettings(db);
    await _seedOperatingFunds(db);
    await _seedBasicLookups(db);
    await _seedAdminUser(db);
  }

  static Future<void> _seedRoles(DatabaseExecutor db) async {
    final roles = [
      {'name': 'admin', 'description': 'المدير العام - جميع الصلاحيات'},
      {'name': 'accountant', 'description': 'محاسب'},
      {'name': 'filler', 'description': 'موظف تعبئة'},
      {'name': 'motor', 'description': 'موظف ماطور'},
      {'name': 'viewer', 'description': 'مشاهدة فقط'},
    ];
    for (final r in roles) {
      await db.insert('roles', r);
    }
  }

  static Future<void> _seedPermissions(DatabaseExecutor db) async {
    final perms = <Map<String, String>>[
      {'code': 'invoice.create', 'description': 'إصدار فاتورة'},
      {'code': 'invoice.view', 'description': 'عرض الفواتير'},
      {'code': 'invoice.cancel', 'description': 'إلغاء فاتورة'},
      {'code': 'customer.create', 'description': 'إضافة عميل'},
      {'code': 'customer.edit', 'description': 'تعديل عميل'},
      {'code': 'customer.view', 'description': 'عرض العملاء'},
      {'code': 'payment.create', 'description': 'تسجيل دفعة'},
      {'code': 'payment.view', 'description': 'عرض المدفوعات'},
      {'code': 'distribution.rule.manage', 'description': 'إدارة قواعد التوزيع'},
      {'code': 'distribution.post', 'description': 'ترحيل توزيع الفواتير'},
      {'code': 'distribution.view', 'description': 'عرض التوزيعات والمستحقات'},
      {'code': 'payout.create', 'description': 'صرف مستحقات'},
      {'code': 'payout.view', 'description': 'عرض سندات الصرف'},
      {'code': 'employee.manage', 'description': 'إدارة الموظفين'},
      {'code': 'salary.manage', 'description': 'إدارة الرواتب'},
      {'code': 'advance.manage', 'description': 'إدارة السلف'},
      {'code': 'expense.manage', 'description': 'إدارة المصروفات'},
      {'code': 'revenue.manage', 'description': 'إدارة الإيرادات'},
      {'code': 'fund.manage', 'description': 'إدارة صناديق التشغيل'},
      {'code': 'report.profit_loss', 'description': 'تقرير الأرباح والخسائر'},
      {'code': 'report.earnings', 'description': 'تقرير مستحقات الموظفين'},
      {'code': 'report.partner', 'description': 'تقرير الشريك'},
      {'code': 'report.customer_stmt', 'description': 'كشف حساب عميل'},
      {'code': 'user.manage', 'description': 'إدارة المستخدمين'},
      {'code': 'role.manage', 'description': 'إدارة الأدوار والصلاحيات'},
      {'code': 'settings.manage', 'description': 'إدارة الإعدادات'},
      {'code': 'price.manage', 'description': 'تعديل الأسعار'},
      {'code': 'backup.create', 'description': 'إنشاء نسخة احتياطية'},
      {'code': 'backup.restore', 'description': 'استعادة نسخة احتياطية'},
      {'code': 'audit.view', 'description': 'عرض سجل التغييرات'},
    ];
    for (final p in perms) {
      await db.insert('permissions', p);
    }
  }

  static Future<void> _seedRolePermissions(DatabaseExecutor db) async {
    final roles = await db.query('roles');
    final perms = await db.query('permissions');
    final roleIdByName = {
      for (final r in roles) r['name'] as String: r['id'] as int
    };
    final permIdByCode = {
      for (final p in perms) p['code'] as String: p['id'] as int
    };

    final mapping = <String, List<String>>{
      'admin': permIdByCode.keys.toList(),
      'accountant': [
        'invoice.create', 'invoice.view', 'invoice.cancel',
        'customer.view', 'payment.create', 'payment.view',
        'distribution.post', 'distribution.view',
        'payout.create', 'payout.view',
        'expense.manage', 'revenue.manage', 'fund.manage',
        'report.profit_loss', 'report.earnings', 'report.partner',
        'report.customer_stmt', 'employee.manage', 'salary.manage',
        'advance.manage',
      ],
      'filler': [
        'invoice.create', 'invoice.view',
        'customer.view', 'distribution.view',
      ],
      'motor': [
        'invoice.create', 'invoice.view',
        'customer.view', 'distribution.view',
      ],
      'viewer': [
        'invoice.view', 'customer.view',
        'distribution.view', 'report.profit_loss',
        'report.earnings', 'report.partner', 'report.customer_stmt',
      ],
    };

    for (final entry in mapping.entries) {
      final roleId = roleIdByName[entry.key]!;
      for (final code in entry.value) {
        final permId = permIdByCode[code];
        if (permId != null) {
          await db.insert('role_permissions', {
            'role_id': roleId,
            'permission_id': permId,
          });
        }
      }
    }
  }

  static Future<void> _seedChartOfAccounts(DatabaseExecutor db) async {
    final accounts = [
      {'code': '1100', 'name': 'الصندوق (النقدية)', 'account_type': 'asset', 'is_system': 1},
      {'code': '1200', 'name': 'البنك', 'account_type': 'asset', 'is_system': 1},
      {'code': '1300', 'name': 'العملاء (مدينون)', 'account_type': 'asset', 'is_system': 1},
      {'code': '1400', 'name': 'سلف الموظفين', 'account_type': 'asset', 'is_system': 1},
      {'code': '1500', 'name': 'العهد', 'account_type': 'asset', 'is_system': 1},
      {'code': '2100', 'name': 'دفعات مقدمة من العملاء', 'account_type': 'liability', 'is_system': 1},
      {'code': '2200', 'name': 'مستحقات الموظفين', 'account_type': 'liability', 'is_system': 1},
      {'code': '2300', 'name': 'مستحقات الشريك', 'account_type': 'liability', 'is_system': 1},
      {'code': '2400', 'name': 'صناديق التشغيل', 'account_type': 'liability', 'is_system': 1},
      {'code': '2500', 'name': 'رواتب مستحقة', 'account_type': 'liability', 'is_system': 1},
      {'code': '3100', 'name': 'رأس المال', 'account_type': 'equity', 'is_system': 1},
      {'code': '3200', 'name': 'الأرباح المحتجزة', 'account_type': 'equity', 'is_system': 1},
      {'code': '4100', 'name': 'إيرادات بيع المياه', 'account_type': 'revenue', 'is_system': 1},
      {'code': '4200', 'name': 'إيرادات أخرى', 'account_type': 'revenue', 'is_system': 1},
      {'code': '5400', 'name': 'إيرادات غير موزعة (مؤقت)', 'account_type': 'revenue', 'is_system': 1},
      {'code': '5100', 'name': 'تكاليف التوزيع - موظفو التعبئة', 'account_type': 'expense', 'is_system': 1},
      {'code': '5110', 'name': 'تكاليف التوزيع - موظفو الماطور', 'account_type': 'expense', 'is_system': 1},
      {'code': '5120', 'name': 'نصيب الشريك (تكلفة توزيع)', 'account_type': 'expense', 'is_system': 1},
      {'code': '5130', 'name': 'مخصص الماطور والتشغيل والصيانة', 'account_type': 'expense', 'is_system': 1},
      {'code': '5200', 'name': 'الرواتب والأجور', 'account_type': 'expense', 'is_system': 1},
      {'code': '5300', 'name': 'مصروفات تشغيلية', 'account_type': 'expense', 'is_system': 1},
    ];
    for (final a in accounts) {
      await db.insert('chart_of_accounts', a);
    }
  }

  static Future<void> _seedSettings(DatabaseExecutor db) async {
    final settings = {
      'default_price_per_1000l': '2300',
      'currency': 'YER',
      'currency_symbol': 'ريال',
      'company_name': 'سقياك لدارك',
      'invoice_prefix': 'INV-',
      'payment_prefix': 'REC-',
      'payout_prefix': 'PAY-',
      'expense_prefix': 'EXP-',
      'revenue_prefix': 'REV-',
      'app_version': '1.0.0',
    };
    for (final entry in settings.entries) {
      await db.insert('app_settings', {
        'key': entry.key,
        'value': entry.value,
      });
    }
  }

  static Future<void> _seedOperatingFunds(DatabaseExecutor db) async {
    final funds = [
      {'name': 'صندوق الماطور', 'fund_type': 'motor', 'balance': 0},
      {'name': 'صندوق التشغيل', 'fund_type': 'operation', 'balance': 0},
      {'name': 'صندوق الصيانة', 'fund_type': 'maintenance', 'balance': 0},
    ];
    for (final f in funds) {
      await db.insert('operating_funds', f);
    }
  }

  static Future<void> _seedBasicLookups(DatabaseExecutor db) async {
    await db.insert('areas', {'name': 'المنطقة الرئيسية'});
    await db.insert('service_types', {'name': 'تعبئة مياه'});
    await db.insert('service_types', {'name': 'توصيل مياه'});
  }

  static Future<void> _seedAdminUser(DatabaseExecutor db) async {
    const username = 'admin';
    const password = 'admin123';
    const salt = 'saqyak_v1_salt';
    final hash = sha256.convert(utf8.encode('$salt:$password')).toString();

    final adminRole = await db.query(
      'roles',
      where: 'name = ?',
      whereArgs: ['admin'],
      limit: 1,
    );
    final roleId = adminRole.first['id'] as int;

    await db.insert('users', {
      'username': username,
      'password_hash': hash,
      'salt': salt,
      'full_name': 'المدير العام',
      'role_id': roleId,
      'is_active': 1,
    });
  }
}