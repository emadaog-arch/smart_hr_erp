import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================================
// الألوان والثوابت البصرية للنظام (Smart HR ERP Theme)
// ============================================================================
const Color _kNavyColor = Color(0xFF0F172A);
const Color _kBlueColor = Color(0xFF1E40AF);
const Color _kBgColor = Color(0xFFF8FAFC);
const Color _kCardColor = Colors.white;
const Color _kBorderColor = Color(0xFFE2E8F0);
const Color _kMutedTextColor = Color(0xFF64748B);
const Color _kSuccessColor = Color(0xFF10B981);
const Color _kWarningColor = Color(0xFFF59E0B);
const Color _kDangerColor = Color(0xFFEF4444);

// مفاتيح التخزين المحلي في SharedPreferences
const String _kEmployeesKey = 'hr_employees_list';
const String _kShiftsKey = 'hr_shifts_list';
const String _kEmployeeShiftsMapKey = 'hr_employee_shifts_map';
const String _kAttendanceLogsKey = 'hr_attendance_logs';

// ============================================================================
// نماذج البيانات (Models)
// ============================================================================
class EmployeeItem {
  final String id;
  final String name;
  final String department;
  final String jobTitle;
  String? shiftId;
  final Map<String, dynamic> rawData;

  EmployeeItem({
    required this.id,
    required this.name,
    required this.department,
    required this.jobTitle,
    this.shiftId,
    required this.rawData,
  });

  factory EmployeeItem.fromJson(Map<String, dynamic> json, int fallbackIndex) {
    final id = (json['id'] ??
            json['empId'] ??
            json['employeeId'] ??
            json['code'] ??
            'EMP-${fallbackIndex + 1}')
        .toString();
    final name = (json['name'] ??
            json['fullName'] ??
            json['employeeName'] ??
            json['arabicName'] ??
            'موظف ${fallbackIndex + 1}')
        .toString();
    final department =
        (json['department'] ?? json['dept'] ?? json['section'] ?? '').toString();
    final jobTitle =
        (json['jobTitle'] ?? json['position'] ?? json['role'] ?? '').toString();
    final shiftId = json['shiftId']?.toString();

    return EmployeeItem(
      id: id,
      name: name,
      department: department,
      jobTitle: jobTitle,
      shiftId: (shiftId != null && shiftId.isNotEmpty) ? shiftId : null,
      rawData: Map<String, dynamic>.from(json),
    );
  }

  Map<String, dynamic> toJsonWithShift() {
    final updated = Map<String, dynamic>.from(rawData);
    updated['shiftId'] = shiftId;
    return updated;
  }
}

class WorkShift {
  final String id;
  final String name;
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int graceMinutes;
  final List<int> weeklyOffDays; // 1=Mon .. 5=Fri, 6=Sat, 7=Sun

  WorkShift({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.graceMinutes,
    required this.weeklyOffDays,
  });

  factory WorkShift.fromJson(Map<String, dynamic> json) {
    final offRaw = json['weeklyOffDays'];
    List<int> offDays = [5, 6];
    if (offRaw is List) {
      offDays = offRaw
          .map((e) => int.tryParse(e.toString()) ?? -1)
          .where((e) => e >= 1 && e <= 7)
          .toList();
    }
    return WorkShift(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'وردية').toString(),
      startTime: (json['startTime'] ?? '09:00').toString(),
      endTime: (json['endTime'] ?? '17:00').toString(),
      graceMinutes: int.tryParse((json['graceMinutes'] ?? 15).toString()) ?? 15,
      weeklyOffDays: offDays,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'startTime': startTime,
      'endTime': endTime,
      'graceMinutes': graceMinutes,
      'weeklyOffDays': weeklyOffDays,
    };
  }

  double get scheduledHours {
    final startParts = startTime.split(':');
    final endParts = endTime.split(':');
    if (startParts.length < 2 || endParts.length < 2) return 8.0;
    final startMin =
        (int.tryParse(startParts[0]) ?? 9) * 60 + (int.tryParse(startParts[1]) ?? 0);
    var endMin =
        (int.tryParse(endParts[0]) ?? 17) * 60 + (int.tryParse(endParts[1]) ?? 0);
    if (endMin <= startMin) {
      endMin += 24 * 60;
    }
    return (endMin - startMin) / 60.0;
  }

  bool get isOvernight {
    final startParts = startTime.split(':');
    final endParts = endTime.split(':');
    if (startParts.length < 2 || endParts.length < 2) return false;
    final startMin =
        (int.tryParse(startParts[0]) ?? 9) * 60 + (int.tryParse(startParts[1]) ?? 0);
    final endMin =
        (int.tryParse(endParts[0]) ?? 17) * 60 + (int.tryParse(endParts[1]) ?? 0);
    return endMin <= startMin;
  }
}

class DelayTier {
  final int minMinutes;
  final int? maxMinutes; // null تعني مفتوح (أكثر من)
  final double deductionDays;
  final String label;

  DelayTier({
    required this.minMinutes,
    this.maxMinutes,
    required this.deductionDays,
    required this.label,
  });

  factory DelayTier.fromJson(Map<String, dynamic> json) {
    final minVal = int.tryParse(
          (json['minMinutes'] ?? json['from'] ?? json['min'] ?? 0).toString(),
        ) ??
        0;
    final maxRaw = json['maxMinutes'] ?? json['to'] ?? json['max'];
    final maxVal = maxRaw != null ? int.tryParse(maxRaw.toString()) : null;
    final dedVal = double.tryParse(
          (json['deductionDays'] ??
                  json['days'] ??
                  json['penaltyDays'] ??
                  json['deduction'] ??
                  0)
              .toString(),
        ) ??
        0.0;
    final customLabel = json['label']?.toString();
    final generatedLabel = maxVal == null
        ? 'أكثر من $minVal دقيقة'
                : 'من $minVal إلى $maxVal دقيقة';


    return DelayTier(
      minMinutes: minVal,
      maxMinutes: maxVal,
      deductionDays: dedVal,
      label: (customLabel != null && customLabel.isNotEmpty)
          ? customLabel
          : generatedLabel,
    );
  }
}

class HrRulesConfig {
  final List<DelayTier> delayTiers;
  final double dayOvertimeMultiplier;
  final double nightOvertimeMultiplier;
  final double holidayOvertimeMultiplier;
  final int nightStartHour;
  final int nightEndHour;
  final bool loadedFromPrefs;

  HrRulesConfig({
    required this.delayTiers,
    required this.dayOvertimeMultiplier,
    required this.nightOvertimeMultiplier,
    required this.holidayOvertimeMultiplier,
    required this.nightStartHour,
    required this.nightEndHour,
    required this.loadedFromPrefs,
  });

  factory HrRulesConfig.defaults() {
    return HrRulesConfig(
      delayTiers: [
        DelayTier(
          minMinutes: 1,
          maxMinutes: 15,
          deductionDays: 0.0,
          label: '1 - 15 دقيقة (تنبيه بدون خصم)',
        ),
        DelayTier(
          minMinutes: 16,
          maxMinutes: 30,
          deductionDays: 0.25,
          label: '16 - 30 دقيقة (ربع يوم)',
        ),
        DelayTier(
          minMinutes: 31,
          maxMinutes: 60,
          deductionDays: 0.50,
          label: '31 - 60 دقيقة (نصف يوم)',
        ),
        DelayTier(
          minMinutes: 61,
          maxMinutes: 120,
          deductionDays: 1.0,
          label: '61 - 120 دقيقة (يوم كامل)',
        ),
        DelayTier(
          minMinutes: 121,
          maxMinutes: null,
          deductionDays: 2.0,
          label: 'أكثر من 120 دقيقة (يومان)',
        ),
      ],
      dayOvertimeMultiplier: 1.35,
      nightOvertimeMultiplier: 1.70,
      holidayOvertimeMultiplier: 2.00,
      nightStartHour: 20,
      nightEndHour: 6,
      loadedFromPrefs: false,
    );
  }
}

class AttendanceLogEntry {
  final String id;
  final String employeeId;
  final String employeeName;
  final String month; // yyyy-MM
  final String date; // yyyy-MM-dd
  final String shiftId;
  final String shiftName;
  final String checkIn; // HH:mm
  final String checkOut; // HH:mm
  final bool isHoliday;
  final double actualHours;
  final int rawLateMinutes;
  final int lateMinutes;
  final int graceMinutes;
  final double penaltyDays;
  final String appliedTierLabel;
  final double overtimeHours;
  final String overtimeType; // نهاري / ليلي / عطلة / مختلط / لا يوجد
  final double overtimeMultiplier;
  final double overtimeDayHours;
  final double overtimeNightHours;
  final double overtimeHolidayHours;
  final double equivalentOvertimeHours;
  final String source; // manual / csv
  final String notes;
  final String updatedAt;

