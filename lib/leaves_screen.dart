import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

/// شرائح رصيد الإجازات السنوية وفقاً لقانون العمل المصري
enum LeaveTier {
  firstYear(
    key: 'first_year',
    days: 15,
    title: 'السنة الأولى',
    description: '15 يوماً (لمن أتم 6 أشهر)',
  ),
  oneYearPlus(
    key: 'one_year_plus',
    days: 21,
    title: 'أتم سنة كاملة',
    description: '21 يوماً سنوياً',
  ),
  tenYearsOrFiftyPlus(
    key: 'ten_years_or_fifty',
    days: 30,
    title: '10 سنوات أو سن +50',
    description: '30 يوماً سنوياً',
  ),
  disability(
    key: 'disability',
    days: 45,
    title: 'ذوي الإعاقة',
    description: '45 يوماً سنوياً',
  );

  const LeaveTier({
    required this.key,
    required this.days,
    required this.title,
    required this.description,
  });

  final String key;
  final int days;
  final String title;
  final String description;

  static LeaveTier fromKey(String? key) {
    return LeaveTier.values.firstWhere(
      (tier) => tier.key == key,
      orElse: () => LeaveTier.oneYearPlus,
    );
  }
}

/// أنواع الإجازات المتاحة
enum LeaveType {
  regular(
    key: 'regular',
    label: 'اعتيادي',
    deductsFromAnnual: true,
    color: Color(0xFF1E40AF),
    icon: Icons.beach_access_rounded,
  ),
  casual(
    key: 'casual',
    label: 'عارضة',
    deductsFromAnnual: true,
    color: Color(0xFFD97706),
    icon: Icons.flash_on_rounded,
  ),
  sick(
    key: 'sick',
    label: 'مرضي',
    deductsFromAnnual: false,
    color: Color(0xFFDC2626),
    icon: Icons.local_hospital_rounded,
  ),
  maternity(
    key: 'maternity',
    label: 'وضع',
    deductsFromAnnual: false,
    color: Color(0xFF7C3AED),
    icon: Icons.child_friendly_rounded,
  ),
  hajj(
    key: 'hajj',
    label: 'حج',
    deductsFromAnnual: false,
    color: Color(0xFF059669),
    icon: Icons.mosque_rounded,
  ),
  official(
    key: 'official',
    label: 'إجازة رسمية مدفوعة الأجر',
    deductsFromAnnual: false,
    color: Color(0xFF0F172A),
    icon: Icons.event_available_rounded,
  );

  const LeaveType({
    required this.key,
    required this.label,
    required this.deductsFromAnnual,
    required this.color,
    required this.icon,
  });

  final String key;
  final String label;
  final bool deductsFromAnnual;
  final Color color;
  final IconData icon;

  static LeaveType fromString(String? value) {
    if (value == null) return LeaveType.regular;
    for (final type in LeaveType.values) {
      if (type.key == value || type.label == value) {
        return type;
      }
    }
    return LeaveType.regular;
  }
}

/// نموذج الموظف المقروء من SharedPreferences
class _EmployeeItem {
  final String id;
  final String name;
  final String department;
  final String jobTitle;
  final LeaveTier defaultTier;

  const _EmployeeItem({
    required this.id,
    required this.name,
    required this.department,
    required this.jobTitle,
    required this.defaultTier,
  });

  factory _EmployeeItem.fromJson(Map<String, dynamic> json, int index) {
    final rawId =
        json['id'] ?? json['empId'] ?? json['code'] ?? 'emp_$index';
    final rawName =
        json['name'] ?? json['fullName'] ?? json['employeeName'] ?? 'موظف ${index + 1}';
    final rawDept =
        json['department'] ?? json['dept'] ?? json['section'] ?? '';
    final rawJob =
        json['jobTitle'] ?? json['position'] ?? json['title'] ?? '';
    final rawTier = json['leaveTier']?.toString();

    return _EmployeeItem(
      id: rawId.toString(),
      name: rawName.toString(),
      department: rawDept.toString(),
      jobTitle: rawJob.toString(),
      defaultTier: LeaveTier.fromKey(rawTier),
    );
  }
}

/// نموذج سجل الإجازة المحفوظ بصيغة JSON
class _LeaveRecord {
  final String id;
  final String employeeId;
  final String employeeName;
  final String department;
  final LeaveType leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final int year;
  final double payPercentage;
  final double deductionPercentage;
  final String notes;
  final DateTime createdAt;

