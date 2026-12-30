import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// شاشة محرك الرواتب والتقارير المالية - نظام الموارد البشرية الذكي (Smart HR ERP)
class PayrollScreen extends StatefulWidget {
  const PayrollScreen({super.key});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen>
    with SingleTickerProviderStateMixin {
  // ألوان الهوية البصرية الموحدة للنظام
  static const Color _navyColor = Color(0xFF0F172A);
  static const Color _blueColor = Color(0xFF1E40AF);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _cardColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _emeraldColor = Color(0xFF059669);
  static const Color _roseColor = Color(0xFFDC2626);
  static const Color _amberColor = Color(0xFFD97706);

  // مفاتيح التخزين المحلي في SharedPreferences
  static const String _kEmployeesKey = 'hr_employees_list';
  static const String _kAttendanceKey = 'hr_attendance_logs';
  static const String _kLeavesKey = 'hr_leaves_logs';
  static const String _kAdjustmentsKey = 'hr_financial_adjustments';
  static const String _kPayrollSettingsKey = 'hr_payroll_settings';

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  bool _isTableView = false;
  late int _selectedYear;
  late int _selectedMonth;
  String _searchQuery = '';
  String _selectedDepartment = 'الكل';
  String _adjustmentFilter = 'all'; // all, loan, penalty, bonus

  // البيانات المحملة
  List<_EmployeeModel> _employees = [];
  List<_AttendanceLog> _attendanceLogs = [];
  List<_LeaveLog> _leavesLogs = [];
  List<_FinancialAdjustment> _adjustments = [];
  _PayrollSettings _settings = _PayrollSettings.defaults();

  // نتائج احتساب المسير للشهر المحدد
  List<_PayrollRecord> _payrollRecords = [];

  static const List<String> _arabicMonths = [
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

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _tabController = TabController(length: 3, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _selectedMonthKey =>
      '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}';

  String get _selectedMonthLabel =>
      '${_arabicMonths[_selectedMonth - 1]} $_selectedYear';

  void _changeMonth(int delta) {
    setState(() {
      var m = _selectedMonth + delta;
      var y = _selectedYear;
      if (m > 12) {
        m = 1;
        y += 1;
      } else if (m < 1) {
        m = 12;
        y -= 1;
      }
      _selectedMonth = m;
      _selectedYear = y;
      _recalculatePayroll();
    });
  }

  // ==================== تحميل وحفظ البيانات ====================

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. تحميل إعدادات القوانين (قراءة الكائن المجمع أو المفاتيح الفردية إن وجدت)
      _settings = _readSettingsFromPrefs(prefs);

      // 2. تحميل قائمة الموظفين
      final empRaw = prefs.getString(_kEmployeesKey);
      _employees = _parseList(empRaw).map(_EmployeeModel.fromJson).toList();

      // 3. تحميل سجلات البصمة والإضافي والتأخير
      final attRaw = prefs.getString(_kAttendanceKey);
      _attendanceLogs = _parseList(attRaw).map(_AttendanceLog.fromJson).toList();

      // 4. تحميل سجلات الإجازات
      final leavesRaw = prefs.getString(_kLeavesKey);
      _leavesLogs = _parseList(leavesRaw).map(_LeaveLog.fromJson).toList();

      // 5. تحميل السلف والجزاءات والمكافآت
      final adjRaw = prefs.getString(_kAdjustmentsKey);
      _adjustments =
          _parseList(adjRaw).map(_FinancialAdjustment.fromJson).toList();

      _recalculatePayroll();
    } catch (e) {
      if (mounted) {
        _showSnack('حدث خطأ أثناء قراءة البيانات: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  _PayrollSettings _readSettingsFromPrefs(SharedPreferences prefs) {
    _PayrollSettings base = _PayrollSettings.defaults();
    final raw = prefs.getString(_kPayrollSettingsKey) ??
        prefs.getString('hr_laws_settings') ??
        prefs.getString('hr_settings');
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          base = _PayrollSettings.fromJson(decoded);
        }
      } catch (_) {}
    }

    // دعم القراءة من مفاتيح فردية في حال حفظتها شاشة الإعدادات بشكل منفصل
    return base.copyWith(
      employeeInsuranceRate: prefs.getDouble('hr_emp_insurance_rate') ??
          prefs.getDouble('employee_insurance_rate') ??
          base.employeeInsuranceRate,
      employerInsuranceRate: prefs.getDouble('hr_company_insurance_rate') ??
          prefs.getDouble('employer_insurance_rate') ??
          base.employerInsuranceRate,
      minInsurableWage: prefs.getDouble('hr_min_insurance_wage') ??
          prefs.getDouble('min_insurable_wage') ??
          base.minInsurableWage,
      maxInsurableWage: prefs.getDouble('hr_max_insurance_wage') ??
          prefs.getDouble('max_insurable_wage') ??
          base.maxInsurableWage,
      annualPersonalExemption: prefs.getDouble('hr_tax_personal_exemption') ??
          prefs.getDouble('tax_exemption_limit') ??
          base.annualPersonalExemption,
      zeroTaxBracketLimit: prefs.getDouble('hr_tax_zero_bracket') ??
          base.zeroTaxBracketLimit,
      overtimeDayMultiplier: prefs.getDouble('hr_overtime_day_rate') ??
          prefs.getDouble('overtime_multiplier') ??
          base.overtimeDayMultiplier,
      overtimeNightMultiplier: prefs.getDouble('hr_overtime_night_rate') ??
          base.overtimeNightMultiplier,
      overtimeHolidayMultiplier: prefs.getDouble('hr_overtime_holiday_rate') ??
          base.overtimeHolidayMultiplier,
      sickLeaveDeductionRate: prefs.getDouble('hr_sick_leave_deduction') ??
          base.sickLeaveDeductionRate,
    );
  }

  Future<void> _saveSettings(_PayrollSettings updated) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPayrollSettingsKey, jsonEncode(updated.toJson()));
    setState(() {
      _settings = updated;
      _recalculatePayroll();
    });
  }

  Future<void> _saveAdjustments() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_adjustments.map((e) => e.toJson()).toList());
    await prefs.setString(_kAdjustmentsKey, encoded);
    setState(() {
      _recalculatePayroll();
    });
  }

  Future<void> _loadDemoDataForPreview() async {
    final prefs = await SharedPreferences.getInstance();
    final demoEmployees = [
      {
        'id': 'EMP-101',
        'name': 'أحمد محمود حسن',
        'department': 'تطوير البرمجيات',
        'jobTitle': 'مهندس برمجيات أول',
        'basicSalary': 12000.0,
        'allowances': 3500.0,
        'isInsured': true,
      },
      {
        'id': 'EMP-102',
        'name': 'سارة علي إبراهيم',
        'department': 'الموارد البشرية',
        'jobTitle': 'أخصائي موارد بشرية',
        'basicSalary': 7500.0,
        'allowances': 1800.0,
        'isInsured': true,
      },
      {
        'id': 'EMP-103',
        'name': 'محمد خالد عبد الله',
        'department': 'المالية والمحاسبة',
        'jobTitle': 'محاسب مالي',
        'basicSalary': 9000.0,
        'allowances': 2200.0,
        'isInsured': true,
      },
      {
        'id': 'EMP-104',
        'name': 'نورهان طارق مصطفى',
        'department': 'المبيعات والتسويق',
        'jobTitle': 'مدير مبيعات',
        'basicSalary': 14000.0,
        'allowances': 4500.0,
        'isInsured': true,
      },
    ];

    final demoAttendance = [
      {
        'employeeId': 'EMP-101',
        'date': '$_selectedMonthKey-05',
        'overtimeHours': 6.0,
        'overtimeType': 'day',
        'lateMinutes': 30,
        'status': 'present',
      },
      {
        'employeeId': 'EMP-102',
        'date': '$_selectedMonthKey-09',
        'overtimeHours': 4.0,
        'overtimeType': 'holiday',
        'lateMinutes': 45,
        'status': 'present',
      },
      {
        'employeeId': 'EMP-103',
        'date': '$_selectedMonthKey-14',
        'overtimeHours': 0.0,
        'lateMinutes': 0,
        'status': 'absent',
        'absenceDays': 1.0,
      },
    ];

    final demoLeaves = [
      {
        'employeeId': 'EMP-102',
        'type': 'مرضية',
        'status': 'approved',
        'startDate': '$_selectedMonthKey-18',
        'endDate': '$_selectedMonthKey-19',
        'days': 2.0,
      },
    ];

    await prefs.setString(_kEmployeesKey, jsonEncode(demoEmployees));
    await prefs.setString(_kAttendanceKey, jsonEncode(demoAttendance));
    await prefs.setString(_kLeavesKey, jsonEncode(demoLeaves));

    await _loadAllData();
    if (mounted) {
      _showSnack('تم تحميل بيانات تجريبية لمعاينة محرك الرواتب');
    }
  }

  List<Map<String, dynamic>> _parseList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map>().map((m) {
          return m.map((k, v) => MapEntry(k.toString(), v));
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  // ==================== محرك احتساب مسير الرواتب ====================

  void _recalculatePayroll() {
    final records = <_PayrollRecord>[];

    for (final emp in _employees) {
      final totalFixedWage = emp.basicSalary + emp.allowances;
      final dailyWage = _settings.workingDaysPerMonth > 0
          ? totalFixedWage / _settings.workingDaysPerMonth
          : 0.0;
      final hourlyWage = _settings.hoursPerDay > 0
          ? dailyWage / _settings.hoursPerDay
          : 0.0;

      // 1. استخراج بيانات الحضور والإضافي والتأخير والغياب للشهر المحدد
      double dayOtHours = 0;
      double nightOtHours = 0;
      double holidayOtHours = 0;
      double totalLateMinutes = 0;
      double absenceDays = 0;

      for (final log in _attendanceLogs) {
        if (!_matchesEmployee(log.employeeId, log.employeeName, emp)) continue;
        if (!_matchesMonth(log.date, _selectedMonthKey)) continue;

        if (log.overtimeHours > 0) {
          if (log.overtimeType == 'holiday' || log.isHoliday) {
            holidayOtHours += log.overtimeHours;
          } else if (log.overtimeType == 'night') {
            nightOtHours += log.overtimeHours;
          } else {
            dayOtHours += log.overtimeHours;
          }
        }
        totalLateMinutes += log.lateMinutes;
        if (log.isAbsent) {
          absenceDays += (log.absenceDays > 0 ? log.absenceDays : 1.0);
        } else if (log.absenceDays > 0) {
          absenceDays += log.absenceDays;
        }
      }

      final double overtimeHoursTotal =
          dayOtHours + nightOtHours + holidayOtHours;
      final double overtimePay = (dayOtHours *
              hourlyWage *
              _settings.overtimeDayMultiplier) +
          (nightOtHours * hourlyWage * _settings.overtimeNightMultiplier) +
          (holidayOtHours * hourlyWage * _settings.overtimeHolidayMultiplier);

      final double lateDeduction = (totalLateMinutes / 60.0) * hourlyWage;
      final double absenceDeduction = absenceDays * dailyWage;

      // 2. استخراج الإجازات المعتمدة للشهر المحدد (المرضية وبدون أجر)
      double sickLeaveDays = 0;
      double unpaidLeaveDays = 0;

      for (final leave in _leavesLogs) {
        if (!_matchesEmployee(leave.employeeId, leave.employeeName, emp)) {
          continue;
        }
        if (!leave.isApproved) continue;

        final daysInMonth = _calculateLeaveDaysInMonth(
          leave,
          _selectedYear,
          _selectedMonth,
        );
        if (daysInMonth <= 0) continue;

        if (leave.isSick) {
          sickLeaveDays += daysInMonth;
        } else if (leave.isUnpaid) {
          unpaidLeaveDays += daysInMonth;
        }
      }

      final double sickLeaveDeduction =
          sickLeaveDays * dailyWage * (_settings.sickLeaveDeductionRate / 100.0);
      final double unpaidLeaveDeduction = unpaidLeaveDays * dailyWage;

      // 3. استخراج السلف والجزاءات والمكافآت للشهر المحدد
      double bonusesTotal = 0;
      double loanInstallmentTotal = 0;
      double penaltiesAmountTotal = 0;
      double penaltiesDaysTotal = 0;
      final List<String> activeLoanLabels = [];

      for (final adj in _adjustments) {
        if (!_matchesEmployee(adj.employeeId, adj.employeeName, emp)) continue;

        if (adj.type == 'bonus' && adj.startMonth == _selectedMonthKey) {
          bonusesTotal += adj.amount;
        } else if (adj.type == 'penalty' &&
            adj.startMonth == _selectedMonthKey) {
          penaltiesAmountTotal += adj.amount;
          if (adj.penaltyDays > 0) {
            penaltiesDaysTotal += adj.penaltyDays;
          } else if (dailyWage > 0) {
            penaltiesDaysTotal += adj.amount / dailyWage;
          }
        } else if (adj.type == 'loan') {
          final installmentIdx = _monthDifference(
            adj.startMonth,
            _selectedMonthKey,
          );
          if (installmentIdx >= 0 && installmentIdx < adj.installmentsCount) {
            loanInstallmentTotal += adj.monthlyInstallment;
            activeLoanLabels.add(
              'قسط ${installmentIdx + 1}/${adj.installmentsCount}',
            );
          }
        }
      }

      // 4. حساب التأمينات الاجتماعية (حصة الموظف + حصة الشركة) مع الالتزام بالحدين
      double insurableSalary = 0;
      double employeeInsurance = 0;
      double employerInsurance = 0;

      if (emp.isInsured && emp.basicSalary > 0) {
        final rawInsurable = emp.insurableSalary > 0
            ? emp.insurableSalary
            : totalFixedWage;
        insurableSalary = rawInsurable.clamp(
          _settings.minInsurableWage,
          _settings.maxInsurableWage,
        );
        employeeInsurance =
            insurableSalary * (_settings.employeeInsuranceRate / 100.0);
        employerInsurance =
            insurableSalary * (_settings.employerInsuranceRate / 100.0);
      }

      // 5. حساب الاستحقاقات الإجمالية والدخل الخاضع للضريبة
      final double grossEarnings =
          emp.basicSalary + emp.allowances + overtimePay + bonusesTotal;

      final double timeAndLeaveDeductions = lateDeduction +
          absenceDeduction +
          sickLeaveDeduction +
          unpaidLeaveDeduction;

      // الدخل الشهري المكتسب قبل الضريبة = الاستحقاقات - خصومات الغياب والتأخير والإجازات - التأمينات
      final double netEarnedBeforeTax = math.max(
        0.0,
        grossEarnings - timeAndLeaveDeductions - employeeInsurance,
      );

      final taxResult = _calculateEgyptianIncomeTax(
        monthlyNetBeforeExemption: netEarnedBeforeTax,
      );

      // 6. إجمالي الاستقطاعات وصافي الراتب
      final double totalDeductions = employeeInsurance +
          taxResult.monthlyTax +
          timeAndLeaveDeductions +
          loanInstallmentTotal +
          penaltiesAmountTotal;

      final double netSalary = grossEarnings - totalDeductions;

      records.add(
        _PayrollRecord(
          employee: emp,
          dailyWage: dailyWage,
          hourlyWage: hourlyWage,
          overtimeHours: overtimeHoursTotal,
          overtimePay: overtimePay,
          bonuses: bonusesTotal,
          grossEarnings: grossEarnings,
          insurableSalary: insurableSalary,
          employeeInsurance: employeeInsurance,
          employerInsurance: employerInsurance,
          annualTaxableIncome: taxResult.annualTaxableIncome,
          monthlyTax: taxResult.monthlyTax,
          lateMinutes: totalLateMinutes,
          lateDeduction: lateDeduction,
          absenceDays: absenceDays,
          absenceDeduction: absenceDeduction,
          sickLeaveDays: sickLeaveDays,
          sickLeaveDeduction: sickLeaveDeduction,
          unpaidLeaveDays: unpaidLeaveDays,
          unpaidLeaveDeduction: unpaidLeaveDeduction,
          loanInstallment: loanInstallmentTotal,
          loanLabels: activeLoanLabels,
          penaltiesAmount: penaltiesAmountTotal,
          penaltiesDays: penaltiesDaysTotal,
          totalDeductions: totalDeductions,
          netSalary: netSalary,
        ),
      );
    }

    _payrollRecords = records;
  }

  /// محرك احتساب ضريبة كسب العمل وفق الشرائح الضريبية المصرية (قانون 7 لسنة 2024)
  _TaxCalculationResult _calculateEgyptianIncomeTax({
    required double monthlyNetBeforeExemption,
  }) {
    final double annualNet = monthlyNetBeforeExemption * 12.0;
    final double afterPersonalExemption = math.max(
      0.0,
      annualNet - _settings.annualPersonalExemption,
    );

    // تقريب وعاء الضريبة السنوي لأقرب 10 جنيهات أقل وفقاً للقانون
    final double taxable = (afterPersonalExemption ~/ 10) * 10.0;
    if (taxable <= 0) {
      return _TaxCalculationResult(
        annualTaxableIncome: 0,
        annualTax: 0,
        monthlyTax: 0,
      );
    }

    final double zeroLimit = _settings.zeroTaxBracketLimit; // الافتراضي 40,000
    double annualTax = 0.0;

    if (taxable <= 600000) {
      // الشريحة القياسية: 0% ثم 10% ثم 15% ثم 20% ثم 22.5% ثم 25%
      annualTax += _sliceTax(taxable, 0, zeroLimit, 0.0);
      annualTax += _sliceTax(taxable, zeroLimit, 55000, 0.10);
      annualTax += _sliceTax(taxable, 55000, 70000, 0.15);
      annualTax += _sliceTax(taxable, 70000, 200000, 0.20);
      annualTax += _sliceTax(taxable, 200000, 400000, 0.225);
      annualTax += _sliceTax(taxable, 400000, 600000, 0.25);
    } else if (taxable <= 700000) {
      // إلغاء الشريحة الصفرية (0 - 55 ألف بـ 10%)
      annualTax += _sliceTax(taxable, 0, 55000, 0.10);
      annualTax += _sliceTax(taxable, 55000, 70000, 0.15);
      annualTax += _sliceTax(taxable, 70000, 200000, 0.20);
      annualTax += _sliceTax(taxable, 200000, 400000, 0.225);
      annualTax += _sliceTax(taxable, 400000, 700000, 0.25);
    } else if (taxable <= 800000) {
      // إلغاء الشريحة الصفرية و 10% (0 - 70 ألف بـ 15%)
      annualTax += _sliceTax(taxable, 0, 70000, 0.15);
      annualTax += _sliceTax(taxable, 70000, 200000, 0.20);
      annualTax += _sliceTax(taxable, 200000, 400000, 0.225);
      annualTax += _sliceTax(taxable, 400000, 800000, 0.25);
    } else if (taxable <= 900000) {
      // إلغاء الشرائح حتى 15% (0 - 200 ألف بـ 20%)
      annualTax += _sliceTax(taxable, 0, 200000, 0.20);
      annualTax += _sliceTax(taxable, 200000, 400000, 0.225);
      annualTax += _sliceTax(taxable, 400000, 900000, 0.25);
    } else if (taxable <= 1200000) {
      // إلغاء الشرائح حتى 20% (0 - 400 ألف بـ 22.5%)
      annualTax += _sliceTax(taxable, 0, 400000, 0.225);
      annualTax += _sliceTax(taxable, 400000, 1200000, 0.25);
    } else {
      // أكثر من 1.2 مليون: أول 1.2 مليون بـ 25% وما زاد بـ 27.5%
      annualTax += _sliceTax(taxable, 0, 1200000, 0.25);
      annualTax += _sliceTax(taxable, 1200000, double.infinity, 0.275);
    }

    return _TaxCalculationResult(
      annualTaxableIncome: taxable,
      annualTax: annualTax,
      monthlyTax: annualTax / 12.0,
    );
  }

  double _sliceTax(double income, double min, double max, double rate) {
    if (income <= min || max <= min) return 0.0;
    final taxableInSlice = math.min(income, max) - min;
    return taxableInSlice * rate;
  }

  bool _matchesEmployee(String logEmpId, String logEmpName, _EmployeeModel emp) {
    if (logEmpId.isNotEmpty && emp.id.isNotEmpty) {
      return logEmpId.trim() == emp.id.trim();
    }
    if (logEmpName.isNotEmpty && emp.name.isNotEmpty) {
      return logEmpName.trim() == emp.name.trim();
    }
    return false;
  }

  bool _matchesMonth(String dateStr, String targetMonthKey) {
    if (dateStr.isEmpty) return false;
    final clean = dateStr.trim();
    if (clean.startsWith(targetMonthKey)) return true;
    final parsed = DateTime.tryParse(clean);
    if (parsed != null) {
      final key =
          '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}';
      return key == targetMonthKey;
    }
    return false;
  }

  double _calculateLeaveDaysInMonth(
    _LeaveLog leave,
    int targetYear,
    int targetMonth,
  ) {
    final start = DateTime.tryParse(leave.startDate);
    final end = DateTime.tryParse(leave.endDate);
    if (start != null && end != null && !end.isBefore(start)) {
      final monthStart = DateTime(targetYear, targetMonth, 1);
      final monthEnd = DateTime(targetYear, targetMonth + 1, 0);
      final overlapStart = start.isAfter(monthStart) ? start : monthStart;
      final overlapEnd = end.isBefore(monthEnd) ? end : monthEnd;
      if (overlapEnd.isBefore(overlapStart)) return 0.0;
      return (overlapEnd.difference(overlapStart).inDays + 1).toDouble();
    }
    if (_matchesMonth(leave.startDate, _selectedMonthKey)) {
      return leave.days;
    }
    return 0.0;
  }

  int _monthDifference(String startMonthKey, String currentMonthKey) {
    final sParts = startMonthKey.split('-');
    final cParts = currentMonthKey.split('-');
    if (sParts.length != 2 || cParts.length != 2) return -1;
    final sy = int.tryParse(sParts[0]);
    final sm = int.tryParse(sParts[1]);
    final cy = int.tryParse(cParts[0]);
    final cm = int.tryParse(cParts[1]);
    if (sy == null || sm == null || cy == null || cm == null) return -1;
    return (cy - sy) * 12 + (cm - sm);
  }

  // ==================== التصفية والإحصائيات ====================

  List<String> get _departments {
    final set = <String>{'الكل'};
    for (final e in _employees) {
      if (e.department.trim().isNotEmpty) {
        set.add(e.department.trim());
      }
    }
    return set.toList();
  }

  List<_PayrollRecord> get _filteredRecords {
    return _payrollRecords.where((rec) {
      final matchesDept = _selectedDepartment == 'الكل' ||
          rec.employee.department == _selectedDepartment;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          rec.employee.name.toLowerCase().contains(q) ||
          rec.employee.id.toLowerCase().contains(q) ||
          rec.employee.jobTitle.toLowerCase().contains(q);
      return matchesDept && matchesSearch;
    }).toList();
  }

  // ==================== تنسيق الأرقام والرسائل ====================

  String _fmtMoney(double value) {
    final isNeg = value < 0;
    final absVal = value.abs();
    final fixed = absVal.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final revIndex = intPart.length - i;
      buffer.write(intPart[i]);
      if (revIndex > 1 && revIndex % 3 == 1) {
        buffer.write(',');
      }
    }
    return '${isNeg ? '-' : ''}${buffer.toString()}.$decPart';
  }

  String _fmtNum(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? _roseColor : _navyColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _copyToClipboard(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('تم نسخ $label إلى الحافظة بنجاح');
  }

  // ==================== بناء الواجهة الرئيسية ====================

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRecords;
    final totalGross =
        filtered.fold<double>(0, (s, r) => s + r.grossEarnings);
    final totalDeductions =
        filtered.fold<double>(0, (s, r) => s + r.totalDeductions);
    final totalNet = filtered.fold<double>(0, (s, r) => s + r.netSalary);
    final totalEmployerIns =
        filtered.fold<double>(0, (s, r) => s + r.employerInsurance);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _navyColor,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'محرك الرواتب والتقارير المالية',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              Text(
                'Smart HR ERP • احتساب الضرائب والتأمينات المصرية',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث البيانات',
              onPressed: _loadAllData,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'إعدادات القوانين والمعدلات',
              onPressed: _openSettingsDialog,
              icon: const Icon(Icons.tune_rounded),
            ),
            IconButton(
              tooltip: 'تصدير التقارير',
              onPressed: () => _openExportCenterModal(),
              icon: const Icon(Icons.file_download_outlined),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(106),
            child: Column(
              children: [
                _buildMonthSelectorBar(),
                Container(
                  color: _navyColor,
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: const Color(0xFF60A5FA),
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: const Color(0xFF94A3B8),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    tabs: const [
                      Tab(
                        icon: Icon(Icons.receipt_long_rounded, size: 18),
                        text: 'مسير الرواتب',
                      ),
                      Tab(
                        icon: Icon(Icons.account_balance_wallet_rounded, size: 18),
                        text: 'السلف والجزاءات',
                      ),
                      Tab(
                        icon: Icon(Icons.analytics_outlined, size: 18),
                        text: 'التقارير والتصدير',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _blueColor),
              )
            : Column(
                children: [
                  _buildKpiSummaryStrip(
                    totalGross: totalGross,
                    totalDeductions: totalDeductions,
                    totalNet: totalNet,
                    totalEmployerIns: totalEmployerIns,
                    count: filtered.length,
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildPayrollRunTab(filtered),
                        _buildAdjustmentsTab(),
                        _buildReportsTab(filtered),
                      ],
                    ),
                  ),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _blueColor,
          foregroundColor: Colors.white,
          onPressed: _openAddAdjustmentDialog,
          icon: const Icon(Icons.add_circle_outline_rounded),
          label: const Text(
            'إضافة سلفة / جزاء / مكافأة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthSelectorBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withAlpha(35)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _changeMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
            tooltip: 'الشهر السابق',
          ),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: Color(0xFF93C5FD),
              ),
              const SizedBox(width: 8),
              Text(
                'مسير شهر $_selectedMonthLabel',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _changeMonth(1),
            icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
            tooltip: 'الشهر التالي',
          ),
        ],
      ),
    );
  }

  Widget _buildKpiSummaryStrip({
    required double totalGross,
    required double totalDeductions,
    required double totalNet,
    required double totalEmployerIns,
    required int count,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildKpiCard(
              title: 'صافي الرواتب المستحق',
              value: '${_fmtMoney(totalNet)} ج.م',
              subtitle: '$count موظف بالمسير',
              color: _blueColor,
              icon: Icons.payments_rounded,
            ),
            const SizedBox(width: 10),
            _buildKpiCard(
              title: 'إجمالي الاستحقاقات',
              value: '${_fmtMoney(totalGross)} ج.م',
              subtitle: 'أساسي + بدلات + إضافي',
              color: _emeraldColor,
              icon: Icons.trending_up_rounded,
            ),
            const SizedBox(width: 10),
            _buildKpiCard(
              title: 'إجمالي الاستقطاعات',
              value: '${_fmtMoney(totalDeductions)} ج.م',
              subtitle: 'ضرائب + تأمينات + خصومات',
              color: _roseColor,
              icon: Icons.trending_down_rounded,
            ),
            const SizedBox(width: 10),
            _buildKpiCard(
              title: 'حصة الشركة بالتأمينات',
              value: '${_fmtMoney(totalEmployerIns)} ج.م',
              subtitle: '${_settings.employerInsuranceRate}% من الأجر التأميني',
              color: _navyColor,
              icon: Icons.shield_outlined,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 215,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(24),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _mutedText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: _mutedText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== التبويب الأول: مسير الرواتب ====================

  Widget _buildPayrollRunTab(List<_PayrollRecord> records) {
    if (_employees.isEmpty) {
      return _buildEmptyEmployeesState();
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الموظف أو الكود أو المسمى...',
                    hintStyle: const TextStyle(fontSize: 13, color: _mutedText),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: _cardColor,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _borderColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _departments.contains(_selectedDepartment)
                        ? _selectedDepartment
                        : 'الكل',
                    icon: const Icon(Icons.filter_list_rounded, size: 18),
                    style: const TextStyle(
                      color: _navyColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    items: _departments
                        .map(
                          (d) => DropdownMenuItem(value: d, child: Text(d)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedDepartment = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: _cardColor,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _isTableView = !_isTableView),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Icon(
                      _isTableView
                          ? Icons.view_agenda_outlined
                          : Icons.table_chart_outlined,
                      color: _blueColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: records.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد نتائج مطابقة للبحث الحالي',
                    style: TextStyle(color: _mutedText, fontSize: 14),
                  ),
                )
              : _isTableView
                  ? _buildPayrollDataTable(records)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
                      itemCount: records.length,
                      itemBuilder: (context, index) =>
                          _buildPayrollEmployeeCard(records[index]),
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyEmployeesState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _blueColor.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.group_off_rounded,
                size: 42,
                color: _blueColor,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'لا توجد بيانات موظفين في الذاكرة المحلية',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _navyColor,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'يقرأ محرك الرواتب قائمة الموظفين تلقائياً من المفتاح hr_employees_list. أضف موظفين من شاشة شؤون الموظفين أو قم بتحميل بيانات تجريبية للمعاينة الفورية.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _mutedText, height: 1.5),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _blueColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _loadDemoDataForPreview,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('تحميل بيانات تجريبية للمعاينة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayrollEmployeeCard(_PayrollRecord rec) {
    final hasPenaltyWarning = rec.penaltiesDays > 5.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasPenaltyWarning ? _roseColor.withAlpha(140) : _borderColor,
          width: hasPenaltyWarning ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openPayslipDialog(rec),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: _navyColor,
                    child: Text(
                      rec.employee.name.isNotEmpty
                          ? rec.employee.name.characters.first
                          : '؟',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                rec.employee.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: _navyColor,
                                ),
                              ),
                            ),
                            if (rec.employee.id.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _bgColor,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: _borderColor),
                                ),
                                child: Text(
                                  rec.employee.id,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: _mutedText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${rec.employee.department} • ${rec.employee.jobTitle}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasPenaltyWarning) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _roseColor.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _roseColor.withAlpha(80)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: _roseColor,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'تنبيه قانون العمل المصري: إجمالي خصم الجزاءات (${_fmtNum(rec.penaltiesDays)} يوم) يتجاوز الحد الأقصى الشهري (5 أيام).',
                          style: const TextStyle(
                            color: _roseColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 22, color: _borderColor),
              Row(
                children: [
                  _buildMetricPill(
                    label: 'الأساسي والبدلات',
                    value: _fmtMoney(
                      rec.employee.basicSalary + rec.employee.allowances,
                    ),
                    color: _navyColor,
                  ),
                  _buildMetricPill(
                    label: 'إضافي ومكافآت',
                    value: '+${_fmtMoney(rec.overtimePay + rec.bonuses)}',
                    color: _emeraldColor,
                  ),
                  _buildMetricPill(
                    label: 'الاستقطاعات',
                    value: '-${_fmtMoney(rec.totalDeductions)}',
                    color: _roseColor,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _bgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borderColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'صافي الراتب المستحق',
                          style: TextStyle(fontSize: 11, color: _mutedText),
                        ),
                        Text(
                          '${_fmtMoney(rec.netSalary)} ج.م',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _blueColor,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          'تأمينات: ${_fmtMoney(rec.employeeInsurance)} | ضريبة: ${_fmtMoney(rec.monthlyTax)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _blueColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.receipt_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'القسيمة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricPill({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: _mutedText)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayrollDataTable(List<_PayrollRecord> records) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
      child: Container(
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borderColor),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(_navyColor),
            headingTextStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            dataTextStyle: const TextStyle(color: _navyColor, fontSize: 12),
            columns: const [
              DataColumn(label: Text('الموظف')),
              DataColumn(label: Text('الأساسي')),
              DataColumn(label: Text('البدلات')),
              DataColumn(label: Text('الإضافي')),
              DataColumn(label: Text('المكافآت')),
              DataColumn(label: Text('تأمينات الموظف')),
              DataColumn(label: Text('ضريبة الدخل')),
              DataColumn(label: Text('غياب/تأخير/مرضي')),
              DataColumn(label: Text('قسط السلفة')),
              DataColumn(label: Text('الجزاءات')),
              DataColumn(label: Text('صافي الراتب')),
              DataColumn(label: Text('حصة الشركة')),
              DataColumn(label: Text('مفردات')),
            ],
            rows: records.map((r) {
              final timeDed = r.absenceDeduction +
                  r.lateDeduction +
                  r.sickLeaveDeduction +
                  r.unpaidLeaveDeduction;
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      r.employee.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  DataCell(Text(_fmtMoney(r.employee.basicSalary))),
                  DataCell(Text(_fmtMoney(r.employee.allowances))),
                  DataCell(
                    Text(
                      _fmtMoney(r.overtimePay),
                      style: const TextStyle(color: _emeraldColor),
                    ),
                  ),
                  DataCell(
                    Text(
                      _fmtMoney(r.bonuses),
                      style: const TextStyle(color: _emeraldColor),
                    ),
                  ),
                  DataCell(Text(_fmtMoney(r.employeeInsurance))),
                  DataCell(Text(_fmtMoney(r.monthlyTax))),
                  DataCell(Text(_fmtMoney(timeDed))),
                  DataCell(Text(_fmtMoney(r.loanInstallment))),
                  DataCell(
                    Text(
                      _fmtMoney(r.penaltiesAmount),
                      style: TextStyle(
                        color: r.penaltiesDays > 5 ? _roseColor : _navyColor,
                        fontWeight: r.penaltiesDays > 5
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      _fmtMoney(r.netSalary),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _blueColor,
                      ),
                    ),
                  ),
                  DataCell(Text(_fmtMoney(r.employerInsurance))),
                  DataCell(
                    IconButton(
                      icon: const Icon(
                        Icons.receipt_long_rounded,
                        color: _blueColor,
                        size: 20,
                      ),
                      onPressed: () => _openPayslipDialog(r),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ==================== التبويب الثاني: السلف والجزاءات والمكافآت ====================

  Widget _buildAdjustmentsTab() {
    final filteredAdj = _adjustments.where((a) {
      final matchesType =
          _adjustmentFilter == 'all' || a.type == _adjustmentFilter;
      if (!matchesType) return false;

      if (a.type == 'loan') {
        final diff = _monthDifference(a.startMonth, _selectedMonthKey);
        return diff >= 0 && diff < a.installmentsCount;
      }
      return a.startMonth == _selectedMonthKey;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('all', 'الكل (${_adjustments.length})'),
                const SizedBox(width: 8),
                _buildFilterChip('loan', 'السلف النشطة'),
                const SizedBox(width: 8),
                _buildFilterChip('penalty', 'الجزاءات'),
                const SizedBox(width: 8),
                _buildFilterChip('bonus', 'المكافآت'),
              ],
            ),
          ),
        ),
        Expanded(
          child: filteredAdj.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 48,
                          color: _mutedText.withAlpha(140),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'لا توجد سُلف أو جزاءات أو مكافآت مسجلة لشهر $_selectedMonthLabel',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _mutedText,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
                  itemCount: filteredAdj.length,
                  itemBuilder: (context, index) =>
                      _buildAdjustmentCard(filteredAdj[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _adjustmentFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: _navyColor,
      backgroundColor: _cardColor,
      side: BorderSide(color: isSelected ? _navyColor : _borderColor),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : _navyColor,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      onSelected: (_) => setState(() => _adjustmentFilter = key),
    );
  }

  Widget _buildAdjustmentCard(_FinancialAdjustment adj) {
    Color badgeColor;
    IconData icon;
    String typeName;
    String subtitle;

    if (adj.type == 'loan') {
      badgeColor = _amberColor;
      icon = Icons.credit_score_rounded;
      typeName = 'سُلفة مقسطة';
      final idx = _monthDifference(adj.startMonth, _selectedMonthKey) + 1;
      subtitle =
          'القسط $idx من ${adj.installmentsCount} • قيمة القسط: ${_fmtMoney(adj.monthlyInstallment)} ج.م (الإجمالي ${_fmtMoney(adj.amount)} ج.م)';
    } else if (adj.type == 'penalty') {
      badgeColor = _roseColor;
      icon = Icons.gavel_rounded;
      typeName = 'جزاء / خصم';
      subtitle = adj.penaltyDays > 0
          ? 'خصم ${_fmtNum(adj.penaltyDays)} يوم • المبلغ: ${_fmtMoney(adj.amount)} ج.م'
          : 'مبلغ الخصم: ${_fmtMoney(adj.amount)} ج.م';
    } else {
      badgeColor = _emeraldColor;
      icon = Icons.card_giftcard_rounded;
      typeName = 'مكافأة / حافز';
      subtitle = 'مبلغ المكافأة: ${_fmtMoney(adj.amount)} ج.م';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: badgeColor.withAlpha(24),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: badgeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        adj.employeeName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _navyColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withAlpha(22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        typeName,
                        style: TextStyle(
                          color: badgeColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  adj.title.isEmpty ? 'بدون ملاحظات' : adj.title,
                  style: const TextStyle(fontSize: 12, color: _navyColor),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11.5, color: _mutedText),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'حذف الحركة',
            icon: const Icon(Icons.delete_outline_rounded, color: _roseColor),
            onPressed: () async {
              _adjustments.removeWhere((e) => e.id == adj.id);
              await _saveAdjustments();
              _showSnack('تم حذف الحركة المالية وتحديث المسير');
            },
          ),
        ],
      ),
    );
  }

  // ==================== التبويب الثالث: التقارير المالية والتصدير ====================

  Widget _buildReportsTab(List<_PayrollRecord> records) {
    final totalEmpIns =
        records.fold<double>(0, (s, r) => s + r.employeeInsurance);
    final totalCompIns =
        records.fold<double>(0, (s, r) => s + r.employerInsurance);
    final totalTaxes = records.fold<double>(0, (s, r) => s + r.monthlyTax);
    final totalNet = records.fold<double>(0, (s, r) => s + r.netSalary);
    final totalGross = records.fold<double>(0, (s, r) => s + r.grossEarnings);

    // تجميع التكلفة حسب القسم
    final Map<String, double> deptCosts = {};
    final Map<String, int> deptCounts = {};
    for (final r in records) {
      final dept =
          r.employee.department.isEmpty ? 'عام' : r.employee.department;
      deptCosts[dept] = (deptCosts[dept] ?? 0) + r.grossEarnings + r.employerInsurance;
      deptCounts[dept] = (deptCounts[dept] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 90),
      children: [
        // بطاقات التصدير السريع
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_navyColor, _blueColor],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.ios_share_rounded, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'تصدير مسير الرواتب والتقارير المعتمدة',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'تصدير مسير شهر $_selectedMonthLabel بصيغة CSV متوافقة مع Excel أو تقرير منسق جاهز للطباعة والمشاركة.',
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _navyColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: records.isEmpty
                          ? null
                          : () => _openExportCenterModal(initialMode: 'csv'),
                      icon: const Icon(Icons.table_view_rounded, size: 18),
                      label: const Text(
                        'تصدير CSV (Excel)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white70),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: records.isEmpty
                          ? null
                          : () => _openExportCenterModal(initialMode: 'print'),
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: const Text(
                        'تقرير للطباعة/المشاركة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ملخص الالتزامات السيادية (التأمينات والضرائب)
        _buildSectionCard(
          title: 'تقرير الالتزامات الحكومية (التأمينات والضرائب)',
          icon: Icons.account_balance_rounded,
          child: Column(
            children: [
              _buildReportRow(
                'إجمالي الرواتب المستحقة (Gross)',
                '${_fmtMoney(totalGross)} ج.م',
              ),
              _buildReportRow(
                'حصة الموظفين في التأمينات (${_settings.employeeInsuranceRate}%)',
                '${_fmtMoney(totalEmpIns)} ج.م',
              ),
              _buildReportRow(
                'حصة الشركة في التأمينات (${_settings.employerInsuranceRate}%)',
                '${_fmtMoney(totalCompIns)} ج.م',
              ),
              _buildReportRow(
                'إجمالي توريد الهيئة القومية للتأمين الاجتماعي',
                '${_fmtMoney(totalEmpIns + totalCompIns)} ج.م',
                isHighlight: true,
              ),
              const Divider(color: _borderColor),
              _buildReportRow(
                'إجمالي ضريبة كسب العمل (مصلحة الضرائب)',
                '${_fmtMoney(totalTaxes)} ج.م',
                isHighlight: true,
              ),
              _buildReportRow(
                'صافي الرواتب المحول للموظفين',
                '${_fmtMoney(totalNet)} ج.م',
              ),
              _buildReportRow(
                'إجمالي التكلفة الفعلية على الشركة (CTC)',
                '${_fmtMoney(totalGross + totalCompIns)} ج.م',
                isHighlight: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // توزيع التكلفة على الأقسام
        _buildSectionCard(
          title: 'تقرير التكلفة الإجمالية حسب القسم',
          icon: Icons.pie_chart_outline_rounded,
          child: deptCosts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'لا توجد بيانات أقسام للعرض',
                    style: TextStyle(color: _mutedText),
                  ),
                )
              : Column(
                  children: deptCosts.entries.map((entry) {
                    final totalAll = totalGross + totalCompIns;
                    final pct =
                        totalAll > 0 ? (entry.value / totalAll) * 100 : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${entry.key} (${deptCounts[entry.key]} موظف)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: _navyColor,
                                ),
                              ),
                              Text(
                                '${_fmtMoney(entry.value)} ج.م (${pct.toStringAsFixed(1)}%)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: _blueColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (pct / 100).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: _bgColor,
                              color: _blueColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _blueColor, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: _navyColor,
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: _borderColor),
          child,
        ],
      ),
    );
  }

  Widget _buildReportRow(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                color: isHighlight ? _navyColor : _mutedText,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isHighlight ? _blueColor : _navyColor,
            ),
          ),
        ],
      ),
    );
  }

  // ==================== نافذة إضافة سلفة / جزاء / مكافأة ====================

  Future<void> _openAddAdjustmentDialog() async {
    if (_employees.isEmpty) {
      _showSnack('يرجى وجود موظفين أولاً قبل إضافة حركة مالية', isError: true);
      return;
    }

    _EmployeeModel selectedEmp = _employees.first;
    String type = 'loan'; // loan, penalty, bonus
    String penaltyInputMode = 'days'; // days, amount
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final installmentsCtrl = TextEditingController(text: '3');
    final daysCtrl = TextEditingController(text: '1');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final dailyWage = _settings.workingDaysPerMonth > 0
                ? (selectedEmp.basicSalary + selectedEmp.allowances) /
                    _settings.workingDaysPerMonth
                : 0.0;

            // حساب إجمالي أيام الجزاءات الحالية للموظف في الشهر المحدد
            double existingPenaltyDays = 0;
            for (final adj in _adjustments) {
              if (_matchesEmployee(adj.employeeId, adj.employeeName, selectedEmp) &&
                  adj.type == 'penalty' &&
                  adj.startMonth == _selectedMonthKey) {
                if (adj.penaltyDays > 0) {
                  existingPenaltyDays += adj.penaltyDays;
                } else if (dailyWage > 0) {
                  existingPenaltyDays += adj.amount / dailyWage;
                }
              }
            }

            double newPenaltyDays = 0;
            if (type == 'penalty') {
              if (penaltyInputMode == 'days') {
                newPenaltyDays = double.tryParse(daysCtrl.text) ?? 0;
              } else {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                newPenaltyDays = dailyWage > 0 ? amt / dailyWage : 0;
              }
            }

            final totalPenaltyDaysProjected =
                existingPenaltyDays + newPenaltyDays;
            final exceedsEgyptianLawLimit =
                type == 'penalty' && totalPenaltyDaysProjected > 5.0;

            final loanAmount = double.tryParse(amountCtrl.text) ?? 0;
            final installmentsCount =
                (int.tryParse(installmentsCtrl.text) ?? 1).clamp(1, 60);
            final monthlyInstallment =
                installmentsCount > 0 ? loanAmount / installmentsCount : 0.0;

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'إضافة حركة مالية (سُلفة / جزاء / مكافأة)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _navyColor,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // اختيار الموظف
                        DropdownButtonFormField<_EmployeeModel>(
                          value: selectedEmp,
                          decoration: _inputDecoration('اختر الموظف'),
                          items: _employees
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(
                                    '${e.name} (${_fmtMoney(e.basicSalary + e.allowances)} ج.م)',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => selectedEmp = val);
                            }
                          },
                        ),
                        const SizedBox(height: 14),

                        // نوع الحركة
                        Row(
                          children: [
                            _buildTypeSelectorBtn(
                              label: 'سُلفة مقسطة',
                              selected: type == 'loan',
                              color: _amberColor,
                              onTap: () => setModalState(() => type = 'loan'),
                            ),
                            const SizedBox(width: 8),
                            _buildTypeSelectorBtn(
                              label: 'جزاء / خصم',
                              selected: type == 'penalty',
                              color: _roseColor,
                              onTap: () =>
                                  setModalState(() => type = 'penalty'),
                            ),
                            const SizedBox(width: 8),
                            _buildTypeSelectorBtn(
                              label: 'مكافأة',
                              selected: type == 'bonus',
                              color: _emeraldColor,
                              onTap: () => setModalState(() => type = 'bonus'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        if (type == 'penalty') ...[
                          Row(
                            children: [
                              Expanded(
                                child: RadioListTile<String>(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'خصم بالأيام',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  value: 'days',
                                  groupValue: penaltyInputMode,
                                  onChanged: (v) => setModalState(
                                    () => penaltyInputMode = v!,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: RadioListTile<String>(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'خصم بمبلغ ثابت',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  value: 'amount',
                                  groupValue: penaltyInputMode,
                                  onChanged: (v) => setModalState(
                                    () => penaltyInputMode = v!,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (penaltyInputMode == 'days')
                            TextField(
                              controller: daysCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setModalState(() {}),
                              decoration: _inputDecoration(
                                'عدد أيام الخصم (أجر اليوم: ${_fmtMoney(dailyWage)} ج.م)',
                              ),
                            )
                          else
                            TextField(
                              controller: amountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setModalState(() {}),
                              decoration: _inputDecoration(
                                'مبلغ الجزاء (ج.م)',
                              ),
                            ),
                          const SizedBox(height: 10),
                          if (exceedsEgyptianLawLimit)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _roseColor.withAlpha(20),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _roseColor),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.gavel_rounded,
                                    color: _roseColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'تنبيه قانون العمل المصري (المادة 61): إجمالي خصم الجزاءات لهذا الموظف في $_selectedMonthLabel سيصل إلى ${_fmtNum(totalPenaltyDaysProjected)} يوم، وهو يتجاوز الحد الأقصى المسموح به شهرياً (5 أيام).',
                                      style: const TextStyle(
                                        color: _roseColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ] else ...[
                          TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setModalState(() {}),
                            decoration: _inputDecoration(
                              type == 'loan'
                                  ? 'إجمالي مبلغ السُلفة (ج.م)'
                                  : 'قيمة المكافأة (ج.م)',
                            ),
                          ),
                        ],

                        if (type == 'loan') ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: installmentsCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setModalState(() {}),
                            decoration: _inputDecoration(
                              'عدد الأقساط الشهرية (يبدأ من $_selectedMonthLabel)',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _bgColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _borderColor),
                            ),
                            child: Text(
                              'قيمة القسط الشهري: ${_fmtMoney(monthlyInstallment)} ج.م لمدة $installmentsCount شهر',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _blueColor,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),
                        TextField(
                          controller: titleCtrl,
                          decoration: _inputDecoration(
                            'البيان / السبب (اختياري)',
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _navyColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () async {
                              double finalAmount = 0;
                              double finalPenaltyDays = 0;
                              int finalInstallments = 1;

                              if (type == 'penalty') {
                                if (penaltyInputMode == 'days') {
                                  finalPenaltyDays =
                                      double.tryParse(daysCtrl.text) ?? 0;
                                  finalAmount = finalPenaltyDays * dailyWage;
                                } else {
                                  finalAmount =
                                      double.tryParse(amountCtrl.text) ?? 0;
                                  finalPenaltyDays = dailyWage > 0
                                      ? finalAmount / dailyWage
                                      : 0;
                                }
                              } else if (type == 'loan') {
                                finalAmount =
                                    double.tryParse(amountCtrl.text) ?? 0;
                                finalInstallments =
                                    (int.tryParse(installmentsCtrl.text) ?? 1)
                                        .clamp(1, 60);
                              } else {
                                finalAmount =
                                    double.tryParse(amountCtrl.text) ?? 0;
                              }

                              if (finalAmount <= 0) {
                                _showSnack(
                                  'يرجى إدخال قيمة صحيحة أكبر من الصفر',
                                  isError: true,
                                );
                                return;
                              }

                              final item = _FinancialAdjustment(
                                id: 'ADJ-${DateTime.now().millisecondsSinceEpoch}',
                                employeeId: selectedEmp.id,
                                employeeName: selectedEmp.name,
                                type: type,
                                title: titleCtrl.text.trim().isEmpty
                                    ? (type == 'loan'
                                        ? 'سُلفة شهرية'
                                        : type == 'penalty'
                                            ? 'جزاء إداري'
                                            : 'مكافأة أداء')
                                    : titleCtrl.text.trim(),
                                amount: finalAmount,
                                penaltyDays: finalPenaltyDays,
                                installmentsCount: finalInstallments,
                                startMonth: _selectedMonthKey,
                                createdAt: DateTime.now().toIso8601String(),
                              );

                              _adjustments.insert(0, item);
                              await _saveAdjustments();
                              if (ctx.mounted) Navigator.pop(ctx);
                              _showSnack(
                                exceedsEgyptianLawLimit
                                    ? 'تم الحفظ مع تنبيه: تجاوزت الجزاءات 5 أيام في الشهر!'
                                    : 'تم حفظ الحركة المالية وإعادة احتساب المسير',
                                isError: exceedsEgyptianLawLimit,
                              );
                            },
                            icon: const Icon(Icons.save_rounded),
                            label: const Text(
                              'حفظ وتطبيق على مسير الرواتب',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTypeSelectorBtn({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color : _bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : _borderColor),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : _navyColor,
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: _mutedText),
      filled: true,
      fillColor: _bgColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
    );
  }

  // ==================== نافذة مفردات المرتب (Payslip) ====================

  Future<void> _openPayslipDialog(_PayrollRecord rec) async {
    final payslipText = _buildPayslipPlainText(rec);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (_, scrollCtrl) {
              return Container(
                decoration: const BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: _navyColor,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.receipt_long_rounded,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مفردات المرتب • ${rec.employee.name}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'شهر $_selectedMonthLabel • ${rec.employee.department}',
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(18),
                        children: [
                          _buildPayslipSection(
                            title: 'أولاً: الاستحقاقات',
                            color: _emeraldColor,
                            rows: [
                              _PayslipLine(
                                'الراتب الأساسي',
                                _fmtMoney(rec.employee.basicSalary),
                              ),
                              _PayslipLine(
                                'البدلات والمزايا الثابتة',
                                _fmtMoney(rec.employee.allowances),
                              ),
                              _PayslipLine(
                                'أجر ساعات الإضافي (${_fmtNum(rec.overtimeHours)} ساعة)',
                                _fmtMoney(rec.overtimePay),
                              ),
                              _PayslipLine(
                                'المكافآت والحوافز',
                                _fmtMoney(rec.bonuses),
                              ),
                              _PayslipLine(
                                'إجمالي الاستحقاقات',
                                '${_fmtMoney(rec.grossEarnings)} ج.م',
                                isBold: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildPayslipSection(
                            title: 'ثانياً: الاستقطاعات',
                            color: _roseColor,
                            rows: [
                              _PayslipLine(
                                'تأمينات اجتماعية - حصة الموظف (${_settings.employeeInsuranceRate}%)',
                                _fmtMoney(rec.employeeInsurance),
                                note:
                                    'أجر الاشتراك المطبق: ${_fmtMoney(rec.insurableSalary)} ج.م',
                              ),
                              _PayslipLine(
                                'ضريبة كسب العمل الشهرية',
                                _fmtMoney(rec.monthlyTax),
                                note:
                                    'الوعاء الضريبي السنوي: ${_fmtMoney(rec.annualTaxableIncome)} ج.م',
                              ),
                              _PayslipLine(
                                'خصم التأخير (${_fmtNum(rec.lateMinutes)} دقيقة)',
                                _fmtMoney(rec.lateDeduction),
                              ),
                              _PayslipLine(
                                'خصم الغياب (${_fmtNum(rec.absenceDays)} يوم)',
                                _fmtMoney(rec.absenceDeduction),
                              ),
                              _PayslipLine(
                                'خصم الإجازات المرضية (${_fmtNum(rec.sickLeaveDays)} يوم × ${_settings.sickLeaveDeductionRate}%)',
                                _fmtMoney(rec.sickLeaveDeduction),
                              ),
                              if (rec.unpaidLeaveDays > 0)
                                _PayslipLine(
                                  'إجازة بدون أجر (${_fmtNum(rec.unpaidLeaveDays)} يوم)',
                                  _fmtMoney(rec.unpaidLeaveDeduction),
                                ),
                              _PayslipLine(
                                rec.loanLabels.isEmpty
                                    ? 'أقساط السُلف'
                                    : 'أقساط السُلف (${rec.loanLabels.join('، ')})',
                                _fmtMoney(rec.loanInstallment),
                              ),
                              _PayslipLine(
                                'الجزاءات (${_fmtNum(rec.penaltiesDays)} يوم)',
                                _fmtMoney(rec.penaltiesAmount),
                              ),
                              _PayslipLine(
                                'إجمالي الاستقطاعات',
                                '${_fmtMoney(rec.totalDeductions)} ج.م',
                                isBold: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _buildPayslipSection(
                            title: 'ثالثاً: مساهمات الشركة (للتقرير المالي)',
                            color: _navyColor,
                            rows: [
                              _PayslipLine(
                                'حصة الشركة في التأمينات (${_settings.employerInsuranceRate}%)',
                                '${_fmtMoney(rec.employerInsurance)} ج.م',
                              ),
                              _PayslipLine(
                                'إجمالي تكلفة الموظف على الشركة',
                                '${_fmtMoney(rec.grossEarnings + rec.employerInsurance)} ج.م',
                                isBold: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _blueColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'صافي الراتب المستحق للصرف',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${_fmtMoney(rec.netSalary)} ج.م',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _navyColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _copyToClipboard(
                                payslipText,
                                'قسيمة الراتب',
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('نسخ قسيمة الراتب نصياً'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _blueColor,
                              side: const BorderSide(color: _blueColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openTextPreviewDialog(
                                title: 'مشاركة / معاينة قسيمة الراتب',
                                content: payslipText,
                                copyLabel: 'مفردات المرتب',
                              );
                            },
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: const Text('معاينة ومشاركة'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPayslipSection({
    required String title,
    required Color color,
    required List<_PayslipLine> rows,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
          ),
          const Divider(height: 18, color: _borderColor),
          ...rows.map((row) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          row.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: row.isBold
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: _navyColor,
                          ),
                        ),
                      ),
                      Text(
                        row.value,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              row.isBold ? FontWeight.bold : FontWeight.w600,
                          color: row.isBold ? color : _navyColor,
                        ),
                      ),
                    ],
                  ),
                  if (row.note != null)
                    Text(
                      row.note!,
                      style: const TextStyle(fontSize: 10.5, color: _mutedText),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _buildPayslipPlainText(_PayrollRecord r) {
    final buf = StringBuffer();
    buf.writeln('====================================');
    buf.writeln('       مفردات مرتب - Smart HR ERP');
    buf.writeln('====================================');
    buf.writeln('الشهر: $_selectedMonthLabel');
    buf.writeln('الموظف: ${r.employee.name} (${r.employee.id})');
    buf.writeln('القسم / المسمى: ${r.employee.department} - ${r.employee.jobTitle}');
    buf.writeln('------------------------------------');
    buf.writeln('أولاً: الاستحقاقات');
    buf.writeln('• الراتب الأساسي: ${_fmtMoney(r.employee.basicSalary)} ج.م');
    buf.writeln('• البدلات: ${_fmtMoney(r.employee.allowances)} ج.م');
    buf.writeln(
      '• الإضافي (${_fmtNum(r.overtimeHours)} س): ${_fmtMoney(r.overtimePay)} ج.م',
    );
    buf.writeln('• المكافآت: ${_fmtMoney(r.bonuses)} ج.م');
    buf.writeln('>> إجمالي الاستحقاقات: ${_fmtMoney(r.grossEarnings)} ج.م');
    buf.writeln('------------------------------------');
    buf.writeln('ثانياً: الاستقطاعات');
    buf.writeln(
      '• تأمينات الموظف (${_settings.employeeInsuranceRate}%): ${_fmtMoney(r.employeeInsurance)} ج.م',
    );
    buf.writeln('• ضريبة كسب العمل: ${_fmtMoney(r.monthlyTax)} ج.م');
    buf.writeln(
      '• خصم التأخير (${_fmtNum(r.lateMinutes)} د): ${_fmtMoney(r.lateDeduction)} ج.م',
    );
    buf.writeln(
      '• خصم الغياب (${_fmtNum(r.absenceDays)} ي): ${_fmtMoney(r.absenceDeduction)} ج.م',
    );
    buf.writeln(
      '• إجازات مرضية/بدون أجر: ${_fmtMoney(r.sickLeaveDeduction + r.unpaidLeaveDeduction)} ج.م',
    );
    buf.writeln('• قسط السُلفة: ${_fmtMoney(r.loanInstallment)} ج.م');
    buf.writeln(
      '• الجزاءات (${_fmtNum(r.penaltiesDays)} ي): ${_fmtMoney(r.penaltiesAmount)} ج.م',
    );
    buf.writeln('>> إجمالي الاستقطاعات: ${_fmtMoney(r.totalDeductions)} ج.م');
    buf.writeln('------------------------------------');
    buf.writeln(
      'حصة الشركة في التأمينات (${_settings.employerInsuranceRate}%): ${_fmtMoney(r.employerInsurance)} ج.م',
    );
    buf.writeln('====================================');
    buf.writeln('صافي الراتب المستحق: ${_fmtMoney(r.netSalary)} ج.م');
    buf.writeln('====================================');
    return buf.toString();
  }

  // ==================== مركز التصدير (CSV & Printable Report) ====================

  String _generateCsvContent(List<_PayrollRecord> records) {
    final buf = StringBuffer();
    // إضافة UTF-8 BOM لدعم اللغة العربية مباشرة عند الفتح في Microsoft Excel
    buf.write('\uFEFF');
    buf.writeln(
      'كود الموظف,اسم الموظف,القسم,المسمى الوظيفي,الراتب الأساسي,البدلات,ساعات الإضافي,قيمة الإضافي,المكافآت,إجمالي الاستحقاقات,أجر الاشتراك التأميني,تأمينات الموظف,ضريبة الدخل,خصم التأخير,خصم الغياب,خصم الإجازات,قسط السلفة,الجزاءات,إجمالي الاستقطاعات,صافي الراتب,حصة الشركة بالتأمينات',
    );

    for (final r in records) {
      final leaveDed = r.sickLeaveDeduction + r.unpaidLeaveDeduction;
      final fields = [
        _csvEscape(r.employee.id),
        _csvEscape(r.employee.name),
        _csvEscape(r.employee.department),
        _csvEscape(r.employee.jobTitle),
        r.employee.basicSalary.toStringAsFixed(2),
        r.employee.allowances.toStringAsFixed(2),
        r.overtimeHours.toStringAsFixed(2),
        r.overtimePay.toStringAsFixed(2),
        r.bonuses.toStringAsFixed(2),
        r.grossEarnings.toStringAsFixed(2),
        r.insurableSalary.toStringAsFixed(2),
        r.employeeInsurance.toStringAsFixed(2),
        r.monthlyTax.toStringAsFixed(2),
        r.lateDeduction.toStringAsFixed(2),
        r.absenceDeduction.toStringAsFixed(2),
        leaveDed.toStringAsFixed(2),
        r.loanInstallment.toStringAsFixed(2),
        r.penaltiesAmount.toStringAsFixed(2),
        r.totalDeductions.toStringAsFixed(2),
        r.netSalary.toStringAsFixed(2),
        r.employerInsurance.toStringAsFixed(2),
      ];
      buf.writeln(fields.join(','));
    }
    return buf.toString();
  }

  String _csvEscape(String input) {
    final clean = input.replaceAll('"', '""');
    if (clean.contains(',') || clean.contains('\n')) {
      return '"$clean"';
    }
    return clean;
  }

  String _generatePrintablePayrollReport(List<_PayrollRecord> records) {
    final totalGross = records.fold<double>(0, (s, r) => s + r.grossEarnings);
    final totalDed = records.fold<double>(0, (s, r) => s + r.totalDeductions);
    final totalNet = records.fold<double>(0, (s, r) => s + r.netSalary);
    final totalEmpIns =
        records.fold<double>(0, (s, r) => s + r.employeeInsurance);
    final totalCompIns =
        records.fold<double>(0, (s, r) => s + r.employerInsurance);
    final totalTax = records.fold<double>(0, (s, r) => s + r.monthlyTax);

    final buf = StringBuffer();
    buf.writeln('======================================================');
    buf.writeln('       التقرير المالي المعتمد لمسير الرواتب');
    buf.writeln('              Smart HR ERP System');
    buf.writeln('======================================================');
    buf.writeln('الفترة المالية : شهر $_selectedMonthLabel');
    buf.writeln('عدد الموظفين   : ${records.length} موظف');
    buf.writeln('تاريخ الإصدار  : ${DateTime.now().toString().substring(0, 16)}');
    buf.writeln('------------------------------------------------------');
    buf.writeln('ملخص الإجماليات:');
    buf.writeln('• إجمالي الاستحقاقات      : ${_fmtMoney(totalGross)} ج.م');
    buf.writeln('• إجمالي الاستقطاعات      : ${_fmtMoney(totalDed)} ج.م');
    buf.writeln('• صافي الرواتب للصرف      : ${_fmtMoney(totalNet)} ج.م');
    buf.writeln('• تأمينات الموظفين        : ${_fmtMoney(totalEmpIns)} ج.م');
    buf.writeln('• تأمينات حصة الشركة      : ${_fmtMoney(totalCompIns)} ج.م');
    buf.writeln('• ضريبة كسب العمل         : ${_fmtMoney(totalTax)} ج.م');
    buf.writeln('• إجمالي التكلفة على الشركة: ${_fmtMoney(totalGross + totalCompIns)} ج.م');
    buf.writeln('======================================================');
    buf.writeln('تفاصيل الموظفين:');
    buf.writeln('');
    for (int i = 0; i < records.length; i++) {
      final r = records[i];
      buf.writeln('${i + 1}. ${r.employee.name} (${r.employee.department})');
      buf.writeln(
        '   الاستحقاق: ${_fmtMoney(r.grossEarnings)} | الاستقطاع: ${_fmtMoney(r.totalDeductions)} | الصافي: ${_fmtMoney(r.netSalary)} ج.م',
      );
      buf.writeln(
        '   [تأمين موظف: ${_fmtMoney(r.employeeInsurance)} | ضريبة: ${_fmtMoney(r.monthlyTax)} | تأمين شركة: ${_fmtMoney(r.employerInsurance)}]',
      );
      if (r.penaltiesDays > 5) {
        buf.writeln(
          '   *** تنبيه قانوني: خصم الجزاءات (${_fmtNum(r.penaltiesDays)} يوم) يتجاوز 5 أيام ***',
        );
      }
      buf.writeln('------------------------------------------------------');
    }
    return buf.toString();
  }

  Future<void> _openExportCenterModal({String initialMode = 'csv'}) async {
    final records = _filteredRecords;
    if (records.isEmpty) {
      _showSnack('لا توجد بيانات رواتب لتصديرها في الشهر المحدد', isError: true);
      return;
    }

    String mode = initialMode;
    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            final content = mode == 'csv'
                ? _generateCsvContent(records)
                : _generatePrintablePayrollReport(records);

            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                title: Row(
                  children: [
                    const Icon(Icons.file_present_rounded, color: _blueColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تصدير مسير $_selectedMonthLabel',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _navyColor,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: 520,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildTypeSelectorBtn(
                            label: 'ملف CSV (Excel)',
                            selected: mode == 'csv',
                            color: _emeraldColor,
                            onTap: () => setDlgState(() => mode = 'csv'),
                          ),
                          const SizedBox(width: 8),
                          _buildTypeSelectorBtn(
                            label: 'تقرير للطباعة/المشاركة',
                            selected: mode == 'print',
                            color: _blueColor,
                            onTap: () => setDlgState(() => mode = 'print'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        mode == 'csv'
                            ? 'انسخ البيانات التالية واحفظها بامتداد .csv لفتحها مباشرة في برنامج Excel مع دعم كامل للغة العربية (UTF-8).'
                            : 'تقرير مالي منسق وجاهز للنسخ والمشاركة عبر البريد أو الطباعة.',
                        style: const TextStyle(fontSize: 12, color: _mutedText),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 240,
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _bgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _borderColor),
                        ),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            content,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontFamily: 'monospace',
                              color: _navyColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('إغلاق'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blueColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      await _copyToClipboard(
                        content,
                        mode == 'csv'
                            ? 'بيانات CSV لـ Excel'
                            : 'التقرير المالي المنسق',
                      );
                    },
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: Text(
                      mode == 'csv' ? 'نسخ كـ CSV' : 'نسخ التقرير للمشاركة',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openTextPreviewDialog({
    required String title,
    required String content,
    required String copyLabel,
  }) async {
    await showDialog(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _navyColor,
              ),
            ),
            content: SizedBox(
              width: 460,
              child: Container(
                height: 300,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _bgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borderColor),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    content,
                    style: const TextStyle(fontSize: 12.5, color: _navyColor),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navyColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _copyToClipboard(content, copyLabel),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('نسخ النص'),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== نافذة إعدادات القوانين والمعدلات ====================

  Future<void> _openSettingsDialog() async {
    final empInsCtrl = TextEditingController(
      text: _settings.employeeInsuranceRate.toString(),
    );
    final compInsCtrl = TextEditingController(
      text: _settings.employerInsuranceRate.toString(),
    );
    final minInsCtrl = TextEditingController(
      text: _settings.minInsurableWage.toString(),
    );
    final maxInsCtrl = TextEditingController(
      text: _settings.maxInsurableWage.toString(),
    );
    final personalExemptionCtrl = TextEditingController(
      text: _settings.annualPersonalExemption.toString(),
    );
    final zeroBracketCtrl = TextEditingController(
      text: _settings.zeroTaxBracketLimit.toString(),
    );
    final otDayCtrl = TextEditingController(
      text: _settings.overtimeDayMultiplier.toString(),
    );
    final otNightCtrl = TextEditingController(
      text: _settings.overtimeNightMultiplier.toString(),
    );
    final otHolidayCtrl = TextEditingController(
      text: _settings.overtimeHolidayMultiplier.toString(),
    );
    final sickDedCtrl = TextEditingController(
      text: _settings.sickLeaveDeductionRate.toString(),
    );

    await showDialog(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.tune_rounded, color: _blueColor),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'إعدادات القوانين والتأمينات والضرائب',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: _navyColor,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSettingsField(
                      empInsCtrl,
                      'نسبة تأمينات الموظف (%) - الافتراضي 11%',
                    ),
                    _buildSettingsField(
                      compInsCtrl,
                      'نسبة تأمينات الشركة (%) - الافتراضي 18.75%',
                    ),
                    _buildSettingsField(
                      minInsCtrl,
                      'الحد الأدنى لأجر الاشتراك التأميني (ج.م)',
                    ),
                    _buildSettingsField(
                      maxInsCtrl,
                      'الحد الأقصى لأجر الاشتراك التأميني (ج.م)',
                    ),
                    _buildSettingsField(
                      personalExemptionCtrl,
                      'حد الإعفاء الضريبي الشخصي السنوي (ج.م)',
                    ),
                    _buildSettingsField(
                      zeroBracketCtrl,
                      'حد الشريحة الضريبية الصفرية السنوي (ج.م)',
                    ),
                    _buildSettingsField(
                      otDayCtrl,
                      'معامل الإضافي النهاري (الافتراضي 1.35)',
                    ),
                    _buildSettingsField(
                      otNightCtrl,
                      'معامل الإضافي الليلي (الافتراضي 1.70)',
                    ),
                    _buildSettingsField(
                      otHolidayCtrl,
                      'معامل إضافي العطلات (الافتراضي 2.0)',
                    ),
                    _buildSettingsField(
                      sickDedCtrl,
                      'نسبة خصم الإجازة المرضية (%) - الافتراضي 25%',
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blueColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final updated = _settings.copyWith(
                    employeeInsuranceRate:
                        double.tryParse(empInsCtrl.text) ?? 11.0,
                    employerInsuranceRate:
                        double.tryParse(compInsCtrl.text) ?? 18.75,
                    minInsurableWage:
                        double.tryParse(minInsCtrl.text) ?? 2700.0,
                    maxInsurableWage:
                        double.tryParse(maxInsCtrl.text) ?? 16700.0,
                    annualPersonalExemption:
                        double.tryParse(personalExemptionCtrl.text) ?? 20000.0,
                    zeroTaxBracketLimit:
                        double.tryParse(zeroBracketCtrl.text) ?? 40000.0,
                    overtimeDayMultiplier:
                        double.tryParse(otDayCtrl.text) ?? 1.35,
                    overtimeNightMultiplier:
                        double.tryParse(otNightCtrl.text) ?? 1.70,
                    overtimeHolidayMultiplier:
                        double.tryParse(otHolidayCtrl.text) ?? 2.0,
                    sickLeaveDeductionRate:
                        double.tryParse(sickDedCtrl.text) ?? 25.0,
                  );
                  await _saveSettings(updated);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _showSnack('تم حفظ إعدادات القوانين وإعادة حساب الرواتب');
                },
                child: const Text('حفظ وتطبيق'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettingsField(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: _inputDecoration(label),
      ),
    );
  }
}

// ==================== نماذج البيانات (Models) ====================

class _EmployeeModel {
  final String id;
  final String name;
  final String department;
  final String jobTitle;
  final double basicSalary;
  final double allowances;
  final double insurableSalary;
  final bool isInsured;

  const _EmployeeModel({
    required this.id,
    required this.name,
    required this.department,
    required this.jobTitle,
    required this.basicSalary,
    required this.allowances,
    required this.insurableSalary,
    required this.isInsured,
  });

  factory _EmployeeModel.fromJson(Map<String, dynamic> json) {
    final double housing = _toDouble(json['housingAllowance']);
    final double transport = _toDouble(json['transportAllowance']);
    final double otherAllow = _toDouble(json['otherAllowances']);
    final double directAllowances = _toDouble(
      json['allowances'] ?? json['totalAllowances'] ?? json['allowance'],
    );
    final double computedAllowances = directAllowances > 0
        ? directAllowances
        : (housing + transport + otherAllow);

    return _EmployeeModel(
      id: (json['id'] ?? json['empId'] ?? json['employeeId'] ?? json['code'] ?? '')
          .toString(),
      name: (json['name'] ?? json['fullName'] ?? json['employeeName'] ?? 'موظف')
          .toString(),
      department:
          (json['department'] ?? json['dept'] ?? 'عام').toString(),
      jobTitle:
          (json['jobTitle'] ?? json['position'] ?? json['role'] ?? 'موظف')
              .toString(),
      basicSalary: _toDouble(
        json['basicSalary'] ?? json['baseSalary'] ?? json['salary'] ?? json['basic'],
      ),
      allowances: computedAllowances,
      insurableSalary: _toDouble(
        json['insurableSalary'] ?? json['insuranceSalary'],
      ),
      isInsured: json['isInsured'] is bool ? json['isInsured'] as bool : true,
    );
  }

  static double _toDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }
}

class _AttendanceLog {
  final String employeeId;
  final String employeeName;
  final String date;
  final double overtimeHours;
  final String overtimeType;
  final bool isHoliday;
  final double lateMinutes;
  final bool isAbsent;
  final double absenceDays;

  const _AttendanceLog({
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.overtimeHours,
    required this.overtimeType,
    required this.isHoliday,
    required this.lateMinutes,
    required this.isAbsent,
    required this.absenceDays,
  });

  factory _AttendanceLog.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? '').toString().toLowerCase();
    final isAbsent = status == 'absent' ||
        status == 'غائب' ||
        status == 'غياب' ||
        json['isAbsent'] == true;

    final otHours = _EmployeeModel._toDouble(
      json['overtimeHours'] ?? json['overtime'] ?? json['extraHours'],
    );
    final otMinutes = _EmployeeModel._toDouble(json['overtimeMinutes']);

    final lateMins = _EmployeeModel._toDouble(
      json['lateMinutes'] ?? json['delayMinutes'] ?? json['tardinessMinutes'],
    );
    final lateHrs = _EmployeeModel._toDouble(json['lateHours']);

    return _AttendanceLog(
      employeeId: (json['employeeId'] ?? json['empId'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? json['name'] ?? '').toString(),
      date: (json['date'] ?? json['day'] ?? json['timestamp'] ?? '').toString(),
      overtimeHours: otHours > 0 ? otHours : (otMinutes / 60.0),
      overtimeType: (json['overtimeType'] ?? 'day').toString().toLowerCase(),
      isHoliday: json['isHoliday'] == true || json['isWeekend'] == true,
      lateMinutes: lateMins > 0 ? lateMins : (lateHrs * 60.0),
      isAbsent: isAbsent,
      absenceDays: _EmployeeModel._toDouble(
        json['absenceDays'] ?? json['deductionDays'],
      ),
    );
  }
}

class _LeaveLog {
  final String employeeId;
  final String employeeName;
  final String type;
  final String status;
  final String startDate;
  final String endDate;
  final double days;

  const _LeaveLog({
    required this.employeeId,
    required this.employeeName,
    required this.type,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.days,
  });

  bool get isApproved {
    final s = status.trim().toLowerCase();
    return s.isEmpty ||
        s == 'approved' ||
        s == 'accepted' ||
        s == 'مقبولة' ||
        s == 'معتمدة' ||
        s == 'موافق عليها';
  }

  bool get isSick {
    final t = type.trim().toLowerCase();
    return t.contains('مرض') || t.contains('sick');
  }

  bool get isUnpaid {
    final t = type.trim().toLowerCase();
    return t.contains('بدون أجر') ||
        t.contains('بدون راتب') ||
        t.contains('unpaid');
  }

  factory _LeaveLog.fromJson(Map<String, dynamic> json) {
    return _LeaveLog(
      employeeId: (json['employeeId'] ?? json['empId'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? json['name'] ?? '').toString(),
      type: (json['type'] ?? json['leaveType'] ?? '').toString(),
      status: (json['status'] ?? 'approved').toString(),
      startDate:
          (json['startDate'] ?? json['fromDate'] ?? json['date'] ?? '').toString(),
      endDate: (json['endDate'] ?? json['toDate'] ?? '').toString(),
      days: _EmployeeModel._toDouble(
        json['days'] ?? json['daysCount'] ?? json['duration'] ?? 1,
      ),
    );
  }
}

class _FinancialAdjustment {
  final String id;
  final String employeeId;
  final String employeeName;
  final String type; // loan, penalty, bonus
  final String title;
  final double amount;
  final double penaltyDays;
  final int installmentsCount;
  final String startMonth; // YYYY-MM
  final String createdAt;

  const _FinancialAdjustment({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.type,
    required this.title,
    required this.amount,
    required this.penaltyDays,
    required this.installmentsCount,
    required this.startMonth,
    required this.createdAt,
  });

  double get monthlyInstallment =>
      installmentsCount > 0 ? amount / installmentsCount : amount;

  factory _FinancialAdjustment.fromJson(Map<String, dynamic> json) {
    return _FinancialAdjustment(
      id: (json['id'] ?? '').toString(),
      employeeId: (json['employeeId'] ?? '').toString(),
      employeeName: (json['employeeName'] ?? '').toString(),
      type: (json['type'] ?? 'bonus').toString(),
      title: (json['title'] ?? '').toString(),
      amount: _EmployeeModel._toDouble(json['amount']),
      penaltyDays: _EmployeeModel._toDouble(json['penaltyDays']),
      installmentsCount:
          (json['installmentsCount'] is num)
              ? (json['installmentsCount'] as num).toInt().clamp(1, 60)
              : 1,
      startMonth: (json['startMonth'] ?? json['month'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'type': type,
      'title': title,
      'amount': amount,
      'penaltyDays': penaltyDays,
      'installmentsCount': installmentsCount,
      'monthlyInstallment': monthlyInstallment,
      'startMonth': startMonth,
      'createdAt': createdAt,
    };
  }
}

class _PayrollSettings {
  final double employeeInsuranceRate;
  final double employerInsuranceRate;
  final double minInsurableWage;
  final double maxInsurableWage;
  final double annualPersonalExemption;
  final double zeroTaxBracketLimit;
  final double overtimeDayMultiplier;
  final double overtimeNightMultiplier;
  final double overtimeHolidayMultiplier;
  final double sickLeaveDeductionRate;
  final int workingDaysPerMonth;
  final int hoursPerDay;

  const _PayrollSettings({
    required this.employeeInsuranceRate,
    required this.employerInsuranceRate,
    required this.minInsurableWage,
    required this.maxInsurableWage,
    required this.annualPersonalExemption,
    required this.zeroTaxBracketLimit,
    required this.overtimeDayMultiplier,
    required this.overtimeNightMultiplier,
    required this.overtimeHolidayMultiplier,
    required this.sickLeaveDeductionRate,
    required this.workingDaysPerMonth,
    required this.hoursPerDay,
  });

  factory _PayrollSettings.defaults() {
    return const _PayrollSettings(
      employeeInsuranceRate: 11.0,
      employerInsuranceRate: 18.75,
      minInsurableWage: 2700.0,
      maxInsurableWage: 16700.0,
      annualPersonalExemption: 20000.0,
      zeroTaxBracketLimit: 40000.0,
      overtimeDayMultiplier: 1.35,
      overtimeNightMultiplier: 1.70,
      overtimeHolidayMultiplier: 2.0,
      sickLeaveDeductionRate: 25.0,
      workingDaysPerMonth: 30,
      hoursPerDay: 8,
    );
  }

  factory _PayrollSettings.fromJson(Map<String, dynamic> json) {
    final def = _PayrollSettings.defaults();
    return _PayrollSettings(
      employeeInsuranceRate: _EmployeeModel._toDouble(
        json['employeeInsuranceRate'],
      ).letOrDefault(def.employeeInsuranceRate),
      employerInsuranceRate: _EmployeeModel._toDouble(
        json['employerInsuranceRate'],
      ).letOrDefault(def.employerInsuranceRate),
      minInsurableWage: _EmployeeModel._toDouble(
        json['minInsurableWage'],
      ).letOrDefault(def.minInsurableWage),
      maxInsurableWage: _EmployeeModel._toDouble(
        json['maxInsurableWage'],
      ).letOrDefault(def.maxInsurableWage),
      annualPersonalExemption: _EmployeeModel._toDouble(
        json['annualPersonalExemption'] ?? json['taxExemptionLimit'],
      ).letOrDefault(def.annualPersonalExemption),
      zeroTaxBracketLimit: _EmployeeModel._toDouble(
        json['zeroTaxBracketLimit'],
      ).letOrDefault(def.zeroTaxBracketLimit),
      overtimeDayMultiplier: _EmployeeModel._toDouble(
        json['overtimeDayMultiplier'] ?? json['overtimeMultiplier'],
      ).letOrDefault(def.overtimeDayMultiplier),
      overtimeNightMultiplier: _EmployeeModel._toDouble(
        json['overtimeNightMultiplier'],
      ).letOrDefault(def.overtimeNightMultiplier),
      overtimeHolidayMultiplier: _EmployeeModel._toDouble(
        json['overtimeHolidayMultiplier'],
      ).letOrDefault(def.overtimeHolidayMultiplier),
      sickLeaveDeductionRate: json['sickLeaveDeductionRate'] != null
          ? _EmployeeModel._toDouble(json['sickLeaveDeductionRate'])
          : def.sickLeaveDeductionRate,
      workingDaysPerMonth: (json['workingDaysPerMonth'] is num)
          ? (json['workingDaysPerMonth'] as num).toInt()
          : def.workingDaysPerMonth,
      hoursPerDay: (json['hoursPerDay'] is num)
          ? (json['hoursPerDay'] as num).toInt()
          : def.hoursPerDay,
    );
  }

  _PayrollSettings copyWith({
    double? employeeInsuranceRate,
    double? employerInsuranceRate,
    double? minInsurableWage,
    double? maxInsurableWage,
    double? annualPersonalExemption,
    double? zeroTaxBracketLimit,
    double? overtimeDayMultiplier,
    double? overtimeNightMultiplier,
    double? overtimeHolidayMultiplier,
    double? sickLeaveDeductionRate,
  }) {
    return _PayrollSettings(
      employeeInsuranceRate:
          employeeInsuranceRate ?? this.employeeInsuranceRate,
      employerInsuranceRate:
          employerInsuranceRate ?? this.employerInsuranceRate,
      minInsurableWage: minInsurableWage ?? this.minInsurableWage,
      maxInsurableWage: maxInsurableWage ?? this.maxInsurableWage,
      annualPersonalExemption:
          annualPersonalExemption ?? this.annualPersonalExemption,
      zeroTaxBracketLimit: zeroTaxBracketLimit ?? this.zeroTaxBracketLimit,
      overtimeDayMultiplier:
          overtimeDayMultiplier ?? this.overtimeDayMultiplier,
      overtimeNightMultiplier:
          overtimeNightMultiplier ?? this.overtimeNightMultiplier,
      overtimeHolidayMultiplier:
          overtimeHolidayMultiplier ?? this.overtimeHolidayMultiplier,
      sickLeaveDeductionRate:
          sickLeaveDeductionRate ?? this.sickLeaveDeductionRate,
      workingDaysPerMonth: workingDaysPerMonth,
      hoursPerDay: hoursPerDay,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'employeeInsuranceRate': employeeInsuranceRate,
      'employerInsuranceRate': employerInsuranceRate,
      'minInsurableWage': minInsurableWage,
      'maxInsurableWage': maxInsurableWage,
      'annualPersonalExemption': annualPersonalExemption,
      'zeroTaxBracketLimit': zeroTaxBracketLimit,
      'overtimeDayMultiplier': overtimeDayMultiplier,
      'overtimeNightMultiplier': overtimeNightMultiplier,
      'overtimeHolidayMultiplier': overtimeHolidayMultiplier,
      'sickLeaveDeductionRate': sickLeaveDeductionRate,
      'workingDaysPerMonth': workingDaysPerMonth,
      'hoursPerDay': hoursPerDay,
    };
  }
}

extension on double {
  double letOrDefault(double fallback) => this > 0 ? this : fallback;
}

class _TaxCalculationResult {
  final double annualTaxableIncome;
  final double annualTax;
  final double monthlyTax;

  const _TaxCalculationResult({
    required this.annualTaxableIncome,
    required this.annualTax,
    required this.monthlyTax,
  });
}

class _PayrollRecord {
  final _EmployeeModel employee;
  final double dailyWage;
  final double hourlyWage;
  final double overtimeHours;
  final double overtimePay;
  final double bonuses;
  final double grossEarnings;
  final double insurableSalary;
  final double employeeInsurance;
  final double employerInsurance;
  final double annualTaxableIncome;
  final double monthlyTax;
  final double lateMinutes;
  final double lateDeduction;
  final double absenceDays;
  final double absenceDeduction;
  final double sickLeaveDays;
  final double sickLeaveDeduction;
  final double unpaidLeaveDays;
  final double unpaidLeaveDeduction;
  final double loanInstallment;
  final List<String> loanLabels;
  final double penaltiesAmount;
  final double penaltiesDays;
  final double totalDeductions;
  final double netSalary;

  const _PayrollRecord({
    required this.employee,
    required this.dailyWage,
    required this.hourlyWage,
    required this.overtimeHours,
    required this.overtimePay,
    required this.bonuses,
    required this.grossEarnings,
    required this.insurableSalary,
    required this.employeeInsurance,
    required this.employerInsurance,
    required this.annualTaxableIncome,
    required this.monthlyTax,
    required this.lateMinutes,
    required this.lateDeduction,
    required this.absenceDays,
    required this.absenceDeduction,
    required this.sickLeaveDays,
    required this.sickLeaveDeduction,
    required this.unpaidLeaveDays,
    required this.unpaidLeaveDeduction,
    required this.loanInstallment,
    required this.loanLabels,
    required this.penaltiesAmount,
    required this.penaltiesDays,
    required this.totalDeductions,
    required this.netSalary,
  });
}

class _PayslipLine {
  final String label;
  final String value;
  final bool isBold;
  final String? note;

  const _PayslipLine(
    this.label,
    this.value, {
    this.isBold = false,
    this.note,
  });
}
