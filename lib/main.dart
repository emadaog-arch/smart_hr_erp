import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartHrErpApp());
}

/// لوحة الألوان الرسمية للنظام
class AppColors {
  static const Color scaffoldBg = Color(0xFFF8FAFC);
  static const Color cardBg = Colors.white;
  static const Color navy = Color(0xFF0F172A);
  static const Color accentBlue = Color(0xFF1E40AF);
  static const Color accentBlueLight = Color(0xFFDBEAFE);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color success = Color(0xFF059669);
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);
}

/// نظام حساب العمل الإضافي
enum OvertimeMode {
  egyptianLaw,
  custom,
}

/// نموذج شريحة التأخير
class LatePenaltyTier {
  final int fromMinute;
  final int toMinute;
  final double deductionDays;

  const LatePenaltyTier({
    required this.fromMinute,
    required this.toMinute,
    required this.deductionDays,
  });

  Map<String, dynamic> toJson() {
    return {
      'fromMinute': fromMinute,
      'toMinute': toMinute,
      'deductionDays': deductionDays,
    };
  }

  factory LatePenaltyTier.fromJson(Map<String, dynamic> json) {
    return LatePenaltyTier(
      fromMinute: (json['fromMinute'] as num?)?.toInt() ?? 0,
      toMinute: (json['toMinute'] as num?)?.toInt() ?? 0,
      deductionDays: (json['deductionDays'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// نموذج الإعدادات الشامل لقوانين ولوائح الموارد البشرية والترخيص
class HrSettingsModel {
  final String companyName;
  final double dailyWorkHours;
  final double employeeInsurancePercent;
  final double companyInsurancePercent;
  final double minInsurableWage;
  final double maxInsurableWage;
  final OvertimeMode overtimeMode;
  final double customDayOvertimeRate;
  final double customNightOvertimeRate;
  final double customHolidayOvertimeRate;
  final List<LatePenaltyTier> latePenaltyTiers;
  final double annualTaxExemption;
  final String deviceId;
  final bool isProLicensed;
  final String licenseSerial;

  const HrSettingsModel({
    required this.companyName,
    required this.dailyWorkHours,
    required this.employeeInsurancePercent,
    required this.companyInsurancePercent,
    required this.minInsurableWage,
    required this.maxInsurableWage,
    required this.overtimeMode,
    required this.customDayOvertimeRate,
    required this.customNightOvertimeRate,
    required this.customHolidayOvertimeRate,
    required this.latePenaltyTiers,
    required this.annualTaxExemption,
    required this.deviceId,
    required this.isProLicensed,
    required this.licenseSerial,
  });

  factory HrSettingsModel.defaults({required String deviceId}) {
    return HrSettingsModel(
      companyName: 'شركة النخبة للتقنية والأعمال',
      dailyWorkHours: 8.0,
      employeeInsurancePercent: 11.0,
      companyInsurancePercent: 18.75,
      minInsurableWage: 2300.0,
      maxInsurableWage: 14500.0,
      overtimeMode: OvertimeMode.egyptianLaw,
      customDayOvertimeRate: 1.5,
      customNightOvertimeRate: 1.75,
      customHolidayOvertimeRate: 2.0,
      latePenaltyTiers: const [
        LatePenaltyTier(fromMinute: 16, toMinute: 30, deductionDays: 0.25),
        LatePenaltyTier(fromMinute: 31, toMinute: 60, deductionDays: 0.50),
        LatePenaltyTier(fromMinute: 61, toMinute: 120, deductionDays: 1.00),
      ],
      annualTaxExemption: 20000.0,
      deviceId: deviceId,
      isProLicensed: false,
      licenseSerial: '',
    );
  }

  double get effectiveDayOvertime =>
      overtimeMode == OvertimeMode.egyptianLaw ? 1.35 : customDayOvertimeRate;

  double get effectiveNightOvertime =>
      overtimeMode == OvertimeMode.egyptianLaw ? 1.70 : customNightOvertimeRate;

  double get effectiveHolidayOvertime =>
      overtimeMode == OvertimeMode.egyptianLaw ? 2.00 : customHolidayOvertimeRate;

  HrSettingsModel copyWith({
    String? companyName,
    double? dailyWorkHours,
    double? employeeInsurancePercent,
    double? companyInsurancePercent,
    double? minInsurableWage,
    double? maxInsurableWage,
    OvertimeMode? overtimeMode,
    double? customDayOvertimeRate,
    double? customNightOvertimeRate,
    double? customHolidayOvertimeRate,
    List<LatePenaltyTier>? latePenaltyTiers,
    double? annualTaxExemption,
    String? deviceId,
    bool? isProLicensed,
    String? licenseSerial,
  }) {
    return HrSettingsModel(
      companyName: companyName ?? this.companyName,
      dailyWorkHours: dailyWorkHours ?? this.dailyWorkHours,
      employeeInsurancePercent:
          employeeInsurancePercent ?? this.employeeInsurancePercent,
      companyInsurancePercent:
          companyInsurancePercent ?? this.companyInsurancePercent,
      minInsurableWage: minInsurableWage ?? this.minInsurableWage,
      maxInsurableWage: maxInsurableWage ?? this.maxInsurableWage,
      overtimeMode: overtimeMode ?? this.overtimeMode,
      customDayOvertimeRate:
          customDayOvertimeRate ?? this.customDayOvertimeRate,
      customNightOvertimeRate:
          customNightOvertimeRate ?? this.customNightOvertimeRate,
      customHolidayOvertimeRate:
          customHolidayOvertimeRate ?? this.customHolidayOvertimeRate,
      latePenaltyTiers: latePenaltyTiers ?? this.latePenaltyTiers,
      annualTaxExemption: annualTaxExemption ?? this.annualTaxExemption,
      deviceId: deviceId ?? this.deviceId,
      isProLicensed: isProLicensed ?? this.isProLicensed,
      licenseSerial: licenseSerial ?? this.licenseSerial,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'companyName': companyName,
      'dailyWorkHours': dailyWorkHours,
      'employeeInsurancePercent': employeeInsurancePercent,
      'companyInsurancePercent': companyInsurancePercent,
      'minInsurableWage': minInsurableWage,
      'maxInsurableWage': maxInsurableWage,
      'overtimeMode': overtimeMode.name,
      'customDayOvertimeRate': customDayOvertimeRate,
      'customNightOvertimeRate': customNightOvertimeRate,
      'customHolidayOvertimeRate': customHolidayOvertimeRate,
      'latePenaltyTiers': latePenaltyTiers.map((e) => e.toJson()).toList(),
      'annualTaxExemption': annualTaxExemption,
      'deviceId': deviceId,
      'isProLicensed': isProLicensed,
      'licenseSerial': licenseSerial,
    };
  }

  factory HrSettingsModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackDeviceId,
  }) {
    final rawTiers = json['latePenaltyTiers'];
    final List<LatePenaltyTier> parsedTiers = [];
    if (rawTiers is List) {
      for (final item in rawTiers) {
        if (item is Map<String, dynamic>) {
          parsedTiers.add(LatePenaltyTier.fromJson(item));
        } else if (item is Map) {
          parsedTiers.add(
            LatePenaltyTier.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final modeStr = json['overtimeMode'] as String? ?? 'egyptianLaw';
    final parsedMode = modeStr == OvertimeMode.custom.name
        ? OvertimeMode.custom
        : OvertimeMode.egyptianLaw;

    return HrSettingsModel(
      companyName: (json['companyName'] as String?)?.trim().isNotEmpty == true
          ? (json['companyName'] as String).trim()
          : 'شركة النخبة للتقنية والأعمال',
      dailyWorkHours: (json['dailyWorkHours'] as num?)?.toDouble() ?? 8.0,
      employeeInsurancePercent:
          (json['employeeInsurancePercent'] as num?)?.toDouble() ?? 11.0,
      companyInsurancePercent:
          (json['companyInsurancePercent'] as num?)?.toDouble() ?? 18.75,
      minInsurableWage:
          (json['minInsurableWage'] as num?)?.toDouble() ?? 2300.0,
      maxInsurableWage:
          (json['maxInsurableWage'] as num?)?.toDouble() ?? 14500.0,
      overtimeMode: parsedMode,
      customDayOvertimeRate:
          (json['customDayOvertimeRate'] as num?)?.toDouble() ?? 1.5,
      customNightOvertimeRate:
          (json['customNightOvertimeRate'] as num?)?.toDouble() ?? 1.75,
      customHolidayOvertimeRate:
          (json['customHolidayOvertimeRate'] as num?)?.toDouble() ?? 2.0,
      latePenaltyTiers: parsedTiers,
      annualTaxExemption:
          (json['annualTaxExemption'] as num?)?.toDouble() ?? 20000.0,
      deviceId: (json['deviceId'] as String?)?.isNotEmpty == true
          ? json['deviceId'] as String
          : fallbackDeviceId,
      isProLicensed: (json['isProLicensed'] as bool?) ?? false,
      licenseSerial: (json['licenseSerial'] as String?) ?? '',
    );
  }
}

/// وحدة التحكم المسؤولة عن إدارة وحفظ واسترجاع البيانات محلياً
class HrSettingsController extends ChangeNotifier {
  static const String _settingsStorageKey = 'smart_hr_erp_settings_v1';
  static const String _deviceIdStorageKey = 'smart_hr_erp_device_id_v1';

  HrSettingsModel _settings = HrSettingsModel.defaults(deviceId: 'HR-INIT-0000');
  bool _isLoading = true;

  HrSettingsModel get settings => _settings;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    String? savedDeviceId = prefs.getString(_deviceIdStorageKey);

    if (savedDeviceId == null || savedDeviceId.isEmpty) {
      savedDeviceId = _generateRandomDeviceId();
      await prefs.setString(_deviceIdStorageKey, savedDeviceId);
    }

    final rawJson = prefs.getString(_settingsStorageKey);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        _settings = HrSettingsModel.fromJson(
          decoded,
          fallbackDeviceId: savedDeviceId,
        ).copyWith(deviceId: savedDeviceId);
      } catch (_) {
        _settings = HrSettingsModel.defaults(deviceId: savedDeviceId);
      }
    } else {
      _settings = HrSettingsModel.defaults(deviceId: savedDeviceId);
      await _persistSettings(prefs);
    }

    _isLoading = false;
    notifyListeners();
  }

  String _generateRandomDeviceId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    String block() => List.generate(
          4,
          (_) => chars[rand.nextInt(chars.length)],
        ).join();
    return 'HR-${block()}-${block()}-${block()}';
  }

  Future<void> _persistSettings([SharedPreferences? instance]) async {
    final prefs = instance ?? await SharedPreferences.getInstance();
    await prefs.setString(_settingsStorageKey, jsonEncode(_settings.toJson()));
  }

  Future<void> saveSettings(HrSettingsModel updated) async {
    _settings = updated.copyWith(deviceId: _settings.deviceId);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> addLateTier(LatePenaltyTier tier) async {
    final updatedTiers = List<LatePenaltyTier>.from(_settings.latePenaltyTiers)
      ..add(tier)
      ..sort((a, b) => a.fromMinute.compareTo(b.fromMinute));
    _settings = _settings.copyWith(latePenaltyTiers: updatedTiers);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> removeLateTier(int index) async {
    if (index < 0 || index >= _settings.latePenaltyTiers.length) return;
    final updatedTiers = List<LatePenaltyTier>.from(_settings.latePenaltyTiers)
      ..removeAt(index);
    _settings = _settings.copyWith(latePenaltyTiers: updatedTiers);
    await _persistSettings();
    notifyListeners();
  }

  Future<bool> activateLicense(String serialInput) async {
    final cleaned = serialInput.trim();
    if (cleaned.startsWith('PRO-') && cleaned.length > 4) {
      _settings = _settings.copyWith(
        isProLicensed: true,
        licenseSerial: cleaned,
      );
      await _persistSettings();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> deactivateLicense() async {
    _settings = _settings.copyWith(
      isProLicensed: false,
      licenseSerial: '',
    );
    await _persistSettings();
    notifyListeners();
  }

  String exportBackupJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_settings.toJson());
  }

  Future<String?> importBackupJson(String rawJson) async {
    try {
      final trimmed = rawJson.trim();
      if (trimmed.isEmpty) {
        return 'برجاء لصق كود النسخة الاحتياطية أولاً.';
      }
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        return 'صيغة كود JSON غير صالحة.';
      }
      final restored = HrSettingsModel.fromJson(
        decoded,
        fallbackDeviceId: _settings.deviceId,
      ).copyWith(deviceId: _settings.deviceId);
      _settings = restored;
      await _persistSettings();
      notifyListeners();
      return null;
    } catch (_) {
      return 'حدث خطأ أثناء قراءة كود JSON. تأكد من صحة الكود المنسوخ.';
    }
  }

  Future<void> resetToDefaults() async {
    _settings = HrSettingsModel.defaults(deviceId: _settings.deviceId).copyWith(
      isProLicensed: _settings.isProLicensed,
      licenseSerial: _settings.licenseSerial,
    );
    await _persistSettings();
    notifyListeners();
  }
}

/// التطبيق الرئيسي
class SmartHrErpApp extends StatefulWidget {
  const SmartHrErpApp({super.key});

  @override
  State<SmartHrErpApp> createState() => _SmartHrErpAppState();
}

class _SmartHrErpAppState extends State<SmartHrErpApp> {
  final HrSettingsController _controller = HrSettingsController();

  @override
  void initState() {
    super.initState();
    _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentBlue,
        primary: AppColors.accentBlue,
        secondary: AppColors.navy,
        surface: AppColors.cardBg,
      ),
      dividerColor: AppColors.border,
    );

    final cairoTheme = baseTheme.copyWith(
      textTheme: GoogleFonts.cairoTextTheme(baseTheme.textTheme).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.navy,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: GoogleFonts.cairo(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
        hintStyle: GoogleFonts.cairo(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.accentBlue, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: GoogleFonts.cairo(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: GoogleFonts.cairo(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );

    return MaterialApp(
      title: 'Smart HR ERP',
      debugShowCheckedModeBanner: false,
      theme: cairoTheme,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const _SplashLoadingScreen();
          }
          return MainShellScreen(controller: _controller);
        },
      ),
    );
  }
}

/// شاشة التحميل المبدئية
class _SplashLoadingScreen extends StatelessWidget {
  const _SplashLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.accentBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.business_center_rounded,
                size: 44,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Smart HR ERP',
              style: GoogleFonts.cairo(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'جاري تحميل إعدادات النظام والقوانين...',
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// عنصر في القائمة الجانبية
class _NavItemData {
  final String title;
  final IconData icon;
  final String subtitle;

  const _NavItemData({
    required this.title,
    required this.icon,
    required this.subtitle,
  });
}

/// الهيكل الرئيسي المتجاوب (Sidebar للكمبيوتر/الويب و Drawer للموبايل)
class MainShellScreen extends StatefulWidget {
  final HrSettingsController controller;

  const MainShellScreen({super.key, required this.controller});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;

  static const List<_NavItemData> _navItems = [
    _NavItemData(
      title: 'لوحة التحكم',
      icon: Icons.dashboard_rounded,
      subtitle: 'نظرة عامة ومؤشرات الأداء',
    ),
    _NavItemData(
      title: 'الموظفين',
      icon: Icons.people_alt_rounded,
      subtitle: 'ملفات الموظفين والعقود',
    ),
    _NavItemData(
      title: 'البصمة والورديات',
      icon: Icons.fingerprint_rounded,
      subtitle: 'الحضور والانصراف والورديات',
    ),
    _NavItemData(
      title: 'الإجازات',
      icon: Icons.event_available_rounded,
      subtitle: 'أرصدة وطلبات الإجازات',
    ),
    _NavItemData(
      title: 'الرواتب والتقارير',
      icon: Icons.receipt_long_rounded,
      subtitle: 'مسيرات الرواتب والتقارير المالية',
    ),
    _NavItemData(
      title: 'الإعدادات والتراخيص',
      icon: Icons.settings_suggest_rounded,
      subtitle: 'القوانين، النسخ الاحتياطي، الترخيص',
    ),
  ];

  void _navigateTo(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildCurrentPage() {
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(
          controller: widget.controller,
          onOpenSettings: () => _navigateTo(5),
        );
      case 1:
        return PlaceholderModuleScreen(
          title: 'إدارة شؤون الموظفين',
          icon: Icons.people_alt_rounded,
          description:
              'سيتم في المرحلة القادمة بناء قاعدة بيانات الموظفين الكاملة شاملة البيانات الوظيفية، العقود، الأجور الأساسية والمتغيرة، والأجر التأميني.',
          plannedFeatures: const [
            'ملف موظف متكامل وبيانات التعيين والرقم القومي والتأميني',
            'ربط تلقائي مع الحد الأدنى والأقصى للأجر التأميني من الإعدادات',
            'استيراد وتصدير بيانات الموظفين',
          ],
          onBackToDashboard: () => _navigateTo(0),
          onOpenSettings: () => _navigateTo(5),
        );
      case 2:
        return PlaceholderModuleScreen(
          title: 'البصمة والورديات',
          icon: Icons.fingerprint_rounded,
          description:
              'وحدة متابعة الحضور والانصراف وتوزيع الورديات مع تطبيق لوائح التأخير والإضافي المحددة في الإعدادات تلقائياً.',
          plannedFeatures: const [
            'استيراد سجلات البصمة من أجهزة الحضور (CSV / Excel)',
            'حساب دقائق التأخير وتطبيق شرائح الخصم المرنة آلياً',
            'احتساب ساعات الإضافي النهاري والليلي والعطلات وفق القانون المختار',
          ],
          onBackToDashboard: () => _navigateTo(0),
          onOpenSettings: () => _navigateTo(5),
        );
      case 3:
        return PlaceholderModuleScreen(
          title: 'إدارة الإجازات والأذونات',
          icon: Icons.event_available_rounded,
          description:
              'متابعة الأرصدة السنوية والاعتيادية والعارضة والمرضية وإدارة موافقات المديرين.',
          plannedFeatures: const [
            'حساب تلقائي لأرصدة الإجازات وفق سنوات الخدمة',
            'طلبات الأذونات الصباحية والمسائية وربطها بالتأخيرات',
            'تقويم الإجازات الرسمية والعطلات السنوية',
          ],
          onBackToDashboard: () => _navigateTo(0),
          onOpenSettings: () => _navigateTo(5),
        );
      case 4:
        return PlaceholderModuleScreen(
          title: 'الرواتب والتقارير المالية',
          icon: Icons.receipt_long_rounded,
          description:
              'محرك احتساب الرواتب الشهرية (Payroll Engine) وفق قانون التأمينات 148 وضريبة كسب العمل.',
          plannedFeatures: const [
            'مفردات راتب تفصيلية (Payslip) لكل موظف قابلة للطباعة',
            'حساب تلقائي لحصة الموظف والشركة في التأمينات الاجتماعية',
            'حساب شرائح ضريبة كسب العمل بعد خصم حد الإعفاء الشخصي السنوي',
          ],
          onBackToDashboard: () => _navigateTo(0),
          onOpenSettings: () => _navigateTo(5),
        );
      case 5:
      default:
        return SettingsAndLicenseScreen(controller: widget.controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final bool isDesktop = width >= 960;
    final settings = widget.controller.settings;
    final currentNav = _navItems[_selectedIndex];

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: isDesktop
          ? null
          : AppBar(
              title: Text(currentNav.title),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: AppColors.border),
              ),
              actions: [
                if (settings.isProLicensed)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Center(child: _ProStatusChip(compact: true)),
                  ),
              ],
            ),
      drawer: isDesktop
          ? null
          : Drawer(
              width: 280,
              backgroundColor: AppColors.navy,
              child: _SidebarContent(
                selectedIndex: _selectedIndex,
                navItems: _navItems,
                settings: settings,
                onSelect: (index) {
                  Navigator.of(context).pop();
                  _navigateTo(index);
                },
              ),
            ),
      body: isDesktop
          ? Row(
              children: [
                SizedBox(
                  width: 276,
                  child: _SidebarContent(
                    selectedIndex: _selectedIndex,
                    navItems: _navItems,
                    settings: settings,
                    onSelect: _navigateTo,
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      _DesktopTopBar(
                        title: currentNav.title,
                        subtitle: currentNav.subtitle,
                        settings: settings,
                        onOpenSettings: () => _navigateTo(5),
                      ),
                      Expanded(child: _buildCurrentPage()),
                    ],
                  ),
                ),
              ],
            )
          : _buildCurrentPage(),
    );
  }
}

/// محتوى القائمة الجانبية المشترك بين Desktop و Mobile Drawer
class _SidebarContent extends StatelessWidget {
  final int selectedIndex;
  final List<_NavItemData> navItems;
  final HrSettingsModel settings;
  final ValueChanged<int> onSelect;

  const _SidebarContent({
    required this.selectedIndex,
    required this.navItems,
    required this.settings,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.navy,
      child: SafeArea(
        child: Column(
          children: [
            // شعار النظام
            Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.white.withAlpha(20)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.hub_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Smart HR ERP',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          settings.companyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 11.5,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // عناصر القائمة
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                itemCount: navItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final item = navItems[index];
                  final isSelected = index == selectedIndex;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onSelect(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.accentBlue
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 21,
                              color: isSelected ? Colors.white : Colors.white70,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color:
                                      isSelected ? Colors.white : Colors.white70,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // شارة الترخيص بالأسفل
            Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: settings.isProLicensed
                      ? AppColors.success.withAlpha(38)
                      : Colors.white.withAlpha(14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: settings.isProLicensed
                        ? AppColors.success.withAlpha(120)
                        : Colors.white.withAlpha(25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          settings.isProLicensed
                              ? Icons.verified_rounded
                              : Icons.workspace_premium_outlined,
                          size: 18,
                          color: settings.isProLicensed
                              ? const Color(0xFF34D399)
                              : Colors.amberAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            settings.isProLicensed
                                ? 'نسخة الشركات مفعلة'
                                : 'النسخة التجريبية',
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'معرف الجهاز: ${settings.deviceId}',
                      style: GoogleFonts.cairo(
                        fontSize: 10.5,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الشريط العلوي لشاشات الكمبيوتر والويب
class _DesktopTopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final HrSettingsModel settings;
  final VoidCallback onOpenSettings;

  const _DesktopTopBar({
    required this.title,
    required this.subtitle,
    required this.settings,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (settings.isProLicensed)
            const _ProStatusChip()
          else
            InkWell(
              onTap: onOpenSettings,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.warning.withAlpha(80)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.key_rounded,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'تفعيل نسخة الشركات',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  size: 18,
                  color: AppColors.accentBlue,
                ),
                const SizedBox(width: 8),
                Text(
                  settings.companyName,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شارة تفعيل النسخة الكاملة
class _ProStatusChip extends StatelessWidget {
  final bool compact;

  const _ProStatusChip({this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.success.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_rounded,
            size: 16,
            color: AppColors.success,
          ),
          const SizedBox(width: 6),
          Text(
            'نسخة الشركات مفعلة',
            style: GoogleFonts.cairo(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة موحدة بالهوية البصرية (حواف 12 وظل خفيف)
class _ErpCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _ErpCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// ============================================================================
/// 1. شاشة لوحة التحكم (Dashboard)
/// ============================================================================
class DashboardScreen extends StatelessWidget {
  final HrSettingsController controller;
  final VoidCallback onOpenSettings;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  String _formatNumber(num value) {
    final str = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
    final parts = str.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    // قاعدة أجور تأمينية تقديرية لحساب مؤشر حصة الشركة بشكل ديناميكي متزامن مع الإعدادات
    const double estimatedMonthlyInsurablePayroll = 260000.0;
    final double companyInsuranceShareValue =
        estimatedMonthlyInsurablePayroll *
            (settings.companyInsurancePercent / 100);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // بانر الترحيب الاحترافي باسم الشركة
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.navy, AppColors.accentBlue],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentBlue.withAlpha(45),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(32),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                settings.isProLicensed
                                    ? 'نسخة الشركات مفعلة'
                                    : 'المرحلة الأولى • التأسيس واللوائح',
                                style: GoogleFonts.cairo(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'مرحباً بكم في ${settings.companyName}',
                          style: GoogleFonts.cairo(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'لوحة القيادة التنفيذية لإدارة الموارد البشرية، التأمينات (قانون 148)، والرواتب.',
                          style: GoogleFonts.cairo(
                            fontSize: 13.5,
                            color: Colors.white.withAlpha(220),
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: onOpenSettings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.navy,
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 19),
                      label: const Text('تعديل القوانين واللوائح'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 4 بطاقات إحصائية (KPI Cards)
              LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final int crossAxisCount = w >= 1050
                      ? 4
                      : w >= 600
                          ? 2
                          : 1;
                  const double spacing = 16;
                  final double itemWidth =
                      (w - (spacing * (crossAxisCount - 1))) / crossAxisCount;

                  final kpis = [
                    _KpiCardData(
                      title: 'إجمالي الموظفين',
                      value: '48 موظف',
                      subtitle: '46 نشط • 2 في إجازة',
                      icon: Icons.groups_rounded,
                      color: AppColors.accentBlue,
                      bgColor: AppColors.accentBlueLight,
                    ),
                    _KpiCardData(
                      title: 'الحضور اليومي',
                      value: '45 / 48',
                      subtitle: 'نسبة الالتزام 93.8%',
                      icon: Icons.how_to_reg_rounded,
                      color: AppColors.success,
                      bgColor: AppColors.successBg,
                    ),
                    _KpiCardData(
                      title: 'إجمالي الرواتب',
                      value: '${_formatNumber(320000)} ج.م',
                      subtitle: 'مسير الشهر التقديري',
                      icon: Icons.account_balance_wallet_rounded,
                      color: AppColors.navy,
                      bgColor: const Color(0xFFE2E8F0),
                    ),
                    _KpiCardData(
                      title: 'حصة الشركة في التأمينات',
                      value: '${_formatNumber(companyInsuranceShareValue)} ج.م',
                      subtitle:
                          'وفق نسبة ${settings.companyInsurancePercent}% المعتمدة',
                      icon: Icons.shield_rounded,
                      color: AppColors.warning,
                      bgColor: AppColors.warningBg,
                    ),
                  ];

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: kpis.map((kpi) {
                      return SizedBox(
                        width: itemWidth,
                        child: _ErpCard(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: kpi.bgColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  kpi.icon,
                                  color: kpi.color,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      kpi.title,
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      kpi.value,
                                      style: GoogleFonts.cairo(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      kpi.subtitle,
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 20),

              // التنبيهات الذكية + ملخص القوانين الحالية
              LayoutBuilder(
                builder: (context, constraints) {
                  final bool twoColumns = constraints.maxWidth >= 900;
                  final alertsSection = _SmartAlertsCard(
                    settings: settings,
                    onOpenSettings: onOpenSettings,
                    formatNumber: _formatNumber,
                  );
                  final lawSummarySection = _ActiveLawSummaryCard(
                    settings: settings,
                    onOpenSettings: onOpenSettings,
                    formatNumber: _formatNumber,
                  );

                  if (twoColumns) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: alertsSection),
                        const SizedBox(width: 16),
                        Expanded(flex: 2, child: lawSummarySection),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      alertsSection,
                      const SizedBox(height: 16),
                      lawSummarySection,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCardData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _KpiCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}

class _SmartAlertsCard extends StatelessWidget {
  final HrSettingsModel settings;
  final VoidCallback onOpenSettings;
  final String Function(num) formatNumber;

  const _SmartAlertsCard({
    required this.settings,
    required this.onOpenSettings,
    required this.formatNumber,
  });

  @override
  Widget build(BuildContext context) {
    return _ErpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_rounded,
                color: AppColors.accentBlue,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'التنبيهات الذكية والتحديثات التشريعية',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _AlertTile(
            icon: Icons.gavel_rounded,
            accentColor: AppColors.warning,
            bgColor: AppColors.warningBg,
            title: 'تحديث الحدين الأدنى والأقصى للتأمينات الاجتماعية (يناير)',
            message:
                'وفقاً لقانون التأمينات الاجتماعية 148، يرجى مراجعة الحدين المسجلين حالياً (الحد الأدنى ${formatNumber(settings.minInsurableWage)} ج.م - الحد الأقصى ${formatNumber(settings.maxInsurableWage)} ج.م) وتحديثهما عند صدور الزيادة السنوية في يناير.',
            actionLabel: 'تحديث الحدود',
            onAction: onOpenSettings,
          ),
          const SizedBox(height: 12),
          _AlertTile(
            icon: Icons.access_time_filled_rounded,
            accentColor: AppColors.accentBlue,
            bgColor: AppColors.accentBlueLight,
            title: settings.overtimeMode == OvertimeMode.egyptianLaw
                ? 'نظام الإضافي: قانون العمل المصري مفعل'
                : 'نظام الإضافي: المعاملات المرنة مفعلة',
            message:
                'المعاملات الحالية: (${settings.effectiveDayOvertime} نهاري / ${settings.effectiveNightOvertime} ليلي / ${settings.effectiveHolidayOvertime} عطلات) • عدد شرائح التأخير المفعلة: ${settings.latePenaltyTiers.length} شرائح.',
            actionLabel: 'مراجعة اللائحة',
            onAction: onOpenSettings,
          ),
          const SizedBox(height: 12),
          _AlertTile(
            icon: settings.isProLicensed
                ? Icons.verified_user_rounded
                : Icons.workspace_premium_rounded,
            accentColor:
                settings.isProLicensed ? AppColors.success : AppColors.danger,
            bgColor: settings.isProLicensed
                ? AppColors.successBg
                : AppColors.dangerBg,
            title: settings.isProLicensed
                ? 'حالة الترخيص: نسخة الشركات مفعلة'
                : 'تنبيه الترخيص: النسخة غير مفعلة',
            message: settings.isProLicensed
                ? 'تم تفعيل النسخة الكاملة على هذا الجهاز (${settings.deviceId}) بالسيريال ${settings.licenseSerial}.'
                : 'أنت تعمل الآن على الوضع التجريبي. أدخل سيريال التفعيل (يبدأ بـ PRO-) لتفعيل نسخة الشركات الكاملة.',
            actionLabel: settings.isProLicensed ? null : 'تفعيل الآن',
            onAction: settings.isProLicensed ? null : onOpenSettings,
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _AlertTile({
    required this.icon,
    required this.accentColor,
    required this.bgColor,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      foregroundColor: AppColors.accentBlue,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: Text(
                      actionLabel!,
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveLawSummaryCard extends StatelessWidget {
  final HrSettingsModel settings;
  final VoidCallback onOpenSettings;
  final String Function(num) formatNumber;

  const _ActiveLawSummaryCard({
    required this.settings,
    required this.onOpenSettings,
    required this.formatNumber,
  });

  @override
  Widget build(BuildContext context) {
    return _ErpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.policy_rounded,
                color: AppColors.navy,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'ملخص اللوائح المطبقة حالياً',
                style: GoogleFonts.cairo(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SummaryRow(
            label: 'ساعات العمل اليومية',
            value: '${settings.dailyWorkHours} ساعات',
          ),
          _SummaryRow(
            label: 'حصة الموظف (تأمينات)',
            value: '${settings.employeeInsurancePercent}%',
          ),
          _SummaryRow(
            label: 'حصة الشركة (تأمينات)',
            value: '${settings.companyInsurancePercent}%',
          ),
          _SummaryRow(
            label: 'الحد الأدنى التأميني',
            value: '${formatNumber(settings.minInsurableWage)} ج.م',
          ),
          _SummaryRow(
            label: 'الحد الأقصى التأميني',
            value: '${formatNumber(settings.maxInsurableWage)} ج.م',
          ),
          _SummaryRow(
            label: 'حد الإعفاء الضريبي السنوي',
            value: '${formatNumber(settings.annualTaxExemption)} ج.م',
          ),
          _SummaryRow(
            label: 'شرائح التأخير المفعلة',
            value: '${settings.latePenaltyTiers.length} شرائح',
            isLast: true,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.edit_note_rounded, size: 20),
              label: const Text('تخصيص القوانين والنسخ الاحتياطي'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.cairo(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// 2. شاشات مؤقتة أنيقة للأقسام الوسطى (المراحل القادمة)
/// ============================================================================
class PlaceholderModuleScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;
  final List<String> plannedFeatures;
  final VoidCallback onBackToDashboard;
  final VoidCallback onOpenSettings;

  const PlaceholderModuleScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.description,
    required this.plannedFeatures,
    required this.onBackToDashboard,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _ErpCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: AppColors.accentBlueLight,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, size: 38, color: AppColors.accentBlue),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'قيد التطوير في المراحل القادمة',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warning,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المزايا المخطط بناؤها في هذا القسم:',
                        style: GoogleFonts.cairo(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...plannedFeatures.map(
                        (feature) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: AppColors.accentBlue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  feature,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: onBackToDashboard,
                      icon: const Icon(Icons.dashboard_rounded, size: 18),
                      label: const Text('العودة للوحة التحكم'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onOpenSettings,
                      icon: const Icon(Icons.settings_rounded, size: 18),
                      label: const Text('ضبط الإعدادات والقوانين'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ============================================================================
/// 3. شاشة الإعدادات المرنة للقوانين واللوائح + النسخ الاحتياطي + التراخيص
/// ============================================================================
class SettingsAndLicenseScreen extends StatefulWidget {
  final HrSettingsController controller;

  const SettingsAndLicenseScreen({super.key, required this.controller});

  @override
  State<SettingsAndLicenseScreen> createState() =>
      _SettingsAndLicenseScreenState();
}

class _SettingsAndLicenseScreenState extends State<SettingsAndLicenseScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _companyNameCtrl;
  late final TextEditingController _dailyHoursCtrl;
  late final TextEditingController _empInsuranceCtrl;
  late final TextEditingController _compInsuranceCtrl;
  late final TextEditingController _minWageCtrl;
  late final TextEditingController _maxWageCtrl;
  late final TextEditingController _customDayOtCtrl;
  late final TextEditingController _customNightOtCtrl;
  late final TextEditingController _customHolidayOtCtrl;
  late final TextEditingController _annualTaxExemptionCtrl;

  // حقول إضافة شريحة تأخير جديدة
  final TextEditingController _tierFromCtrl = TextEditingController();
  final TextEditingController _tierToCtrl = TextEditingController();
  final TextEditingController _tierDeductionCtrl = TextEditingController();

  // حقل التفعيل
  final TextEditingController _serialCtrl = TextEditingController();

  late OvertimeMode _selectedOvertimeMode;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _companyNameCtrl = TextEditingController(text: s.companyName);
    _dailyHoursCtrl = TextEditingController(text: _numToText(s.dailyWorkHours));
    _empInsuranceCtrl =
        TextEditingController(text: _numToText(s.employeeInsurancePercent));
    _compInsuranceCtrl =
        TextEditingController(text: _numToText(s.companyInsurancePercent));
    _minWageCtrl = TextEditingController(text: _numToText(s.minInsurableWage));
    _maxWageCtrl = TextEditingController(text: _numToText(s.maxInsurableWage));
    _customDayOtCtrl =
        TextEditingController(text: _numToText(s.customDayOvertimeRate));
    _customNightOtCtrl =
        TextEditingController(text: _numToText(s.customNightOvertimeRate));
    _customHolidayOtCtrl =
        TextEditingController(text: _numToText(s.customHolidayOvertimeRate));
    _annualTaxExemptionCtrl =
        TextEditingController(text: _numToText(s.annualTaxExemption));
    _selectedOvertimeMode = s.overtimeMode;
    _serialCtrl.text = s.licenseSerial;
  }

  void _syncControllersFromSettings() {
    final s = widget.controller.settings;
    setState(() {
      _companyNameCtrl.text = s.companyName;
      _dailyHoursCtrl.text = _numToText(s.dailyWorkHours);
      _empInsuranceCtrl.text = _numToText(s.employeeInsurancePercent);
      _compInsuranceCtrl.text = _numToText(s.companyInsurancePercent);
      _minWageCtrl.text = _numToText(s.minInsurableWage);
      _maxWageCtrl.text = _numToText(s.maxInsurableWage);
      _customDayOtCtrl.text = _numToText(s.customDayOvertimeRate);
      _customNightOtCtrl.text = _numToText(s.customNightOvertimeRate);
      _customHolidayOtCtrl.text = _numToText(s.customHolidayOvertimeRate);
      _annualTaxExemptionCtrl.text = _numToText(s.annualTaxExemption);
      _selectedOvertimeMode = s.overtimeMode;
      _serialCtrl.text = s.licenseSerial;
    });
  }

  String _numToText(double v) {
    return v % 1 == 0 ? v.toInt().toString() : v.toString();
  }

  @override
  void dispose() {
    _companyNameCtrl.dispose();
    _dailyHoursCtrl.dispose();
    _empInsuranceCtrl.dispose();
    _compInsuranceCtrl.dispose();
    _minWageCtrl.dispose();
    _maxWageCtrl.dispose();
    _customDayOtCtrl.dispose();
    _customNightOtCtrl.dispose();
    _customHolidayOtCtrl.dispose();
    _annualTaxExemptionCtrl.dispose();
    _tierFromCtrl.dispose();
    _tierToCtrl.dispose();
    _tierDeductionCtrl.dispose();
    _serialCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? AppColors.danger : AppColors.navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _saveAllSettings() async {
    if (!_formKey.currentState!.validate()) {
      _showMessage('يرجى مراجعة الحقول المدخلة والتأكد من صحتها.', isError: true);
      return;
    }

    final minWage = double.parse(_minWageCtrl.text.trim());
    final maxWage = double.parse(_maxWageCtrl.text.trim());
    if (minWage >= maxWage) {
      _showMessage(
        'يجب أن يكون الحد الأقصى للأجر التأميني أكبر من الحد الأدنى.',
        isError: true,
      );
      return;
    }

    final current = widget.controller.settings;
    final updated = current.copyWith(
      companyName: _companyNameCtrl.text.trim(),
      dailyWorkHours: double.parse(_dailyHoursCtrl.text.trim()),
      employeeInsurancePercent: double.parse(_empInsuranceCtrl.text.trim()),
      companyInsurancePercent: double.parse(_compInsuranceCtrl.text.trim()),
      minInsurableWage: minWage,
      maxInsurableWage: maxWage,
      overtimeMode: _selectedOvertimeMode,
      customDayOvertimeRate: double.parse(_customDayOtCtrl.text.trim()),
      customNightOvertimeRate: double.parse(_customNightOtCtrl.text.trim()),
      customHolidayOvertimeRate: double.parse(_customHolidayOtCtrl.text.trim()),
      annualTaxExemption: double.parse(_annualTaxExemptionCtrl.text.trim()),
    );

    await widget.controller.saveSettings(updated);
    _showMessage('تم حفظ جميع القوانين والإعدادات بنجاح.');
  }

  Future<void> _addLatePenaltyTier() async {
    final fromVal = int.tryParse(_tierFromCtrl.text.trim());
    final toVal = int.tryParse(_tierToCtrl.text.trim());
    final dedVal = double.tryParse(_tierDeductionCtrl.text.trim());

    if (fromVal == null || toVal == null || dedVal == null) {
      _showMessage('يرجى إدخال أرقام صحيحة لشريحة التأخير.', isError: true);
      return;
    }
    if (fromVal < 0 || toVal <= fromVal) {
      _showMessage(
        'تأكد أن "إلى دقيقة" أكبر من "من دقيقة".',
        isError: true,
      );
      return;
    }
    if (dedVal <= 0) {
      _showMessage('يجب أن تكون قيمة الخصم أكبر من صفر.', isError: true);
      return;
    }

    await widget.controller.addLateTier(
      LatePenaltyTier(
        fromMinute: fromVal,
        toMinute: toVal,
        deductionDays: dedVal,
      ),
    );
    _tierFromCtrl.clear();
    _tierToCtrl.clear();
    _tierDeductionCtrl.clear();
    _showMessage('تمت إضافة شريحة التأخير وحفظها.');
  }

  Future<void> _copyBackupJson() async {
    final jsonText = widget.controller.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    _showMessage('تم نسخ كود النسخة الاحتياطية (JSON) إلى الحافظة.');
  }

  Future<void> _openRestoreDialog() async {
    final pasteCtrl = TextEditingController();
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              title: Text(
                'استرجاع البيانات من نسخة احتياطية',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppColors.navy,
                ),
              ),
              content: SizedBox(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'قم بلصق كود JSON الكامل لاستعادة إعدادات الشركة والقوانين واللوائح:',
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pasteCtrl,
                      maxLines: 8,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                      decoration: const InputDecoration(
                        hintText: '{"companyName": "...", ...}',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (dialogError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        dialogError!,
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final error = await widget.controller
                        .importBackupJson(pasteCtrl.text);
                    if (error != null) {
                      setDialogState(() {
                        dialogError = error;
                      });
                    } else {
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      _syncControllersFromSettings();
                      _showMessage('تم استرجاع البيانات وتطبيقها بنجاح.');
                    }
                  },
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text('استرجاع البيانات'),
                ),
              ],
            );
          },
        );
      },
    );
    pasteCtrl.dispose();
  }

  Future<void> _activateLicense() async {
    final success =
        await widget.controller.activateLicense(_serialCtrl.text.trim());
    if (success) {
      _showMessage('تم تفعيل نسخة الشركات الكاملة بنجاح!');
    } else {
      _showMessage(
        'سيريال التفعيل غير صحيح. يجب أن يبدأ الكود بـ PRO- (مثال: PRO-2026-VIP).',
        isError: true,
      );
    }
  }

  Future<void> _resetDefaults() async {
    await widget.controller.resetToDefaults();
    _syncControllersFromSettings();
    _showMessage('تمت استعادة الإعدادات الافتراضية للقانون.');
  }

  String? _validatePositiveDouble(String? val, String fieldName) {
    if (val == null || val.trim().isEmpty) {
      return 'حقل $fieldName مطلوب';
    }
    final parsed = double.tryParse(val.trim());
    if (parsed == null || parsed <= 0) {
      return 'أدخل قيمة رقمية موجبة صحيحة';
    }
    return null;
  }

  String? _validateNonNegativeDouble(String? val, String fieldName) {
    if (val == null || val.trim().isEmpty) {
      return 'حقل $fieldName مطلوب';
    }
    final parsed = double.tryParse(val.trim());
    if (parsed == null || parsed < 0) {
      return 'أدخل قيمة رقمية صحيحة';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final backupJson = widget.controller.exportBackupJson();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // شريط العنوان وحفظ الإعدادات العلوي
                _ErpCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الإعدادات الديناميكية للقوانين واللوائح',
                            style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          Text(
                            'يتم حفظ كافة التعديلات محلياً وتطبيقها فوراً على النظام.',
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _resetDefaults,
                            icon: const Icon(Icons.restart_alt_rounded, size: 18),
                            label: const Text('استعادة الافتراضي'),
                          ),
                          ElevatedButton.icon(
                            onPressed: _saveAllSettings,
                            icon: const Icon(Icons.save_rounded, size: 18),
                            label: const Text('حفظ الإعدادات'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 1. إعدادات الشركة + ضريبة كسب العمل
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 820;
                    final companyCard = _ErpCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.business_rounded,
                            title: 'إعدادات الشركة وساعات العمل',
                            subtitle: 'الهوية الأساسية للشركة والدوام الافتراضي',
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _companyNameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'اسم الشركة',
                              prefixIcon: Icon(Icons.apartment_rounded),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'برجاء إدخال اسم الشركة';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _dailyHoursCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'عدد ساعات العمل اليومية الافتراضية',
                              suffixText: 'ساعة / يوم',
                              prefixIcon: Icon(Icons.schedule_rounded),
                            ),
                            validator: (v) =>
                                _validatePositiveDouble(v, 'ساعات العمل'),
                          ),
                        ],
                      ),
                    );

                    final taxCard = _ErpCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.account_balance_rounded,
                            title: 'إعدادات ضريبة كسب العمل',
                            subtitle: 'تخصيص حد الإعفاء الضريبي السنوي للموظفين',
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _annualTaxExemptionCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'حد الإعفاء الشخصي السنوي',
                              suffixText: 'ج.م / سنوياً',
                              prefixIcon: Icon(Icons.request_quote_rounded),
                            ),
                            validator: (v) => _validateNonNegativeDouble(
                              v,
                              'حد الإعفاء الشخصي',
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.accentBlueLight.withAlpha(110),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.accentBlue,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'يُقسم حد الإعفاء الشخصي السنوي على 12 شهراً عند احتساب ضريبة كسب العمل الشهرية.',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: companyCard),
                          const SizedBox(width: 16),
                          Expanded(child: taxCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        companyCard,
                        const SizedBox(height: 16),
                        taxCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 18),

                // 2. إعدادات التأمينات الاجتماعية (قانون 148)
                _ErpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.security_rounded,
                        title: 'إعدادات التأمينات الاجتماعية (قانون 148)',
                        subtitle:
                            'نسب الاشتراكات التأمينية والحدين الأدنى والأقصى لأجر الاشتراك',
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 780;
                          final cols = isWide
                              ? 4
                              : constraints.maxWidth >= 500
                                  ? 2
                                  : 1;
                          const gap = 14.0;
                          final itemW =
                              (constraints.maxWidth - gap * (cols - 1)) / cols;

                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              SizedBox(
                                width: itemW,
                                child: TextFormField(
                                  controller: _empInsuranceCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'حصة الموظف %',
                                    suffixText: '%',
                                    prefixIcon: Icon(Icons.person_rounded),
                                  ),
                                  validator: (v) => _validateNonNegativeDouble(
                                    v,
                                    'حصة الموظف',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemW,
                                child: TextFormField(
                                  controller: _compInsuranceCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'حصة الشركة %',
                                    suffixText: '%',
                                    prefixIcon: Icon(Icons.domain_rounded),
                                  ),
                                  validator: (v) => _validateNonNegativeDouble(
                                    v,
                                    'حصة الشركة',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemW,
                                child: TextFormField(
                                  controller: _minWageCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'الحد الأدنى للأجر التأميني',
                                    suffixText: 'ج.م',
                                    prefixIcon: Icon(Icons.south_rounded),
                                  ),
                                  validator: (v) => _validatePositiveDouble(
                                    v,
                                    'الحد الأدنى',
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: itemW,
                                child: TextFormField(
                                  controller: _maxWageCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'الحد الأقصى للأجر التأميني',
                                    suffixText: 'ج.م',
                                    prefixIcon: Icon(Icons.north_rounded),
                                  ),
                                  validator: (v) => _validatePositiveDouble(
                                    v,
                                    'الحد الأقصى',
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 3. إعدادات الإضافي (Overtime)
                _ErpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.more_time_rounded,
                        title: 'إعدادات العمل الإضافي (Overtime)',
                        subtitle:
                            'اختر بين معاملات قانون العمل المصري أو إدخال معاملات مرنة مخصصة',
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 680;
                          final egyptOption = _OvertimeModeCard(
                            selected:
                                _selectedOvertimeMode == OvertimeMode.egyptianLaw,
                            title: 'قانون العمل المصري',
                            description:
                                '1.35 نهاري  •  1.70 ليلي  •  2.00 عطلات رسمية',
                            icon: Icons.balance_rounded,
                            onTap: () {
                              setState(() {
                                _selectedOvertimeMode =
                                    OvertimeMode.egyptianLaw;
                              });
                            },
                          );
                          final customOption = _OvertimeModeCard(
                            selected:
                                _selectedOvertimeMode == OvertimeMode.custom,
                            title: 'نظام مرن (معاملات مخصصة)',
                            description:
                                'تحديد معاملات احتساب الإضافي بحرية حسب لائحة الشركة',
                            icon: Icons.tune_rounded,
                            onTap: () {
                              setState(() {
                                _selectedOvertimeMode = OvertimeMode.custom;
                              });
                            },
                          );

                          if (isWide) {
                            return Row(
                              children: [
                                Expanded(child: egyptOption),
                                const SizedBox(width: 14),
                                Expanded(child: customOption),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              egyptOption,
                              const SizedBox(height: 12),
                              customOption,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_selectedOvertimeMode == OvertimeMode.egyptianLaw)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            children: const [
                              _RateBadge(label: 'إضافي نهاري', rate: '1.35x'),
                              _RateBadge(label: 'إضافي ليلي', rate: '1.70x'),
                              _RateBadge(
                                  label: 'إضافي عطلات وراحات', rate: '2.00x'),
                            ],
                          ),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 650;
                            final cols = isWide ? 3 : 1;
                            const gap = 14.0;
                            final itemW =
                                (constraints.maxWidth - gap * (cols - 1)) /
                                    cols;
                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                SizedBox(
                                  width: itemW,
                                  child: TextFormField(
                                    controller: _customDayOtCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.]'),
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'معامل الإضافي النهاري (مثل 1.5)',
                                      suffixText: 'x',
                                    ),
                                    validator: (v) => _validatePositiveDouble(
                                      v,
                                      'معامل النهاري',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: itemW,
                                  child: TextFormField(
                                    controller: _customNightOtCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.]'),
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'معامل الإضافي الليلي (مثل 1.75)',
                                      suffixText: 'x',
                                    ),
                                    validator: (v) => _validatePositiveDouble(
                                      v,
                                      'معامل الليلي',
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: itemW,
                                  child: TextFormField(
                                    controller: _customHolidayOtCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.]'),
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'معامل العطلات الرسمية (مثل 2.0)',
                                      suffixText: 'x',
                                    ),
                                    validator: (v) => _validatePositiveDouble(
                                      v,
                                      'معامل العطلات',
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // 4. لائحة شرائح التأخير المرنة
                _ErpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionHeader(
                        icon: Icons.timer_off_rounded,
                        title: 'لائحة شرائح التأخير المرنة',
                        subtitle:
                            'أضف أو احذف شرائح التأخير (من دقيقة X إلى دقيقة Y = خصم Z يوم)',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 720;
                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _tierFromCtrl,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'من دقيقة (X)',
                                        fillColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _tierToCtrl,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'إلى دقيقة (Y)',
                                        fillColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _tierDeductionCtrl,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'[0-9.]'),
                                        ),
                                      ],
                                      decoration: const InputDecoration(
                                        labelText: 'قيمة الخصم (Z يوم)',
                                        fillColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    onPressed: _addLatePenaltyTier,
                                    icon: const Icon(Icons.add_rounded, size: 19),
                                    label: const Text('إضافة شريحة'),
                                  ),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                TextField(
                                  controller: _tierFromCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'من دقيقة (X)',
                                    fillColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _tierToCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'إلى دقيقة (Y)',
                                    fillColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _tierDeductionCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'قيمة الخصم (Z يوم)',
                                    fillColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _addLatePenaltyTier,
                                    icon: const Icon(Icons.add_rounded, size: 19),
                                    label: const Text('إضافة شريحة تأخير'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (settings.latePenaltyTiers.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'لا توجد شرائح تأخير مضافة حالياً. أضف شريحة جديدة من الحقول أعلاه.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: settings.latePenaltyTiers.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final tier = settings.latePenaltyTiers[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: AppColors.accentBlueLight,
                                    child: Text(
                                      '${index + 1}',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.accentBlue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'من ${tier.fromMinute} إلى ${tier.toMinute} دقيقة تأخير',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.dangerBg,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'خصم ${tier.deductionDays} يوم',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: 'حذف الشريحة',
                                    onPressed: () =>
                                        widget.controller.removeLateTier(index),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // زر حفظ رئيسي في نهاية فورم القوانين
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saveAllSettings,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('حفظ واعتماد كافة القوانين واللوائح'),
                  ),
                ),

                const SizedBox(height: 22),

                // 5. النسخ الاحتياطي + نظام التراخيص
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 860;
                    final backupCard = _ErpCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.backup_rounded,
                            title: 'النسخ الاحتياطي والاسترجاع (JSON)',
                            subtitle:
                                'انسخ كود البيانات للاحتفاظ به أو استرجع نسخة سابقة',
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            height: 210,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.navy,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: SingleChildScrollView(
                              child: SelectableText(
                                backupJson,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Color(0xFFE2E8F0),
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _copyBackupJson,
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: const Text('نسخ احتياطي (نسخ الكود)'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openRestoreDialog,
                                icon: const Icon(
                                  Icons.settings_backup_restore_rounded,
                                  size: 18,
                                ),
                                label: const Text('استرجاع البيانات'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );

                    final licenseCard = _ErpCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: _SectionHeader(
                                  icon: Icons.verified_user_rounded,
                                  title: 'إدارة التراخيص (Pro License)',
                                  subtitle: 'تفعيل نسخة الشركات على هذا الجهاز',
                                ),
                              ),
                              if (settings.isProLicensed) const _ProStatusChip(),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.scaffoldBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.devices_rounded,
                                  color: AppColors.accentBlue,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'رقم تعريف الجهاز (Device ID)',
                                        style: GoogleFonts.cairo(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      SelectableText(
                                        settings.deviceId,
                                        style: GoogleFonts.cairo(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'نسخ رقم تعريف الجهاز',
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: settings.deviceId),
                                    );
                                    _showMessage('تم نسخ رقم تعريف الجهاز.');
                                  },
                                  icon: const Icon(
                                    Icons.content_copy_rounded,
                                    size: 19,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _serialCtrl,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              labelText: 'سيريال التفعيل',
                              hintText: 'PRO-2026-ENTERPRISE',
                              prefixIcon: Icon(Icons.vpn_key_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _activateLicense,
                                icon: const Icon(
                                  Icons.lock_open_rounded,
                                  size: 18,
                                ),
                                label: const Text('تفعيل النسخة الكاملة'),
                              ),
                              if (settings.isProLicensed)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await widget.controller.deactivateLicense();
                                    _serialCtrl.clear();
                                    _showMessage('تم إلغاء تفعيل الترخيص.');
                                  },
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 18,
                                    color: AppColors.danger,
                                  ),
                                  label: Text(
                                    'إلغاء التفعيل',
                                    style: GoogleFonts.cairo(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: settings.isProLicensed
                                  ? AppColors.successBg
                                  : AppColors.warningBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  settings.isProLicensed
                                      ? Icons.verified_rounded
                                      : Icons.info_rounded,
                                  color: settings.isProLicensed
                                      ? AppColors.success
                                      : AppColors.warning,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    settings.isProLicensed
                                        ? 'نسخة الشركات مفعلة بالكامل بالسيريال: ${settings.licenseSerial}'
                                        : 'للتجربة المؤقتة: أدخل أي سيريال يبدأ بـ PRO- مثل (PRO-2026) لتفعيل النسخة الكاملة.',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );

                    if (isWide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: backupCard),
                          const SizedBox(width: 16),
                          Expanded(child: licenseCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        backupCard,
                        const SizedBox(height: 16),
                        licenseCard,
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.accentBlueLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.accentBlue, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OvertimeModeCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  const _OvertimeModeCard({
    required this.selected,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accentBlueLight.withAlpha(90)
              : AppColors.scaffoldBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.accentBlue : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: selected ? AppColors.accentBlue : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: selected ? null : Border.all(color: AppColors.border),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  Text(
                    description,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.accentBlue : AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _RateBadge extends StatelessWidget {
  final String label;
  final String rate;

  const _RateBadge({
    required this.label,
    required this.rate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: GoogleFonts.cairo(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            rate,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.accentBlue,
            ),
          ),
        ],
      ),
    );
  }
}
