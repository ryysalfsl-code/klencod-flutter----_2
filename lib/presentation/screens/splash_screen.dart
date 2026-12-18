import 'package:flutter/material.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/db/database_helper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _status = 'جاري تهيئة قاعدة البيانات...';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final users = await db.query('users');
      final roles = await db.query('roles');
      final permissions = await db.query('permissions');
      final accounts = await db.query('chart_of_accounts');
      final settings = await db.query('app_settings');
      final funds = await db.query('operating_funds');

      if (!mounted) return;
      setState(() {
        _status = 'تم التهيئة بنجاح\n'
            'المستخدمون: ${users.length}  |  الأدوار: ${roles.length}\n'
            'الصلاحيات: ${permissions.length}  |  الحسابات: ${accounts.length}\n'
            'الإعدادات: ${settings.length}  |  الصناديق: ${funds.length}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'خطأ: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.water_drop, color: Colors.white, size: 80),
              const SizedBox(height: 16),
              const Text(
                AppStrings.appName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                AppStrings.appTagline,
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 40),
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 24),
              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}