  AttendanceLogEntry({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.month,
    required this.date,
    required this.shiftId,
    required this.shiftName,
    required this.checkIn,
    required this.checkOut,
    required this.isHoliday,
    required this.actualHours,
    required this.rawLateMinutes,
    required this.lateMinutes,
    required this.graceMinutes,
    required this.penaltyDays,
    required this.appliedTierLabel,
    required this.overtimeHours,
    required this.overtimeType,
    required this.overtimeMultiplier,
    required this.overtimeDayHours,
    required this.overtimeNightHours,
    required this.overtimeHolidayHours,
    required this.equivalentOvertimeHours,
    required this.source,
    required this.notes,
    required this.updatedAt,
  });

  factory AttendanceLogEntry.fromJson(Map<String, dynamic> json) {
    return AttendanceLogEntry(
      id: (json['id'] ?? '').toString(),
      employeeId: (json['employeeId'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? '').toString(),
      month: (json['month'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      shiftId: (json['shiftId'] ?? '').toString(),
      shiftName: (json['shiftName'] ?? '').toString(),
      checkIn: (json['checkIn'] ?? '09:00').toString(),
      checkOut: (json['checkOut'] ?? '17:00').toString(),
      isHoliday: json['isHoliday'] == true,
      actualHours: double.tryParse((json['actualHours'] ?? 0).toString()) ?? 0.0,
      rawLateMinutes: int.tryParse((json['rawLateMinutes'] ?? 0).toString()) ?? 0,
      lateMinutes: int.tryParse((json['lateMinutes'] ?? 0).toString()) ?? 0,
      graceMinutes: int.tryParse((json['graceMinutes'] ?? 0).toString()) ?? 0,
      penaltyDays: double.tryParse((json['penaltyDays'] ?? 0).toString()) ?? 0.0,
      appliedTierLabel: (json['appliedTierLabel'] ?? 'لا يوجد').toString(),
      overtimeHours:
          double.tryParse((json['overtimeHours'] ?? 0).toString()) ?? 0.0,
      overtimeType: (json['overtimeType'] ?? 'لا يوجد').toString(),
      overtimeMultiplier:
          double.tryParse((json['overtimeMultiplier'] ?? 1.0).toString()) ?? 1.0,
      overtimeDayHours:
          double.tryParse((json['overtimeDayHours'] ?? 0).toString()) ?? 0.0,
      overtimeNightHours:
          double.tryParse((json['overtimeNightHours'] ?? 0).toString()) ?? 0.0,
      overtimeHolidayHours:
          double.tryParse((json['overtimeHolidayHours'] ?? 0).toString()) ?? 0.0,
      equivalentOvertimeHours:
          double.tryParse((json['equivalentOvertimeHours'] ?? 0).toString()) ??
              0.0,
      source: (json['source'] ?? 'manual').toString(),
      notes: (json['notes'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'month': month,
      'date': date,
      'shiftId': shiftId,
      'shiftName': shiftName,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'isHoliday': isHoliday,
      'actualHours': double.parse(actualHours.toStringAsFixed(2)),
      'rawLateMinutes': rawLateMinutes,
      'lateMinutes': lateMinutes,
      'graceMinutes': graceMinutes,
      'penaltyDays': penaltyDays,
      'appliedTierLabel': appliedTierLabel,
      'overtimeHours': double.parse(overtimeHours.toStringAsFixed(2)),
      'overtimeType': overtimeType,
      'overtimeMultiplier': double.parse(overtimeMultiplier.toStringAsFixed(2)),
      'overtimeDayHours': double.parse(overtimeDayHours.toStringAsFixed(2)),
      'overtimeNightHours': double.parse(overtimeNightHours.toStringAsFixed(2)),
      'overtimeHolidayHours':
          double.parse(overtimeHolidayHours.toStringAsFixed(2)),
      'equivalentOvertimeHours':
          double.parse(equivalentOvertimeHours.toStringAsFixed(2)),
      'source': source,
      'notes': notes,
      'updatedAt': updatedAt,
    };
  }
}

class _CsvPreviewRow {
  final int lineNumber;
  final String rawLine;
  final AttendanceLogEntry? entry;
  final String? error;

  _CsvPreviewRow({
    required this.lineNumber,
    required this.rawLine,
    this.entry,
    this.error,
  });

  bool get isValid => entry != null && error == null;
}

// ============================================================================
// الشاشة الرئيسية: AttendanceScreen
// ============================================================================
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  List<EmployeeItem> _employees = [];
  List<WorkShift> _shifts = [];
  List<AttendanceLogEntry> _logs = [];
  HrRulesConfig _rules = HrRulesConfig.defaults();

  // فلاتر تبويب الورديات
  String _employeeSearchQuery = '';

  // فلاتر تبويب البصمة والحضور
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String? _filterEmployeeId; // null تعني الكل

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ==========================================================================
  // تحميل وحفظ البيانات من SharedPreferences
  // ==========================================================================
  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();

    // 1. تحميل الورديات أو تهيئة ورديات افتراضية إذا لم توجد
    final shiftsJson = prefs.getString(_kShiftsKey);
    List<WorkShift> loadedShifts = [];
    if (shiftsJson != null && shiftsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(shiftsJson);
        if (decoded is List) {
          loadedShifts = decoded
              .whereType<Map>()
              .map((m) => WorkShift.fromJson(Map<String, dynamic>.from(m)))
              .toList();
        }
      } catch (_) {}
    }
    if (loadedShifts.isEmpty) {
      loadedShifts = [
        WorkShift(
          id: 'shift_morning',
          name: 'الوردية الصباحية',
          startTime: '09:00',
          endTime: '17:00',
          graceMinutes: 15,
          weeklyOffDays: [5, 6],
        ),
        WorkShift(
          id: 'shift_evening',
          name: 'الوردية المسائية',
          startTime: '16:00',
          endTime: '00:00',
          graceMinutes: 15,
          weeklyOffDays: [5],
        ),
        WorkShift(
          id: 'shift_night',
          name: 'الوردية الليلية',
          startTime: '22:00',
          endTime: '06:00',
          graceMinutes: 10,
          weeklyOffDays: [5],
        ),
      ];
      await prefs.setString(
        _kShiftsKey,
        jsonEncode(loadedShifts.map((s) => s.toJson()).toList()),
      );
    }

    // 2. تحميل خريطة ربط الموظفين بالورديات (احتياطي بجانب hr_employees_list)
    Map<String, String> empShiftMap = {};
    final mapJson = prefs.getString(_kEmployeeShiftsMapKey);
    if (mapJson != null && mapJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(mapJson);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (v != null) empShiftMap[k.toString()] = v.toString();
          });
        }
      } catch (_) {}
    }

    // 3. تحميل قائمة الموظفين من hr_employees_list
    List<EmployeeItem> loadedEmployees = [];
    final empJson = prefs.getString(_kEmployeesKey);
    if (empJson != null && empJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(empJson);
        if (decoded is List) {
          for (var i = 0; i < decoded.length; i++) {
            final item = decoded[i];
            if (item is Map) {
              final emp = EmployeeItem.fromJson(
                Map<String, dynamic>.from(item),
                i,
              );
              emp.shiftId ??= empShiftMap[emp.id] ?? loadedShifts.first.id;
              loadedEmployees.add(emp);
            }
          }
        }
      } catch (_) {}
    }

    // 4. تحميل القوانين وشرائح التأخير ومعاملات الإضافي من SharedPreferences
    final loadedRules = _parseRulesFromPrefs(prefs);

    // 5. تحميل سجلات الحضور المحفوظة في hr_attendance_logs
    List<AttendanceLogEntry> loadedLogs = [];
    final logsJson = prefs.getString(_kAttendanceLogsKey);
    if (logsJson != null && logsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(logsJson);
        if (decoded is List) {
          loadedLogs = decoded
              .whereType<Map>()
              .map(
                (m) => AttendanceLogEntry.fromJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .toList();
          loadedLogs.sort((a, b) => b.date.compareTo(a.date));
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _shifts = loadedShifts;
      _employees = loadedEmployees;
      _rules = loadedRules;
      _logs = loadedLogs;
      _isLoading = false;
    });
  }

  HrRulesConfig _parseRulesFromPrefs(SharedPreferences prefs) {
    final defaults = HrRulesConfig.defaults();
    List<DelayTier>? parsedTiers;
    double? dayRate;
    double? nightRate;
    double? holidayRate;
    int? nightStart;
    int? nightEnd;
    bool foundAny = false;

    // البحث في عدة مفاتيح محتملة تستخدمها شاشات الإعدادات والقوانين في النظام
    const settingsCandidateKeys = [
      'hr_settings',
      'hr_rules_settings',
      'hr_laws_settings',
      'hr_policies',
      'hr_payroll_settings',
      'hr_attendance_rules',
      'hr_config',
    ];

    for (final key in settingsCandidateKeys) {
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          foundAny = true;
          final map = Map<String, dynamic>.from(decoded);

          // معاملات الإضافي
          dayRate ??= _tryDouble(
            map['dayOvertimeMultiplier'] ??
                map['overtimeDayRate'] ??
                map['dayOvertimeRate'] ??
                map['overtimeDay'] ??
                (map['overtime'] is Map
                    ? map['overtime']['day'] ?? map['overtime']['dayMultiplier']
                    : null),
          );
          nightRate ??= _tryDouble(
            map['nightOvertimeMultiplier'] ??
                map['overtimeNightRate'] ??
                map['nightOvertimeRate'] ??
                map['overtimeNight'] ??
                (map['overtime'] is Map
                    ? map['overtime']['night'] ??
                        map['overtime']['nightMultiplier']
                    : null),
          );
          holidayRate ??= _tryDouble(
            map['holidayOvertimeMultiplier'] ??
                map['overtimeHolidayRate'] ??
                map['holidayOvertimeRate'] ??
                map['overtimeHoliday'] ??
                (map['overtime'] is Map
                    ? map['overtime']['holiday'] ??
                        map['overtime']['holidayMultiplier']
                    : null),
          );
          nightStart ??= _tryInt(map['nightStartHour']);
          nightEnd ??= _tryInt(map['nightEndHour']);

          // شرائح التأخير
          final rawTiers = map['delayTiers'] ??
              map['lateTiers'] ??
              map['delayRules'] ??
              map['latePenalties'] ??
              map['penalties'];
          if (rawTiers is List && rawTiers.isNotEmpty) {
            parsedTiers = rawTiers
                .whereType<Map>()
                .map((m) => DelayTier.fromJson(Map<String, dynamic>.from(m)))
                .toList();
          }
        }
      } catch (_) {}
    }

    // البحث في مفاتيح مستقلة لشرائح التأخير إن وجدت
    const tiersCandidateKeys = [
      'hr_delay_tiers',
      'hr_late_tiers',
      'hr_delay_rules',
      'hr_penalties',
    ];
    for (final key in tiersCandidateKeys) {
      if (parsedTiers != null && parsedTiers.isNotEmpty) break;
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List && decoded.isNotEmpty) {
          foundAny = true;
          parsedTiers = decoded
              .whereType<Map>()
              .map((m) => DelayTier.fromJson(Map<String, dynamic>.from(m)))
              .toList();
        }
      } catch (_) {}
    }

    // البحث في مفاتيح مستقلة لمعاملات الإضافي
    dayRate ??= prefs.getDouble('hr_overtime_day') ??
        prefs.getDouble('overtime_day_multiplier');
    nightRate ??= prefs.getDouble('hr_overtime_night') ??
        prefs.getDouble('overtime_night_multiplier');
    holidayRate ??= prefs.getDouble('hr_overtime_holiday') ??
        prefs.getDouble('overtime_holiday_multiplier');

    if (dayRate != null || nightRate != null || holidayRate != null) {
      foundAny = true;
    }

    if (parsedTiers != null) {
      parsedTiers.sort((a, b) => a.minMinutes.compareTo(b.minMinutes));
    }

    return HrRulesConfig(
      delayTiers:
          (parsedTiers != null && parsedTiers.isNotEmpty) ? parsedTiers : defaults.delayTiers,
      dayOvertimeMultiplier: dayRate ?? defaults.dayOvertimeMultiplier,
      nightOvertimeMultiplier: nightRate ?? defaults.nightOvertimeMultiplier,
      holidayOvertimeMultiplier:
          holidayRate ?? defaults.holidayOvertimeMultiplier,
      nightStartHour: nightStart ?? defaults.nightStartHour,
      nightEndHour: nightEnd ?? defaults.nightEndHour,
      loadedFromPrefs: foundAny,
    );
  }

  double? _tryDouble(dynamic v) =>
      v == null ? null : double.tryParse(v.toString());

  int? _tryInt(dynamic v) => v == null ? null : int.tryParse(v.toString());

  Future<void> _saveShifts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kShiftsKey,
      jsonEncode(_shifts.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _saveEmployeesShiftAssignment() async {
    final prefs = await SharedPreferences.getInstance();
    // تحديث hr_employees_list مع الحفاظ على كافة حقول الموظفين الأصلية
    if (_employees.isNotEmpty) {
      await prefs.setString(
        _kEmployeesKey,
        jsonEncode(_employees.map((e) => e.toJsonWithShift()).toList()),
      );
    }
    final map = <String, String>{};
    for (final emp in _employees) {
      if (emp.shiftId != null) {
        map[emp.id] = emp.shiftId!;
      }
    }
    await prefs.setString(_kEmployeeShiftsMapKey, jsonEncode(map));
  }

  Future<void> _saveAttendanceLogs() async {
    final prefs = await SharedPreferences.getInstance();
    _logs.sort((a, b) => b.date.compareTo(a.date));
    await prefs.setString(
      _kAttendanceLogsKey,
      jsonEncode(_logs.map((l) => l.toJson()).toList()),
    );
  }

  // دالة مساعدة لإضافة موظفين تجريبيين إذا كانت القائمة فارغة أثناء الاختبار
  Future<void> _seedSampleEmployees() async {
    final defaultShiftId =
        _shifts.isNotEmpty ? _shifts.first.id : 'shift_morning';
    final samples = [
      {
        'id': '101',
        'name': 'أحمد محمد علي',
        'department': 'تقنية المعلومات',
        'jobTitle': 'مطور برمجيات',
        'basicSalary': 12000,
        'shiftId': defaultShiftId,
      },
      {
        'id': '102',
        'name': 'سارة محمود حسن',
        'department': 'الموارد البشرية',
        'jobTitle': 'أخصائي موارد بشرية',
        'basicSalary': 9500,
        'shiftId': defaultShiftId,
      },
      {
        'id': '103',
        'name': 'خالد إبراهيم السيد',
        'department': 'المالية والحسابات',
        'jobTitle': 'محاسب مالي',
        'basicSalary': 11000,
        'shiftId': _shifts.length > 1 ? _shifts[1].id : defaultShiftId,
      },
    ];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEmployeesKey, jsonEncode(samples));
    await _loadAllData();
    _showSnack('تم إضافة موظفين تجريبيين في hr_employees_list بنجاح',
        isSuccess: true);
  }

  // ==========================================================================
  // محرك حساب الحضور والتأخير والإضافي (Calculation Engine)
  // ==========================================================================
  WorkShift _getShiftForEmployee(EmployeeItem emp) {
    if (emp.shiftId != null) {
      final found = _shifts.where((s) => s.id == emp.shiftId);
      if (found.isNotEmpty) return found.first;
    }
    return _shifts.first;
  }

  DateTime _combineDateAndTime(DateTime baseDate, String hhmm) {
    final parts = hhmm.trim().split(':');
    final h = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 0) : 0;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
  }

  AttendanceLogEntry _calculateAttendanceLog({
    required EmployeeItem employee,
    required WorkShift shift,
    required DateTime date,
    required String checkIn,
    required String checkOut,
    required bool isHoliday,
    required String source,
    String notes = '',
  }) {
    final dateStr = intl.DateFormat('yyyy-MM-dd').format(date);
    final monthStr = intl.DateFormat('yyyy-MM').format(date);

    final checkInDt = _combineDateAndTime(date, checkIn);
    var checkOutDt = _combineDateAndTime(date, checkOut);
    if (!checkOutDt.isAfter(checkInDt)) {
      checkOutDt = checkOutDt.add(const Duration(days: 1));
    }

    final actualMinutes = checkOutDt.difference(checkInDt).inMinutes;
    final actualHours = actualMinutes / 60.0;

    final shiftStartDt = _combineDateAndTime(date, shift.startTime);
    var shiftEndDt = _combineDateAndTime(date, shift.endTime);
    if (!shiftEndDt.isAfter(shiftStartDt)) {
      shiftEndDt = shiftEndDt.add(const Duration(days: 1));
    }

    int rawLateMinutes = 0;
    int effectiveLateMinutes = 0;
    double penaltyDays = 0.0;
    String appliedTierLabel = 'التزام بالموعد';

    double overtimeDayHours = 0.0;
    double overtimeNightHours = 0.0;
    double overtimeHolidayHours = 0.0;
    double overtimeHours = 0.0;
    double equivalentOvertimeHours = 0.0;
    double overtimeMultiplier = 1.0;
    String overtimeType = 'لا يوجد';

    if (isHoliday) {
      // يوم عطلة رسمية أو إجازة أسبوعية: كامل ساعات الحضور تحسب كإضافي عطلة
      rawLateMinutes = 0;
      effectiveLateMinutes = 0;
      penaltyDays = 0.0;
      appliedTierLabel = 'يوم عطلة (لا يطبق تأخير)';

      overtimeHolidayHours = actualHours;
      overtimeHours = actualHours;
      overtimeMultiplier = _rules.holidayOvertimeMultiplier;
      equivalentOvertimeHours = actualHours * overtimeMultiplier;
      overtimeType = actualHours > 0 ? 'عطلة' : 'لا يوجد';
    } else {
      // 1. حساب دقائق التأخير وتطبيق شريحة الخصم
      if (checkInDt.isAfter(shiftStartDt)) {
        rawLateMinutes = checkInDt.difference(shiftStartDt).inMinutes;
      }

      if (rawLateMinutes == 0) {
        effectiveLateMinutes = 0;
        penaltyDays = 0.0;
        appliedTierLabel = 'حضور في الموعد';
      } else if (rawLateMinutes <= shift.graceMinutes) {
        effectiveLateMinutes = 0;
        penaltyDays = 0.0;
        appliedTierLabel = 'ضمن فترة السماح (${shift.graceMinutes} د)';
      } else {
        effectiveLateMinutes = rawLateMinutes;
        DelayTier? matchedTier;
        for (final tier in _rules.delayTiers) {
          final inMin = rawLateMinutes >= tier.minMinutes;
          final inMax =
              tier.maxMinutes == null || rawLateMinutes <= tier.maxMinutes!;
          if (inMin && inMax) {
            matchedTier = tier;
            break;
          }
        }
        // إذا تخطى كل الشرائح المعرفة يتم تطبيق أعلى شريحة
        matchedTier ??=
            _rules.delayTiers.isNotEmpty ? _rules.delayTiers.last : null;

        if (matchedTier != null) {
          penaltyDays = matchedTier.deductionDays;
          appliedTierLabel = matchedTier.label;
        }
      }

      // 2. حساب ساعات العمل الإضافي وتصنيفها (نهاري / ليلي)
      final postShiftMinutes = checkOutDt.isAfter(shiftEndDt)
          ? checkOutDt.difference(shiftEndDt).inMinutes
          : 0;

      int overtimeMinutes = 0;
      if (postShiftMinutes > 0) {
        if (rawLateMinutes <= shift.graceMinutes) {
          // إذا لم يخصم منه تأخير لأنه ضمن فترة السماح، يُخصم التأخير البسيط من صافي الإضافي
          overtimeMinutes = math.max(0, postShiftMinutes - rawLateMinutes);
        } else {
          // تم محاسبته بالفعل عبر شريحة خصم التأخير
          overtimeMinutes = postShiftMinutes;
        }
      }

      if (overtimeMinutes > 0) {
        final otStartDt = checkOutDt.subtract(Duration(minutes: overtimeMinutes));
        int dayMin = 0;
        int nightMin = 0;

        for (int i = 0; i < overtimeMinutes; i++) {
          final cursor = otStartDt.add(Duration(minutes: i));
          final h = cursor.hour;
          final isNight = _rules.nightStartHour > _rules.nightEndHour
              ? (h >= _rules.nightStartHour || h < _rules.nightEndHour)
              : (h >= _rules.nightStartHour && h < _rules.nightEndHour);
          if (isNight) {
            nightMin++;
          } else {
            dayMin++;
          }
        }

        overtimeDayHours = dayMin / 60.0;
        overtimeNightHours = nightMin / 60.0;
        overtimeHours = overtimeMinutes / 60.0;

        equivalentOvertimeHours =
            (overtimeDayHours * _rules.dayOvertimeMultiplier) +
                (overtimeNightHours * _rules.nightOvertimeMultiplier);

        overtimeMultiplier = equivalentOvertimeHours / overtimeHours;

        if (dayMin > 0 && nightMin > 0) {
          overtimeType = 'مختلط (نهاري/ليلي)';
        } else if (nightMin > 0) {
          overtimeType = 'ليلي';
        } else {
          overtimeType = 'نهاري';
        }
      }
    }

    return AttendanceLogEntry(
      id: '${employee.id}_$dateStr',
      employeeId: employee.id,
      employeeName: employee.name,
      month: monthStr,
      date: dateStr,
      shiftId: shift.id,
      shiftName: shift.name,
      checkIn: checkIn,
      checkOut: checkOut,
      isHoliday: isHoliday,
      actualHours: actualHours,
      rawLateMinutes: rawLateMinutes,
      lateMinutes: effectiveLateMinutes,
      graceMinutes: shift.graceMinutes,
      penaltyDays: penaltyDays,
      appliedTierLabel: appliedTierLabel,
      overtimeHours: overtimeHours,
      overtimeType: overtimeType,
      overtimeMultiplier: overtimeMultiplier,
      overtimeDayHours: overtimeDayHours,
      overtimeNightHours: overtimeNightHours,
      overtimeHolidayHours: overtimeHolidayHours,
      equivalentOvertimeHours: equivalentOvertimeHours,
      source: source,
      notes: notes,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  void _upsertAttendanceLog(AttendanceLogEntry newEntry) {
    final idx = _logs.indexWhere(
      (l) => l.employeeId == newEntry.employeeId && l.date == newEntry.date,
    );
    if (idx >= 0) {
      _logs[idx] = newEntry;
    } else {
      _logs.add(newEntry);
    }
  }

  // ==========================================================================
  // أدوات التنسيق والوقت بالعربية
  // ==========================================================================
  String _formatTimeArabic(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return hhmm;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final period = h >= 12 ? 'م' : 'ص';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  String _formatMonthArabic(DateTime date) {
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String _weekdayArabic(int weekday) {
    const names = {
      1: 'الإثنين',
      2: 'الثلاثاء',
      3: 'الأربعاء',
      4: 'الخميس',
      5: 'الجمعة',
      6: 'السبت',
      7: 'الأحد',
    };
    return names[weekday] ?? '';
  }

  void _showSnack(String msg, {bool isSuccess = false, bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError
            ? _kDangerColor
            : (isSuccess ? _kSuccessColor : _kNavyColor),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ==========================================================================
  // بناء الواجهة الرئيسية (Build)
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBgColor,
        appBar: AppBar(
          backgroundColor: _kNavyColor,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الحضور والانصراف والورديات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Smart HR ERP • إدارة البصمة واحتساب التأخير والإضافي',
                style: TextStyle(fontSize: 11, color: Color(0xFFCBD5E1)),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'عرض لائحة التأخير ومعاملات الإضافي المحملة',
              onPressed: _showRulesDialog,
              icon: const Icon(Icons.gavel_rounded),
            ),
            IconButton(
              tooltip: 'تحديث البيانات',
              onPressed: _loadAllData,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFF60A5FA),
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: const Color(0xFF94A3B8),
            labelStyle:
                const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: const [
              Tab(
                icon: Icon(Icons.schedule_rounded),
                text: 'إدارة الورديات',
              ),
              Tab(
                icon: Icon(Icons.fingerprint_rounded),
                text: 'تسجيل وتفريغ البصمة',
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _kBlueColor),
              )
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildShiftsTab(),
                  _buildAttendanceLogsTab(),
                ],
              ),
      ),
    );
  }

  // ==========================================================================
  // نافذة عرض القوانين المحملة من SharedPreferences
  // ==========================================================================
  void _showRulesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _kCardColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kBlueColor.withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.gavel_rounded, color: _kBlueColor),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'اللائحة والقوانين المطبقة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _kNavyColor,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _rules.loadedFromPrefs
                        ? _kSuccessColor.withAlpha(20)
                        : _kWarningColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _rules.loadedFromPrefs
                          ? _kSuccessColor.withAlpha(80)
                          : _kWarningColor.withAlpha(80),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _rules.loadedFromPrefs
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        size: 18,
                        color: _rules.loadedFromPrefs
                            ? _kSuccessColor
                            : _kWarningColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _rules.loadedFromPrefs
                              ? 'تم تحميل الإعدادات واللائحة من SharedPreferences.'
                              : 'لم يتم العثور على إعدادات مخصصة، يتم تطبيق اللائحة القياسية الافتراضية.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _kNavyColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'معاملات العمل الإضافي:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _kNavyColor,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                _ruleRow(
                  'الإضافي النهاري (${_rules.nightEndHour}:00 - ${_rules.nightStartHour}:00)',
                  '× ${_rules.dayOvertimeMultiplier}',
                ),
                _ruleRow(
                  'الإضافي الليلي (${_rules.nightStartHour}:00 - ${_rules.nightEndHour}:00)',
                  '× ${_rules.nightOvertimeMultiplier}',
                ),
                _ruleRow(
                  'إضافي العطلات الرسمية والأسبوعية',
                  '× ${_rules.holidayOvertimeMultiplier}',
                ),
                const Divider(height: 22),
                const Text(
                  'شرائح خصم التأخير (بعد فترة السماح):',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _kNavyColor,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                ..._rules.delayTiers.map(
                  (t) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            t.label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _kMutedTextColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _kDangerColor.withAlpha(20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'خصم ${t.deductionDays} يوم',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _kDangerColor,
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق', style: TextStyle(color: _kBlueColor)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ruleRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: _kMutedTextColor),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _kBlueColor,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // التبويب الأول: إدارة الورديات (Shifts Tab)
  // ==========================================================================
  Widget _buildShiftsTab() {
    final filteredEmployees = _employees.where((e) {
      if (_employeeSearchQuery.trim().isEmpty) return true;
      final q = _employeeSearchQuery.trim().toLowerCase();
      return e.name.toLowerCase().contains(q) ||
          e.id.toLowerCase().contains(q) ||
          e.department.toLowerCase().contains(q) ||
          e.jobTitle.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // شريط ملخص سريع + زر إضافة وردية
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'الورديات المعرفة',
                value: '${_shifts.length}',
                icon: Icons.access_time_filled_rounded,
                color: _kBlueColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildKpiCard(
                title: 'إجمالي الموظفين',
                value: '${_employees.length}',
                icon: Icons.groups_rounded,
                color: _kNavyColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // رأس قسم الورديات
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'قائمة الورديات وجداول الدوام',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _kNavyColor,
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => _openShiftFormDialog(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kBlueColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('إضافة وردية'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // كروت الورديات
        ..._shifts.map((shift) => _buildShiftCard(shift)),

        const SizedBox(height: 22),

        // قسم ربط الموظفين بالورديات
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'تعيين وتعديل ورديات الموظفين',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _kNavyColor,
                ),
              ),
            ),
            if (_employees.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _openBulkAssignDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kBlueColor,
                  side: const BorderSide(color: _kBlueColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('تعيين جماعي'),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (_employees.isEmpty)
          _buildEmptyEmployeesBanner()
        else ...[
          // شريط البحث عن موظف
          TextField(
            decoration: InputDecoration(
              hintText: 'ابحث باسم الموظف أو الكود أو القسم...',
              hintStyle: const TextStyle(color: _kMutedTextColor, fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded, color: _kBlueColor),
              filled: true,
              fillColor: _kCardColor,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kBorderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kBorderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kBlueColor, width: 1.5),
              ),
            ),
            onChanged: (val) => setState(() => _employeeSearchQuery = val),
          ),
          const SizedBox(height: 12),

          if (filteredEmployees.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _kCardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _kBorderColor),
              ),
              child: const Center(
                child: Text(
                  'لا توجد نتائج مطابقة للبحث.',
                  style: TextStyle(color: _kMutedTextColor),
                ),
              ),
            )
          else
            ...filteredEmployees.map((emp) => _buildEmployeeShiftCard(emp)),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildShiftCard(WorkShift shift) {
    final assignedCount =
        _employees.where((e) => e.shiftId == shift.id).length;
    final offDaysText = shift.weeklyOffDays.isEmpty
        ? 'بدون عطلة أسبوعية'
        : shift.weeklyOffDays.map(_weekdayArabic).join('، ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorderColor),
        boxShadow: [
          BoxShadow(
            color: _kNavyColor.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: shift.isOvernight
                      ? _kNavyColor.withAlpha(20)
                      : _kBlueColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  shift.isOvernight
                      ? Icons.nights_stay_rounded
                      : Icons.wb_sunny_rounded,
                  color: shift.isOvernight ? _kNavyColor : _kBlueColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shift.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: _kNavyColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'من ${_formatTimeArabic(shift.startTime)} إلى ${_formatTimeArabic(shift.endTime)} (${shift.scheduledHours.toStringAsFixed(1)} ساعة)',
                      style: const TextStyle(
                        fontSize: 13,
                        color: _kBlueColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل الوردية',
                onPressed: () => _openShiftFormDialog(editingShift: shift),
                icon: const Icon(Icons.edit_outlined, color: _kBlueColor),
              ),
              IconButton(
                tooltip: 'حذف الوردية',
                onPressed: _shifts.length <= 1
                    ? null
                    : () => _deleteShift(shift),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: _shifts.length <= 1
                      ? _kMutedTextColor.withAlpha(100)
                      : _kDangerColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChipBadge(
                icon: Icons.timer_outlined,
                label: 'فترة السماح: ${shift.graceMinutes} دقيقة',
                color: _kWarningColor,
              ),
              _buildChipBadge(
                icon: Icons.people_outline_rounded,
                label: '$assignedCount موظف مرتبط',
                color: _kBlueColor,
              ),
              _buildChipBadge(
                icon: Icons.weekend_outlined,
                label: 'العطلة: $offDaysText',
                color: _kMutedTextColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeShiftCard(EmployeeItem emp) {
    final currentShiftId = _shifts.any((s) => s.id == emp.shiftId)
        ? emp.shiftId
        : (_shifts.isNotEmpty ? _shifts.first.id : null);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorderColor),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: _kBlueColor.withAlpha(22),
            child: Text(
              emp.name.isNotEmpty ? emp.name.substring(0, 1) : 'م',
              style: const TextStyle(
                color: _kBlueColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  emp.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _kNavyColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    'كود: ${emp.id}',
                    if (emp.department.isNotEmpty) emp.department,
                    if (emp.jobTitle.isNotEmpty) emp.jobTitle,
                  ].join(' • '),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _kMutedTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              value: currentShiftId,
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                filled: true,
                fillColor: _kBgColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _kBorderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _kBorderColor),
                ),
              ),
              style: const TextStyle(
                fontSize: 12.5,
                color: _kNavyColor,
                fontWeight: FontWeight.w600,
              ),
              items: _shifts
                  .map(
                    (s) => DropdownMenuItem<String>(
                      value: s.id,
                      child: Text(
                        s.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (newShiftId) async {
                if (newShiftId == null) return;
                setState(() {
                  emp.shiftId = newShiftId;
                });
                await _saveEmployeesShiftAssignment();
                final shiftName =
                    _shifts.firstWhere((s) => s.id == newShiftId).name;
                _showSnack(
                  'تم ربط ${emp.name} بـ "$shiftName"',
                  isSuccess: true,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyEmployeesBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorderColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.person_search_rounded,
            size: 48,
            color: _kMutedTextColor.withAlpha(140),
          ),
          const SizedBox(height: 10),
          const Text(
            'لا يوجد موظفون محفوظون في (hr_employees_list)',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14.5,
              color: _kNavyColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'قم بإضافة الموظفين من شاشة شؤون الموظفين أولاً، أو يمكنك إضافة بيانات تجريبية لاختبار الحضور والورديات الآن.',
            style: TextStyle(fontSize: 12.5, color: _kMutedTextColor),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _seedSampleEmployees,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlueColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.group_add_rounded, size: 18),
            label: const Text('إضافة موظفين تجريبيين للاختبار'),
          ),
        ],
      ),
    );
  }

  Future<void> _openShiftFormDialog({WorkShift? editingShift}) async {
    final nameController =
        TextEditingController(text: editingShift?.name ?? '');
    final graceController = TextEditingController(
      text: (editingShift?.graceMinutes ?? 15).toString(),
    );

    TimeOfDay parseTod(String hhmm, TimeOfDay fallback) {
      final parts = hhmm.split(':');
      if (parts.length < 2) return fallback;
      return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? fallback.hour,
        minute: int.tryParse(parts[1]) ?? fallback.minute,
      );
    }

    String todToHhmm(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    TimeOfDay startTod = editingShift != null
        ? parseTod(editingShift.startTime, const TimeOfDay(hour: 9, minute: 0))
        : const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTod = editingShift != null
        ? parseTod(editingShift.endTime, const TimeOfDay(hour: 17, minute: 0))
        : const TimeOfDay(hour: 17, minute: 0);

    final selectedOffDays = List<int>.from(
      editingShift?.weeklyOffDays ?? [5, 6],
    );

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: _kCardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              editingShift == null ? 'إضافة وردية جديدة' : 'تعديل الوردية',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: _kNavyColor,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'اسم الوردية (مثال: وردية صباحية)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: startTod,
                            );
                            if (picked != null) {
                              setDialogState(() => startTod = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'بداية الدوام',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _formatTimeArabic(todToHhmm(startTod)),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _kNavyColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: endTod,
                            );
                            if (picked != null) {
                              setDialogState(() => endTod = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'نهاية الدوام',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              _formatTimeArabic(todToHhmm(endTod)),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _kNavyColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: graceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'فترة السماح للتأخير (بالدقائق)',
                      suffixText: 'دقيقة',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'أيام العطلة الأسبوعية للوردية:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _kNavyColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [5, 6, 7, 1, 2, 3, 4].map((day) {
                      final isSelected = selectedOffDays.contains(day);
                      return FilterChip(
                        label: Text(
                          _weekdayArabic(day),
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected ? Colors.white : _kNavyColor,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: _kBlueColor,
                        checkmarkColor: Colors.white,
                        onSelected: (val) {
                          setDialogState(() {
                            if (val) {
                              selectedOffDays.add(day);
                            } else {
                              selectedOffDays.remove(day);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    _showSnack('يرجى إدخال اسم الوردية', isError: true);
                    return;
                  }
                  final grace = int.tryParse(graceController.text.trim()) ?? 15;
                  final newShift = WorkShift(
                    id: editingShift?.id ??
                        'shift_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    startTime: todToHhmm(startTod),
                    endTime: todToHhmm(endTod),
                    graceMinutes: math.max(0, grace),
                    weeklyOffDays: selectedOffDays,
                  );

                  setState(() {
                    if (editingShift != null) {
                      final idx = _shifts.indexWhere((s) => s.id == newShift.id);
                      if (idx >= 0) _shifts[idx] = newShift;
                    } else {
                      _shifts.add(newShift);
                    }
                  });
                  await _saveShifts();
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnack('تم حفظ الوردية بنجاح', isSuccess: true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlueColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('حفظ الوردية'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteShift(WorkShift shift) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد حذف الوردية'),
          content: Text(
            'هل تريد حذف "${shift.name}"؟ سيتم نقل الموظفين المرتبطين بها إلى الوردية الافتراضية.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kDangerColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirm != true) return;

    setState(() {
      _shifts.removeWhere((s) => s.id == shift.id);
      final fallbackId = _shifts.first.id;
      for (final emp in _employees) {
        if (emp.shiftId == shift.id) {
          emp.shiftId = fallbackId;
        }
      }
    });
    await _saveShifts();
    await _saveEmployeesShiftAssignment();
    _showSnack('تم حذف الوردية بنجاح');
  }

  Future<void> _openBulkAssignDialog() async {
    String selectedShiftId = _shifts.first.id;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text(
              'تعيين وردية لجميع الموظفين',
              style: TextStyle(fontWeight: FontWeight.bold, color: _kNavyColor),
            ),
            content: DropdownButtonFormField<String>(
              value: selectedShiftId,
              decoration: InputDecoration(
                labelText: 'اختر الوردية',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: _shifts
                  .map(
                    (s) => DropdownMenuItem(value: s.id, child: Text(s.name)),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setDialogState(() => selectedShiftId = val);
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () async {
                  setState(() {
                    for (final emp in _employees) {
                      emp.shiftId = selectedShiftId;
                    }
                  });
                  await _saveEmployeesShiftAssignment();
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnack('تم تحديث ورديات جميع الموظفين', isSuccess: true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlueColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('تطبيق على الكل'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // التبويب الثاني: تسجيل وتفريغ البصمة (Attendance Logs Tab)
  // ==========================================================================
  Widget _buildAttendanceLogsTab() {
    final monthKey = intl.DateFormat('yyyy-MM').format(_selectedMonth);
    final monthLogs = _logs.where((log) {
      final matchesMonth = log.month == monthKey;
      final matchesEmp =
          _filterEmployeeId == null || log.employeeId == _filterEmployeeId;
      return matchesMonth && matchesEmp;
    }).toList();

    final totalActualHours =
        monthLogs.fold<double>(0, (sum, l) => sum + l.actualHours);
    final totalPenaltyDays =
        monthLogs.fold<double>(0, (sum, l) => sum + l.penaltyDays);
    final totalOvertimeHours =
        monthLogs.fold<double>(0, (sum, l) => sum + l.overtimeHours);
    final totalEqOvertimeHours =
        monthLogs.fold<double>(0, (sum, l) => sum + l.equivalentOvertimeHours);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // أزرار الإجراءات: تسجيل يدوي + استيراد CSV
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _employees.isEmpty
                    ? () => _showSnack(
                          'يرجى وجود موظفين أولاً لتسجيل البصمة',
                          isError: true,
                        )
                    : _openManualLogDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlueColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add_alarm_rounded, size: 20),
                label: const Text(
                  'تسجيل بصمة يدوي',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _employees.isEmpty
                    ? () => _showSnack(
                          'يرجى وجود موظفين أولاً لاستيراد البصمة',
                          isError: true,
                        )
                    : _openCsvImportDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kNavyColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 20),
                label: const Text(
                  'استيراد شيت CSV',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // فلتر الشهر والموظف
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _kCardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorderColor),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _selectedMonth = DateTime(
                          _selectedMonth.year,
                          _selectedMonth.month - 1,
                        );
                      });
                    },
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: _kNavyColor,
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_month_rounded,
                        color: _kBlueColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatMonthArabic(_selectedMonth),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _kNavyColor,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _selectedMonth = DateTime(
                          _selectedMonth.year,
                          _selectedMonth.month + 1,
                        );
                      });
                    },
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: _kNavyColor,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                value: _filterEmployeeId,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'تصفية حسب الموظف',
                  filled: true,
                  fillColor: _kBgColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _kBorderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _kBorderColor),
                  ),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('جميع الموظفين'),
                  ),
                  ..._employees.map(
                    (e) => DropdownMenuItem<String?>(
                      value: e.id,
                      child: Text('${e.name} (${e.id})'),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _filterEmployeeId = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // بطاقات الملخص الشهري (KPIs)
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'ساعات العمل الفعلية',
                value: '${totalActualHours.toStringAsFixed(1)} س',
                icon: Icons.work_history_rounded,
                color: _kBlueColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiCard(
                title: 'خصم التأخير',
                value: '${totalPenaltyDays.toStringAsFixed(2)} يوم',
                icon: Icons.running_with_errors_rounded,
                color: _kDangerColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: 'إضافي فعلي (مكافئ)',
                value:
                    '${totalOvertimeHours.toStringAsFixed(1)} (${totalEqOvertimeHours.toStringAsFixed(1)}) س',
                icon: Icons.more_time_rounded,
                color: _kSuccessColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKpiCard(
                title: 'سجلات الشهر',
                value: '${monthLogs.length} سجل',
                icon: Icons.fact_check_rounded,
                color: _kNavyColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // عنوان قائمة السجلات
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'سجلات الحضور والتفريغ المحفوظة',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: _kNavyColor,
              ),
            ),
            if (monthLogs.isNotEmpty)
              Text(
                'مخزنة في hr_attendance_logs',
                style: TextStyle(
                  fontSize: 11.5,
                  color: _kMutedTextColor.withAlpha(200),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (_employees.isEmpty)
          _buildEmptyEmployeesBanner()
        else if (monthLogs.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: _kCardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _kBorderColor),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  size: 46,
                  color: _kMutedTextColor.withAlpha(130),
                ),
                const SizedBox(height: 10),
                Text(
                  'لا توجد سجلات حضور لشهر ${_formatMonthArabic(_selectedMonth)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _kNavyColor,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'استخدم زر "تسجيل بصمة يدوي" أو "استيراد شيت CSV" لإضافة السجلات وحسابها تلقائياً.',
                  style: TextStyle(fontSize: 12.5, color: _kMutedTextColor),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...monthLogs.map((log) => _buildAttendanceLogCard(log)),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildAttendanceLogCard(AttendanceLogEntry log) {
    final parsedDate = DateTime.tryParse(log.date);
    final dayName = parsedDate != null ? _weekdayArabic(parsedDate.weekday) : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: log.penaltyDays > 0
              ? _kDangerColor.withAlpha(90)
              : (log.overtimeHours > 0
                  ? _kSuccessColor.withAlpha(90)
                  : _kBorderColor),
        ),
        boxShadow: [
          BoxShadow(
            color: _kNavyColor.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الصف العلوي: الموظف والتاريخ
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.employeeName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _kNavyColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$dayName ${log.date} • ${log.shiftName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kMutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (log.isHoliday)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kWarningColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'عطلة',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: _kWarningColor,
                    ),
                  ),
                ),
              IconButton(
                tooltip: 'حذف السجل',
                onPressed: () async {
                  setState(() {
                    _logs.removeWhere((l) => l.id == log.id);
                  });
                  await _saveAttendanceLogs();
                  _showSnack('تم حذف سجل الحضور');
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: _kDangerColor,
                  size: 20,
                ),
              ),
            ],
          ),
          const Divider(height: 16),

          // أوقات الحضور والانصراف وساعات العمل
          Row(
            children: [
              Expanded(
                child: _logMetricTile(
                  label: 'الحضور',
                  value: _formatTimeArabic(log.checkIn),
                  icon: Icons.login_rounded,
                  color: _kBlueColor,
                ),
              ),
              Expanded(
                child: _logMetricTile(
                  label: 'الانصراف',
                  value: _formatTimeArabic(log.checkOut),
                  icon: Icons.logout_rounded,
                  color: _kNavyColor,
                ),
              ),
              Expanded(
                child: _logMetricTile(
                  label: 'ساعات العمل',
                  value: '${log.actualHours.toStringAsFixed(2)} س',
                  icon: Icons.timelapse_rounded,
                  color: _kBlueColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // نتائج التأخير والإضافي
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (log.rawLateMinutes > 0)
                _buildChipBadge(
                  icon: Icons.schedule_rounded,
                  label: log.penaltyDays > 0
                      ? 'تأخير ${log.rawLateMinutes} د • خصم ${log.penaltyDays} يوم (${log.appliedTierLabel})'
                      : 'تأخير ${log.rawLateMinutes} د (${log.appliedTierLabel})',
                  color: log.penaltyDays > 0 ? _kDangerColor : _kWarningColor,
                )
              else
                _buildChipBadge(
                  icon: Icons.check_circle_outline,
                  label: log.isHoliday ? 'دوام عطلة' : 'بدون تأخير',
                  color: _kSuccessColor,
                ),
              if (log.overtimeHours > 0)
                _buildChipBadge(
                  icon: Icons.add_chart_rounded,
                  label:
                      'إضافي ${log.overtimeHours.toStringAsFixed(2)} س (${log.overtimeType} × ${log.overtimeMultiplier.toStringAsFixed(2)} = ${log.equivalentOvertimeHours.toStringAsFixed(2)} س مكافئة)',
                  color: _kBlueColor,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _logMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: _kMutedTextColor),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: _kNavyColor,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // نافذة التسجيل اليدوي للبصمة مع المعاينة الحسابية الفورية
  // ==========================================================================
  Future<void> _openManualLogDialog() async {
    EmployeeItem selectedEmp = _filterEmployeeId != null
        ? _employees.firstWhere(
            (e) => e.id == _filterEmployeeId,
            orElse: () => _employees.first,
          )
        : _employees.first;

    DateTime selectedDate = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      math.min(DateTime.now().day, 28),
    );

    WorkShift initialShift = _getShiftForEmployee(selectedEmp);
    TimeOfDay parseTod(String hhmm) {
      final parts = hhmm.split(':');
      return TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0,
      );
    }

    String todToHhmm(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    TimeOfDay checkInTod = parseTod(initialShift.startTime);
    TimeOfDay checkOutTod = parseTod(initialShift.endTime);
    bool isHoliday =
        initialShift.weeklyOffDays.contains(selectedDate.weekday);
    final notesController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final currentShift = _getShiftForEmployee(selectedEmp);
          final preview = _calculateAttendanceLog(
            employee: selectedEmp,
            shift: currentShift,
            date: selectedDate,
            checkIn: todToHhmm(checkInTod),
            checkOut: todToHhmm(checkOutTod),
            isHoliday: isHoliday,
            source: 'manual',
            notes: notesController.text.trim(),
          );

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: _kCardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'تسجيل حضور وانصراف',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _kNavyColor,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedEmp.id,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'الموظف',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items: _employees
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.id,
                              child: Text('${e.name} (${e.id})'),
                            ),
                          )
                          .toList(),
                      onChanged: (empId) {
                        if (empId == null) return;
                        setDialogState(() {
                          selectedEmp =
                              _employees.firstWhere((e) => e.id == empId);
                          final s = _getShiftForEmployee(selectedEmp);
                          checkInTod = parseTod(s.startTime);
                          checkOutTod = parseTod(s.endTime);
                          isHoliday =
                              s.weeklyOffDays.contains(selectedDate.weekday);
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'الوردية: ${currentShift.name} (${_formatTimeArabic(currentShift.startTime)} - ${_formatTimeArabic(currentShift.endTime)} • سماح ${currentShift.graceMinutes} د)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kBlueColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // اختيار التاريخ
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = picked;
                            isHoliday = currentShift.weeklyOffDays
                                .contains(picked.weekday);
                          });
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'التاريخ',
                          prefixIcon: const Icon(Icons.calendar_today_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          '${_weekdayArabic(selectedDate.weekday)} • ${intl.DateFormat('yyyy-MM-dd').format(selectedDate)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _kNavyColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // وقت الحضور والانصراف الفعلي
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: checkInTod,
                              );
                              if (picked != null) {
                                setDialogState(() => checkInTod = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'الحضور الفعلي',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                _formatTimeArabic(todToHhmm(checkInTod)),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _kBlueColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: checkOutTod,
                              );
                              if (picked != null) {
                                setDialogState(() => checkOutTod = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'الانصراف الفعلي',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                _formatTimeArabic(todToHhmm(checkOutTod)),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _kNavyColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'احتساب اليوم كعطلة رسمية / أسبوعية',
                        style: TextStyle(fontSize: 13, color: _kNavyColor),
                      ),
                      subtitle: const Text(
                        'يحسب كامل الدوام كإضافي عطلة بدون خصم تأخير',
                        style: TextStyle(fontSize: 11, color: _kMutedTextColor),
                      ),
                      activeColor: _kBlueColor,
                      value: isHoliday,
                      onChanged: (val) => setDialogState(() => isHoliday = val),
                    ),

                    const SizedBox(height: 6),
                    // معاينة الحساب التلقائي
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _kBgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _kBorderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'المعاينة التلقائية للحساب:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              color: _kNavyColor,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '• ساعات العمل الفعلية: ${preview.actualHours.toStringAsFixed(2)} ساعة',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            '• التأخير: ${preview.rawLateMinutes} دقيقة • الخصم: ${preview.penaltyDays} يوم (${preview.appliedTierLabel})',
                            style: TextStyle(
                              fontSize: 12,
                              color: preview.penaltyDays > 0
                                  ? _kDangerColor
                                  : _kNavyColor,
                            ),
                          ),
                          Text(
                            '• الإضافي: ${preview.overtimeHours.toStringAsFixed(2)} س (${preview.overtimeType} × ${preview.overtimeMultiplier.toStringAsFixed(2)} = ${preview.equivalentOvertimeHours.toStringAsFixed(2)} س مكافئة)',
                            style: TextStyle(
                              fontSize: 12,
                              color: preview.overtimeHours > 0
                                  ? _kBlueColor
                                  : _kMutedTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    setState(() {
                      _upsertAttendanceLog(preview);
                      _selectedMonth = DateTime(
                        selectedDate.year,
                        selectedDate.month,
                      );
                    });
                    await _saveAttendanceLogs();
                    if (ctx.mounted) Navigator.pop(ctx);
                    _showSnack(
                      'تم حفظ سجل حضور ${selectedEmp.name} بنجاح',
                      isSuccess: true,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kBlueColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('حفظ السجل'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================================================
  // نافذة استيراد وتفريغ شيت البصمة النصي (CSV Import)
  // ==========================================================================
  Future<void> _openCsvImportDialog() async {
    final csvController = TextEditingController();
    List<_CsvPreviewRow> previewRows = [];

    void parseCsvText(String text) {
      final lines = const LineSplitter().convert(text);
      final results = <_CsvPreviewRow>[];

      for (var i = 0; i < lines.length; i++) {
        final raw = lines[i].trim();
        if (raw.isEmpty) continue;

        // كشف الفاصل تلقائياً (فاصلة، فاصلة منقوطة، أو Tab من Excel)
        String delimiter = ',';
        if (raw.contains('\t')) {
          delimiter = '\t';
        } else if (raw.contains(';')) {
          delimiter = ';';
        }

        final cols = raw.split(delimiter).map((c) => c.trim()).toList();
        if (cols.length < 4) {
          // تجاهل سطر العناوين إذا وجد
          if (i == 0 &&
              (raw.toLowerCase().contains('date') ||
                  raw.contains('التاريخ') ||
                  raw.contains('الموظف'))) {
            continue;
          }
          results.add(
            _CsvPreviewRow(
              lineNumber: i + 1,
              rawLine: raw,
              error: 'عدد الأعمدة أقل من 4 (المطلوب: كود/اسم، تاريخ، حضور، انصراف)',
            ),
          );
          continue;
        }

        // تجاهل سطر العناوين
        if (i == 0 &&
            (cols[1].toLowerCase().contains('date') ||
                cols[0].contains('الموظف') ||
                cols[0].toLowerCase().contains('emp'))) {
          continue;
        }

        final empToken = cols[0];
        final dateToken = cols[1].replaceAll('/', '-');
        final inToken = _normalizeTimeToken(cols[2]);
        final outToken = _normalizeTimeToken(cols[3]);
        final holidayToken = cols.length > 4 ? cols[4].toLowerCase() : '';

        // البحث عن الموظف بالكود أو بالاسم
        EmployeeItem? emp;
        for (final e in _employees) {
          if (e.id.toLowerCase() == empToken.toLowerCase() ||
              e.name.trim() == empToken) {
            emp = e;
            break;
          }
        }
        if (emp == null) {
          results.add(
            _CsvPreviewRow(
              lineNumber: i + 1,
              rawLine: raw,
              error: 'الموظف "$empToken" غير موجود في قائمة الموظفين',
            ),
          );
          continue;
        }

        final parsedDate = DateTime.tryParse(dateToken);
        if (parsedDate == null) {
          results.add(
            _CsvPreviewRow(
              lineNumber: i + 1,
              rawLine: raw,
              error: 'صيغة التاريخ غير صحيحة ($dateToken) — المطلوب YYYY-MM-DD',
            ),
          );
          continue;
        }

        if (inToken == null || outToken == null) {
          results.add(
            _CsvPreviewRow(
              lineNumber: i + 1,
              rawLine: raw,
              error: 'صيغة الوقت غير صحيحة — المطلوب HH:mm (مثال 09:15)',
            ),
          );
          continue;
        }

        final shift = _getShiftForEmployee(emp);
        final bool isHoliday = holidayToken == '1' ||
            holidayToken == 'true' ||
            holidayToken == 'holiday' ||
            holidayToken == 'عطلة' ||
            (holidayToken.isEmpty &&
                shift.weeklyOffDays.contains(parsedDate.weekday));

        final entry = _calculateAttendanceLog(
          employee: emp,
          shift: shift,
          date: parsedDate,
          checkIn: inToken,
          checkOut: outToken,
          isHoliday: isHoliday,
          source: 'csv',
        );

        results.add(
          _CsvPreviewRow(
            lineNumber: i + 1,
            rawLine: raw,
            entry: entry,
          ),
        );
      }
      previewRows = results;
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final validCount = previewRows.where((r) => r.isValid).length;
          final errorCount = previewRows.where((r) => !r.isValid).length;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: _kCardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  const Icon(Icons.upload_file_rounded, color: _kBlueColor),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'استيراد وتفريغ بيانات البصمة (CSV)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _kNavyColor,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _kBgColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _kBorderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'التنسيق المدعوم (لكل سطر):',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _kNavyColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'كود_أو_اسم_الموظف, YYYY-MM-DD, HH:mm, HH:mm, [عطلة اختياري]',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: _kBlueColor,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () {
                                  final firstEmp = _employees.first;
                                  final secondEmp = _employees.length > 1
                                      ? _employees[1]
                                      : firstEmp;
                                  final monthPrefix = intl.DateFormat('yyyy-MM')
                                      .format(_selectedMonth);
                                  csvController.text =
                                      '${firstEmp.id}, $monthPrefix-01, 09:22, 18:30\n'
                                      '${firstEmp.id}, $monthPrefix-02, 09:05, 17:00\n'
                                      '${secondEmp.name}, $monthPrefix-01, 09:45, 21:30\n'
                                      '${secondEmp.id}, $monthPrefix-05, 10:00, 15:00, عطلة';
                                  setDialogState(() {
                                    parseCsvText(csvController.text);
                                  });
                                },
                                icon: const Icon(Icons.auto_fix_high, size: 16),
                                label: const Text(
                                  'إدراج نموذج تجريبي',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: csvController,
                        maxLines: 6,
                        decoration: InputDecoration(
                          hintText:
                              'الصق هنا أسطر البصمة المنسوخة من Excel أو ملف CSV...',
                          hintStyle: const TextStyle(
                            fontSize: 12,
                            color: _kMutedTextColor,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onChanged: (val) {
                          setDialogState(() => parseCsvText(val));
                        },
                      ),
                      const SizedBox(height: 12),
                      if (previewRows.isNotEmpty) ...[
                        Row(
                          children: [
                            _buildChipBadge(
                              icon: Icons.check_circle,
                              label: 'جاهز: $validCount',
                              color: _kSuccessColor,
                            ),
                            const SizedBox(width: 8),
                            if (errorCount > 0)
                              _buildChipBadge(
                                icon: Icons.error_outline,
                                label: 'أخطاء: $errorCount',
                                color: _kDangerColor,
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          constraints: const BoxConstraints(maxHeight: 200),
                          decoration: BoxDecoration(
                            border: Border.all(color: _kBorderColor),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: previewRows.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, idx) {
                              final row = previewRows[idx];
                              if (!row.isValid) {
                                return ListTile(
                                  dense: true,
                                  leading: const Icon(
                                    Icons.warning_amber_rounded,
                                    color: _kDangerColor,
                                    size: 20,
                                  ),
                                  title: Text(
                                    'سطر ${row.lineNumber}: ${row.error}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: _kDangerColor,
                                    ),
                                  ),
                                  subtitle: Text(
                                    row.rawLine,
                                    style: const TextStyle(fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }
                              final e = row.entry!;
                              return ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.check_circle_outline,
                                  color: _kSuccessColor,
                                  size: 20,
                                ),
                                title: Text(
                                  '${e.employeeName} • ${e.date}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: _kNavyColor,
                                  ),
                                ),
                                subtitle: Text(
                                  'عمل: ${e.actualHours.toStringAsFixed(1)}س • خصم: ${e.penaltyDays} يوم • إضافي: ${e.overtimeHours.toStringAsFixed(1)}س (${e.overtimeType})',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _kMutedTextColor,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton.icon(
                  onPressed: validCount == 0
                      ? null
                      : () async {
                          final validEntries = previewRows
                              .where((r) => r.isValid)
                              .map((r) => r.entry!)
                              .toList();
                          setState(() {
                            for (final entry in validEntries) {
                              _upsertAttendanceLog(entry);
                            }
                            final firstDate =
                                DateTime.tryParse(validEntries.first.date);
                            if (firstDate != null) {
                              _selectedMonth = DateTime(
                                firstDate.year,
                                firstDate.month,
                              );
                            }
                          });
                          await _saveAttendanceLogs();
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showSnack(
                            'تم تفريغ وحفظ $validCount سجل بصمة بنجاح',
                            isSuccess: true,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kBlueColor,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.save_alt_rounded, size: 18),
                  label: Text('اعتماد وحفظ ($validCount)'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _normalizeTimeToken(String raw) {
    final cleaned = raw.trim();
    final match = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(cleaned);
    if (match == null) return null;
    final h = int.tryParse(match.group(1)!) ?? -1;
    final m = int.tryParse(match.group(2)!) ?? -1;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  // ==========================================================================
  // عناصر واجهة مساعدة (Reusable UI Widgets)
  // ==========================================================================
  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorderColor),
        boxShadow: [
          BoxShadow(
            color: _kNavyColor.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _kMutedTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _kNavyColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color == _kMutedTextColor ? _kNavyColor : color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