  const _LeaveRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.department,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.year,
    required this.payPercentage,
    required this.deductionPercentage,
    required this.notes,
    required this.createdAt,
  });

  factory _LeaveRecord.fromJson(Map<String, dynamic> json) {
    final parsedStart =
        DateTime.tryParse(json['startDate']?.toString() ?? '') ??
            DateTime.now();
    final daysCount = int.tryParse(json['days']?.toString() ?? '1') ?? 1;
    final parsedEnd =
        DateTime.tryParse(json['endDate']?.toString() ?? '') ??
            parsedStart.add(Duration(days: daysCount > 0 ? daysCount - 1 : 0));
    final payPct =
        double.tryParse(json['payPercentage']?.toString() ?? '100') ?? 100.0;
    final dedPct =
        double.tryParse(json['deductionPercentage']?.toString() ?? '') ??
            (100.0 - payPct).clamp(0.0, 100.0);

    return _LeaveRecord(
      id: json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      employeeId: json['employeeId']?.toString() ?? '',
      employeeName: json['employeeName']?.toString() ?? 'موظف',
      department: json['department']?.toString() ?? '',
      leaveType: LeaveType.fromString(
        json['leaveTypeKey']?.toString() ?? json['leaveType']?.toString(),
      ),
      startDate: parsedStart,
      endDate: parsedEnd,
      days: daysCount,
      year: int.tryParse(json['year']?.toString() ?? '') ?? parsedStart.year,
      payPercentage: payPct,
      deductionPercentage: dedPct,
      notes: json['notes']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'department': department,
      'leaveType': leaveType.label,
      'leaveTypeKey': leaveType.key,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'days': days,
      'year': year,
      'payPercentage': payPercentage,
      'deductionPercentage': deductionPercentage,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

/// ملخص حساب رصيد الموظف السنوي
class _EmployeeLeaveBalance {
  final LeaveTier tier;
  final int totalAnnual;
  final int casualEntitlement;
  final int regularEntitlement;
  final int usedCasual;
  final int usedRegular;
  final int otherLeavesDays;

  const _EmployeeLeaveBalance({
    required this.tier,
    required this.totalAnnual,
    required this.casualEntitlement,
    required this.regularEntitlement,
    required this.usedCasual,
    required this.usedRegular,
    required this.otherLeavesDays,
  });

  int get remainingCasual => casualEntitlement - usedCasual;
  int get remainingRegular => regularEntitlement - usedRegular;
  int get totalUsedAnnual => usedCasual + usedRegular;
  int get totalRemainingAnnual => totalAnnual - totalUsedAnnual;
}

class LeavesScreen extends StatefulWidget {
  const LeavesScreen({super.key});

  @override
  State<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends State<LeavesScreen> {
  // مفاتيح التخزين المحلي
  static const String _employeesPrefsKey = 'hr_employees_list';
  static const String _leavesLogsPrefsKey = 'hr_leaves_logs';
  static const String _employeeTiersPrefsKey = 'hr_leaves_employee_tiers';

  // ألوان الهوية البصرية لـ Smart HR ERP
  static const Color _navyColor = Color(0xFF0F172A);
  static const Color _blueColor = Color(0xFF1E40AF);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _mutedTextColor = Color(0xFF64748B);

  // حد الإجازة العارضة وفقاً لقانون العمل المصري
  static const int _maxCasualPerYear = 7;
  static const int _maxCasualPerRequest = 2;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _daysController = TextEditingController(text: '1');
  final TextEditingController _sickPayController =
      TextEditingController(text: '75');
  final TextEditingController _notesController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  List<_EmployeeItem> _employees = [];
  List<_LeaveRecord> _leavesLogs = [];
  Map<String, LeaveTier> _employeeTiers = {};

  // بيانات النموذج والموظف المحدد
  String? _selectedEmployeeId;
  LeaveType _selectedLeaveType = LeaveType.regular;
  DateTime _selectedStartDate = DateTime.now();
  double _sickPayPercentage = 75.0;

  // فلاتر السجل
  String? _filterEmployeeId;
  LeaveType? _filterLeaveType;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _daysController.dispose();
    _sickPayController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. قراءة قائمة الموظفين من hr_employees_list
      final employeesJsonString = prefs.getString(_employeesPrefsKey);
      final List<_EmployeeItem> loadedEmployees = [];
      if (employeesJsonString != null && employeesJsonString.trim().isNotEmpty) {
        final decoded = jsonDecode(employeesJsonString);
        if (decoded is List) {
          for (int i = 0; i < decoded.length; i++) {
            final item = decoded[i];
            if (item is Map) {
              loadedEmployees.add(
                _EmployeeItem.fromJson(Map<String, dynamic>.from(item), i),
              );
            }
          }
        }
      }

      // 2. قراءة الشرائح القانونية المحفوظة للموظفين
      final tiersJsonString = prefs.getString(_employeeTiersPrefsKey);
      final Map<String, LeaveTier> loadedTiers = {};
      if (tiersJsonString != null && tiersJsonString.trim().isNotEmpty) {
        final decodedTiers = jsonDecode(tiersJsonString);
        if (decodedTiers is Map) {
          decodedTiers.forEach((key, value) {
            loadedTiers[key.toString()] = LeaveTier.fromKey(value?.toString());
          });
        }
      }

      // 3. قراءة سجل الإجازات من hr_leaves_logs
      final logsJsonString = prefs.getString(_leavesLogsPrefsKey);
      final List<_LeaveRecord> loadedLogs = [];
      if (logsJsonString != null && logsJsonString.trim().isNotEmpty) {
        final decodedLogs = jsonDecode(logsJsonString);
        if (decodedLogs is List) {
          for (final item in decodedLogs) {
            if (item is Map) {
              loadedLogs.add(
                _LeaveRecord.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      }
      loadedLogs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (!mounted) return;
      setState(() {
        _employees = loadedEmployees;
        _employeeTiers = loadedTiers;
        _leavesLogs = loadedLogs;

        if (_employees.isNotEmpty) {
          final exists = _employees.any((e) => e.id == _selectedEmployeeId);
          if (!exists) {
            _selectedEmployeeId = _employees.first.id;
          }
        } else {
          _selectedEmployeeId = null;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnackBar('حدث خطأ أثناء قراءة البيانات: $e', isError: true);
    }
  }

  Future<void> _saveLeavesLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_leavesLogs.map((e) => e.toJson()).toList());
    await prefs.setString(_leavesLogsPrefsKey, encoded);
  }

  Future<void> _saveEmployeeTier(String employeeId, LeaveTier tier) async {
    setState(() {
      _employeeTiers[employeeId] = tier;
    });
    final prefs = await SharedPreferences.getInstance();
    final Map<String, String> serialized = {
      for (final entry in _employeeTiers.entries) entry.key: entry.value.key,
    };
    await prefs.setString(_employeeTiersPrefsKey, jsonEncode(serialized));
  }

  _EmployeeItem? get _selectedEmployee {
    if (_selectedEmployeeId == null) return null;
    for (final emp in _employees) {
      if (emp.id == _selectedEmployeeId) return emp;
    }
    return null;
  }

  LeaveTier _getTierForEmployee(_EmployeeItem employee) {
    return _employeeTiers[employee.id] ?? employee.defaultTier;
  }

  _EmployeeLeaveBalance _calculateBalance(String employeeId, int year) {
    final emp = _employees.firstWhere(
      (e) => e.id == employeeId,
      orElse: () => const _EmployeeItem(
        id: '',
        name: '',
        department: '',
        jobTitle: '',
        defaultTier: LeaveTier.oneYearPlus,
      ),
    );
    final tier = _employeeTiers[employeeId] ?? emp.defaultTier;
    final totalAnnual = tier.days;
    final casualEntitlement = _maxCasualPerYear;
    final regularEntitlement = totalAnnual - casualEntitlement;

    int usedCasual = 0;
    int usedRegular = 0;
    int otherLeavesDays = 0;

    for (final log in _leavesLogs) {
      if (log.employeeId == employeeId && log.year == year) {
        if (log.leaveType == LeaveType.casual) {
          usedCasual += log.days;
        } else if (log.leaveType == LeaveType.regular) {
          usedRegular += log.days;
        } else {
          otherLeavesDays += log.days;
        }
      }
    }

    return _EmployeeLeaveBalance(
      tier: tier,
      totalAnnual: totalAnnual,
      casualEntitlement: casualEntitlement,
      regularEntitlement: regularEntitlement,
      usedCasual: usedCasual,
      usedRegular: usedRegular,
      otherLeavesDays: otherLeavesDays,
    );
  }

  int get _enteredDays => int.tryParse(_daysController.text.trim()) ?? 0;

  /// التحقق التلقائي من الرصيد والشروط القانونية
  String? _validateLeaveAgainstBalance() {
    final employee = _selectedEmployee;
    if (employee == null) return null;

    final days = _enteredDays;
    if (days <= 0) return null;

    final balance = _calculateBalance(employee.id, _selectedStartDate.year);

    if (_selectedLeaveType == LeaveType.casual) {
      if (days > _maxCasualPerRequest) {
        return 'لا يجوز أن تتجاوز الإجازة العارضة يومين في المرة الواحدة وفقاً لقانون العمل المصري.';
      }
      if (days > balance.remainingCasual) {
        final available =
            balance.remainingCasual < 0 ? 0 : balance.remainingCasual;
        return 'رصيد الإجازة العارضة غير كافٍ لعام ${_selectedStartDate.year} (المتاح: ${_formatDays(available)} من أصل $_maxCasualPerYear أيام).';
      }
    } else if (_selectedLeaveType == LeaveType.regular) {
      if (days > balance.remainingRegular) {
        final available =
            balance.remainingRegular < 0 ? 0 : balance.remainingRegular;
        return 'رصيد الإجازة الاعتيادية غير كافٍ لعام ${_selectedStartDate.year} (المتاح: ${_formatDays(available)} من أصل ${balance.regularEntitlement} يوماً).';
      }
    }
    return null;
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _blueColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: _navyColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedStartDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _submitLeave() async {
    final employee = _selectedEmployee;
    if (employee == null) {
      _showAlertDialog(
        title: 'تنبيه',
        message: 'يرجى اختيار الموظف أولاً قبل تسجيل الإجازة.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final days = _enteredDays;
    final balanceError = _validateLeaveAgainstBalance();
    if (balanceError != null) {
      await _showAlertDialog(
        title: 'تجاوز الرصيد المسموح',
        message: balanceError,
        isWarning: true,
      );
      return;
    }

    double payPct = 100.0;
    if (_selectedLeaveType == LeaveType.sick) {
      payPct = double.tryParse(_sickPayController.text.trim()) ?? _sickPayPercentage;
      if (payPct < 0 || payPct > 100) {
        _showSnackBar('نسبة الأجر المستحق يجب أن تكون بين 0% و 100%', isError: true);
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final startDate = DateTime(
        _selectedStartDate.year,
        _selectedStartDate.month,
        _selectedStartDate.day,
      );
      final endDate = startDate.add(Duration(days: days - 1));
      final deductionPct = (100.0 - payPct).clamp(0.0, 100.0);

      final newRecord = _LeaveRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        employeeId: employee.id,
        employeeName: employee.name,
        department: employee.department,
        leaveType: _selectedLeaveType,
        startDate: startDate,
        endDate: endDate,
        days: days,
        year: startDate.year,
        payPercentage: payPct,
        deductionPercentage: deductionPct,
        notes: _notesController.text.trim(),
        createdAt: DateTime.now(),
      );

      setState(() {
        _leavesLogs.insert(0, newRecord);
        _daysController.text = '1';
        _notesController.clear();
      });

      await _saveLeavesLogs();

      if (!mounted) return;
      _showSnackBar('تم تسجيل الإجازة بنجاح وتحديث الرصيد تلقائياً');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('تعذر حفظ الإجازة: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmAndDeleteLeave(_LeaveRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(Icons.delete_forever_rounded, color: Color(0xFFDC2626)),
                SizedBox(width: 8),
                Text(
                  'تأكيد حذف الإجازة',
                  style: TextStyle(
                    color: _navyColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: Text(
              'هل أنت متأكد من حذف إجازة (${record.leaveType.label}) للموظف "${record.employeeName}" لمدة ${_formatDays(record.days)}؟\n'
              'سيتم إعادة الرصيد تلقائياً إلى حساب الموظف.',
              style: const TextStyle(height: 1.5, color: Color(0xFF334155)),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(color: _mutedTextColor),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('حذف وإعادة الرصيد'),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      _leavesLogs.removeWhere((item) => item.id == record.id);
    });
    await _saveLeavesLogs();

    if (!mounted) return;
    _showSnackBar('تم حذف سجل الإجازة وإعادة الرصيد بنجاح');
  }

  Future<void> _showAlertDialog({
    required String title,
    required String message,
    bool isWarning = false,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  isWarning
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
                  color: isWarning ? const Color(0xFFDC2626) : _blueColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: _navyColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF334155),
                height: 1.5,
                fontSize: 14,
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blueColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('yyyy/MM/dd').format(date);
  }

  String _arabicWeekday(DateTime date) {
    const days = {
      DateTime.saturday: 'السبت',
      DateTime.sunday: 'الأحد',
      DateTime.monday: 'الإثنين',
      DateTime.tuesday: 'الثلاثاء',
      DateTime.wednesday: 'الأربعاء',
      DateTime.thursday: 'الخميس',
      DateTime.friday: 'الجمعة',
    };
    return days[date.weekday] ?? '';
  }

  String _formatDays(int days) {
    if (days == 1) return 'يوم واحد';
    if (days == 2) return 'يومان';
    if (days >= 3 && days <= 10) return '$days أيام';
    return '$days يوماً';
  }

  List<_LeaveRecord> get _filteredLogs {
    return _leavesLogs.where((log) {
      if (_filterEmployeeId != null && log.employeeId != _filterEmployeeId) {
        return false;
      }
      if (_filterLeaveType != null && log.leaveType != _filterLeaveType) {
        return false;
      }
      return true;
    }).toList();
  }

  /// تجميع قائمة الموظفين للفلتر (تشمل الحاليين وأي موظف له سجل قديم)
  List<MapEntry<String, String>> get _filterEmployeeOptions {
    final Map<String, String> map = {};
    for (final emp in _employees) {
      map[emp.id] = emp.name;
    }
    for (final log in _leavesLogs) {
      map.putIfAbsent(log.employeeId, () => log.employeeName);
    }
    return map.entries.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _navyColor,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة الإجازات والأرصدة',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Smart HR ERP • قانون العمل المصري',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث البيانات',
              onPressed: _loadInitialData,
              icon: const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: _blueColor),
                    SizedBox(height: 12),
                    Text(
                      'جاري تحميل بيانات الموظفين وسجل الإجازات...',
                      style: TextStyle(color: _mutedTextColor),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                color: _blueColor,
                onRefresh: _loadInitialData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1050),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_employees.isEmpty) _buildNoEmployeesBanner(),
                          if (_employees.isNotEmpty) ...[
                            _buildBalanceCard(),
                            const SizedBox(height: 16),
                            _buildLeaveFormCard(),
                            const SizedBox(height: 16),
                          ],
                          _buildLeavesHistoryCard(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildNoEmployeesBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _blueColor.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              size: 36,
              color: _blueColor,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'لا يوجد موظفون مسجلون حالياً',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _navyColor,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'لم يتم العثور على موظفين محفوظين في النظام (hr_employees_list).\nيرجى إضافة موظف من شاشة شؤون الموظفين ثم الضغط على تحديث.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor, height: 1.5),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _blueColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _loadInitialData,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('تحديث القائمة'),
          ),
        ],
      ),
    );
  }

  /// بطاقة عرض وحساب رصيد الإجازات السنوية للموظف المحدد
  Widget _buildBalanceCard() {
    final employee = _selectedEmployee!;
    final year = _selectedStartDate.year;
    final balance = _calculateBalance(employee.id, year);
    final selectedTier = _getTierForEmployee(employee);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ترويسة البطاقة واختيار الموظف
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _navyColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'بطاقة رصيد الإجازات السنوية ($year)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _navyColor,
                      ),
                    ),
                    Text(
                      employee.department.isNotEmpty
                          ? '${employee.name} • ${employee.department}'
                          : employee.name,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _mutedTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _blueColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'الرصيد المستحق: ${balance.totalAnnual} يوم',
                  style: const TextStyle(
                    color: _blueColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // اختيار الموظف السريع لعرض رصيده
          DropdownButtonFormField<String>(
            value: _selectedEmployeeId,
            decoration: _inputDecoration(
              label: 'الموظف المحدد',
              icon: Icons.person_outline_rounded,
            ),
            items: _employees.map((emp) {
              final subtitle =
                  emp.department.isNotEmpty ? ' (${emp.department})' : '';
              return DropdownMenuItem<String>(
                value: emp.id,
                child: Text(
                  '${emp.name}$subtitle',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedEmployeeId = value);
              }
            },
          ),
          const SizedBox(height: 16),

          // اختيار الشريحة القانونية للموظف
          const Text(
            'الشريحة القانونية للرصيد السنوي (قانون العمل المصري):',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _navyColor,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: LeaveTier.values.map((tier) {
              final isSelected = selectedTier == tier;
              return ChoiceChip(
                selected: isSelected,
                onSelected: (_) => _saveEmployeeTier(employee.id, tier),
                selectedColor: _blueColor,
                backgroundColor: _bgColor,
                side: BorderSide(
                  color: isSelected ? _blueColor : _borderColor,
                ),
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tier.days} يوم - ${tier.title}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : _navyColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(
            'الشريحة الحالية: ${selectedTier.description} — تُقسم تلقائياً إلى 7 أيام عارضة و ${balance.regularEntitlement} يوماً اعتيادياً.',
            style: const TextStyle(fontSize: 12, color: _mutedTextColor),
          ),
          const SizedBox(height: 16),

          // ملخص الأرصدة (اعتيادي / عارضة / إجمالي المتبقي)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 640;
              final regularCard = _buildBalanceSubCard(
                title: 'الإجازة الاعتيادية',
                subtitle: 'باقي الرصيد السنوي',
                entitlement: balance.regularEntitlement,
                used: balance.usedRegular,
                remaining: balance.remainingRegular,
                accentColor: _blueColor,
                icon: LeaveType.regular.icon,
              );
              final casualCard = _buildBalanceSubCard(
                title: 'الإجازة العارضة',
                subtitle: 'بحد أقصى يومين في المرة',
                entitlement: balance.casualEntitlement,
                used: balance.usedCasual,
                remaining: balance.remainingCasual,
                accentColor: const Color(0xFFD97706),
                icon: LeaveType.casual.icon,
              );
              final totalCard = _buildBalanceSubCard(
                title: 'إجمالي الرصيد السنوي',
                subtitle: 'شامل الاعتيادي والعارضة',
                entitlement: balance.totalAnnual,
                used: balance.totalUsedAnnual,
                remaining: balance.totalRemainingAnnual,
                accentColor: _navyColor,
                icon: Icons.pie_chart_rounded,
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: totalCard),
                    const SizedBox(width: 12),
                    Expanded(child: regularCard),
                    const SizedBox(width: 12),
                    Expanded(child: casualCard),
                  ],
                );
              }
              return Column(
                children: [
                  totalCard,
                  const SizedBox(height: 10),
                  regularCard,
                  const SizedBox(height: 10),
                  casualCard,
                ],
              );
            },
          ),

          if (balance.otherLeavesDays > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _borderColor),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: _mutedTextColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'إجازات أخرى مسجلة لعام $year (مرضي / وضع / حج / رسمية): ${_formatDays(balance.otherLeavesDays)} — لا تخصم من الرصيد السنوي.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBalanceSubCard({
    required String title,
    required String subtitle,
    required int entitlement,
    required int used,
    required int remaining,
    required Color accentColor,
    required IconData icon,
  }) {
    final progress =
        entitlement > 0 ? (used / entitlement).clamp(0.0, 1.0) : 0.0;
    final safeRemaining = remaining < 0 ? 0 : remaining;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: _navyColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11.5, color: _mutedTextColor),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المتبقي: $safeRemaining',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: remaining <= 0 ? const Color(0xFFDC2626) : accentColor,
                ),
              ),
              Text(
                'مستهلك $used / $entitlement',
                style: const TextStyle(
                  fontSize: 12,
                  color: _mutedTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation<Color>(
                remaining < 0 ? const Color(0xFFDC2626) : accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// نموذج تسجيل إجازة جديدة
  Widget _buildLeaveFormCard() {
    final days = _enteredDays;
    final endDate = _selectedStartDate.add(
      Duration(days: days > 0 ? days - 1 : 0),
    );
    final balanceWarning = _validateLeaveAgainstBalance();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _blueColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.add_task_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تسجيل إجازة جديدة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _navyColor,
                      ),
                    ),
                    Text(
                      'يتم التحقق من الرصيد والخصم تلقائياً عند الحفظ',
                      style: TextStyle(fontSize: 12.5, color: _mutedTextColor),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // اختيار الموظف ونوع الإجازة
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;
                final employeeField = DropdownButtonFormField<String>(
                  value: _selectedEmployeeId,
                  decoration: _inputDecoration(
                    label: 'الموظف',
                    icon: Icons.badge_outlined,
                  ),
                  items: _employees.map((emp) {
                    return DropdownMenuItem<String>(
                      value: emp.id,
                      child: Text(
                        emp.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedEmployeeId = value);
                    }
                  },
                );

                final leaveTypeField = DropdownButtonFormField<LeaveType>(
                  value: _selectedLeaveType,
                  decoration: _inputDecoration(
                    label: 'نوع الإجازة',
                    icon: Icons.category_outlined,
                  ),
                  items: LeaveType.values.map((type) {
                    return DropdownMenuItem<LeaveType>(
                      value: type,
                      child: Row(
                        children: [
                          Icon(type.icon, size: 18, color: type.color),
                          const SizedBox(width: 8),
                          Text(type.label),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedLeaveType = value);
                    }
                  },
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: employeeField),
                      const SizedBox(width: 12),
                      Expanded(child: leaveTypeField),
                    ],
                  );
                }
                return Column(
                  children: [
                    employeeField,
                    const SizedBox(height: 12),
                    leaveTypeField,
                  ],
                );
              },
            ),
            const SizedBox(height: 14),

            // تاريخ البداية وعدد الأيام
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;

                final datePickerField = InkWell(
                  onTap: _pickStartDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: _inputDecoration(
                      label: 'تاريخ بداية الإجازة',
                      icon: Icons.calendar_today_rounded,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_arabicWeekday(_selectedStartDate)}، ${_formatDate(_selectedStartDate)}',
                          style: const TextStyle(
                            color: _navyColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const Icon(
                          Icons.edit_calendar_rounded,
                          size: 18,
                          color: _blueColor,
                        ),
                      ],
                    ),
                  ),
                );

                final daysField = TextFormField(
                  controller: _daysController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDecoration(
                    label: 'عدد الأيام',
                    icon: Icons.timelapse_rounded,
                    suffixText: days > 0 ? 'تنتهي ${_formatDate(endDate)}' : null,
                  ),
                  validator: (value) {
                    final parsed = int.tryParse((value ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'يرجى إدخال عدد أيام صحيح أكبر من صفر';
                    }
                    if (parsed > 365) {
                      return 'عدد الأيام غير منطقي';
                    }
                    return null;
                  },
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: datePickerField),
                      const SizedBox(width: 12),
                      Expanded(child: daysField),
                    ],
                  );
                }
                return Column(
                  children: [
                    datePickerField,
                    const SizedBox(height: 12),
                    daysField,
                  ],
                );
              },
            ),

            // قسم نسبة الأجر المستحق في حالة الإجازة المرضية
            if (_selectedLeaveType == LeaveType.sick) ...[
              const SizedBox(height: 14),
              _buildSickLeavePaySection(),
            ],

            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: _inputDecoration(
                label: 'ملاحظات (اختياري)',
                icon: Icons.notes_rounded,
              ),
            ),

            // تنبيه فوري عند تجاوز الرصيد أو الحد القانوني
            if (balanceWarning != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        balanceWarning,
                        style: const TextStyle(
                          color: Color(0xFF991B1B),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      balanceWarning != null ? const Color(0xFF94A3B8) : _blueColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSaving ? null : _submitLeave,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  _isSaving ? 'جاري التسجيل...' : 'تسجيل الإجازة وحفظها',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// قسم تحديد نسبة الأجر المستحق للإجازة المرضية لحساب مسير الرواتب
  Widget _buildSickLeavePaySection() {
    final currentPct =
        double.tryParse(_sickPayController.text.trim()) ?? _sickPayPercentage;
    final deductionPct = (100.0 - currentPct).clamp(0.0, 100.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFECDD3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.medical_information_outlined,
                color: Color(0xFFDC2626),
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'نسبة الأجر المستحق للإجازة المرضية (التأمين الصحي / القانون)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9F1239),
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [75.0, 85.0, 100.0].map((pct) {
              final isSelected = currentPct == pct;
              return ChoiceChip(
                selected: isSelected,
                onSelected: (_) {
                  setState(() {
                    _sickPayPercentage = pct;
                    _sickPayController.text = pct.toInt().toString();
                  });
                },
                selectedColor: const Color(0xFFDC2626),
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isSelected
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFFDA4AF),
                ),
                label: Text(
                  'أجر ${pct.toInt()}%',
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF9F1239),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _sickPayController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (val) {
                    setState(() {
                      _sickPayPercentage = double.tryParse(val.trim()) ?? 75.0;
                    });
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    labelText: 'نسبة الأجر المستحق (%)',
                    suffixText: '%',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  validator: (val) {
                    if (_selectedLeaveType != LeaveType.sick) return null;
                    final parsed = double.tryParse((val ?? '').trim());
                    if (parsed == null || parsed < 0 || parsed > 100) {
                      return 'أدخل نسبة بين 0 و 100';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECDD3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الخصم في مسير الرواتب',
                      style: TextStyle(fontSize: 11, color: _mutedTextColor),
                    ),
                    Text(
                      '${deductionPct.toStringAsFixed(deductionPct % 1 == 0 ? 0 : 1)}%',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// سجل الإجازات مع الفلترة والحذف
  Widget _buildLeavesHistoryCard() {
    final filtered = _filteredLogs;
    final hasActiveFilters =
        _filterEmployeeId != null || _filterLeaveType != null;
    final employeeOptions = _filterEmployeeOptions;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withAlpha(10),
            blurRadius: 12,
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
                  color: _navyColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.history_edu_rounded,
                  color: _navyColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سجل الإجازات (${filtered.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _navyColor,
                      ),
                    ),
                    const Text(
                      'عرض وفلترة السجلات مع إمكانية الحذف وإعادة الرصيد',
                      style: TextStyle(fontSize: 12.5, color: _mutedTextColor),
                    ),
                  ],
                ),
              ),
              if (hasActiveFilters)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _filterEmployeeId = null;
                      _filterLeaveType = null;
                    });
                  },
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                  label: const Text('مسح الفلتر'),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // أدوات الفلترة
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;
              final empFilter = DropdownButtonFormField<String?>(
                value: employeeOptions.any((e) => e.key == _filterEmployeeId)
                    ? _filterEmployeeId
                    : null,
                decoration: _inputDecoration(
                  label: 'فلترة بالموظف',
                  icon: Icons.person_search_rounded,
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('جميع الموظفين'),
                  ),
                  ...employeeOptions.map(
                    (entry) => DropdownMenuItem<String?>(
                      value: entry.key,
                      child: Text(
                        entry.value,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _filterEmployeeId = val),
              );

              final typeFilter = DropdownButtonFormField<LeaveType?>(
                value: _filterLeaveType,
                decoration: _inputDecoration(
                  label: 'فلترة بنوع الإجازة',
                  icon: Icons.filter_list_rounded,
                ),
                items: [
                  const DropdownMenuItem<LeaveType?>(
                    value: null,
                    child: Text('جميع الأنواع'),
                  ),
                  ...LeaveType.values.map(
                    (type) => DropdownMenuItem<LeaveType?>(
                      value: type,
                      child: Text(type.label),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _filterLeaveType = val),
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: empFilter),
                    const SizedBox(width: 12),
                    Expanded(child: typeFilter),
                  ],
                );
              }
              return Column(
                children: [
                  empFilter,
                  const SizedBox(height: 10),
                  typeFilter,
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              decoration: BoxDecoration(
                color: _bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderColor),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_busy_rounded,
                    size: 40,
                    color: _mutedTextColor,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasActiveFilters
                        ? 'لا توجد إجازات مطابقة للفلتر المحدد'
                        : 'لا توجد إجازات مسجلة حتى الآن',
                    style: const TextStyle(
                      color: _mutedTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final record = filtered[index];
                return _buildLeaveLogTile(record);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLeaveLogTile(_LeaveRecord record) {
    final typeColor = record.leaveType.color;
    final dateText = record.days == 1
        ? _formatDate(record.startDate)
        : 'من ${_formatDate(record.startDate)} إلى ${_formatDate(record.endDate)}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: typeColor.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(record.leaveType.icon, color: typeColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      record.employeeName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: _navyColor,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: typeColor.withAlpha(22),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.leaveType.label,
                        style: TextStyle(
                          color: typeColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _navyColor.withAlpha(15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _formatDays(record.days),
                        style: const TextStyle(
                          color: _navyColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.date_range_rounded,
                      size: 15,
                      color: _mutedTextColor,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        dateText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF334155),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if (record.leaveType == LeaveType.sick) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Text(
                      'نسبة الأجر المستحق: ${record.payPercentage.toStringAsFixed(record.payPercentage % 1 == 0 ? 0 : 1)}% '
                      '(خصم للرواتب: ${record.deductionPercentage.toStringAsFixed(record.deductionPercentage % 1 == 0 ? 0 : 1)}%)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF9F1239),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (record.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'ملاحظات: ${record.notes}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _mutedTextColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'حذف الإجازة وإعادة الرصيد',
            onPressed: () => _confirmAndDeleteLeave(record),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFDC2626),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? suffixText,
  }) {
    return InputDecoration(
      labelText: label,
      suffixText: suffixText,
      prefixIcon: Icon(icon, color: _blueColor, size: 20),
      filled: true,
      fillColor: _bgColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _blueColor, width: 1.5),
      ),
    );
  }
}
