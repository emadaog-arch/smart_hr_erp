import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ألوان الهوية البصرية المتوافقة مع نظام Smart HR ERP
class _EmpColors {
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

/// نموذج مسوغات التعيين
class HiringDocumentsModel {
  final bool hasNationalIdCopy;
  final bool hasQualificationOriginal;
  final bool hasBirthCertificate;
  final bool hasCriminalRecord;
  final bool hasMilitaryStatus;
  final bool hasInsuranceFormS1;

  const HiringDocumentsModel({
    this.hasNationalIdCopy = false,
    this.hasQualificationOriginal = false,
    this.hasBirthCertificate = false,
    this.hasCriminalRecord = false,
    this.hasMilitaryStatus = false,
    this.hasInsuranceFormS1 = false,
  });

  bool get isComplete =>
      hasNationalIdCopy &&
      hasQualificationOriginal &&
      hasBirthCertificate &&
      hasCriminalRecord &&
      hasMilitaryStatus &&
      hasInsuranceFormS1;

  int get completedCount {
    int count = 0;
    if (hasNationalIdCopy) count++;
    if (hasQualificationOriginal) count++;
    if (hasBirthCertificate) count++;
    if (hasCriminalRecord) count++;
    if (hasMilitaryStatus) count++;
    if (hasInsuranceFormS1) count++;
    return count;
  }

  HiringDocumentsModel copyWith({
    bool? hasNationalIdCopy,
    bool? hasQualificationOriginal,
    bool? hasBirthCertificate,
    bool? hasCriminalRecord,
    bool? hasMilitaryStatus,
    bool? hasInsuranceFormS1,
  }) {
    return HiringDocumentsModel(
      hasNationalIdCopy: hasNationalIdCopy ?? this.hasNationalIdCopy,
      hasQualificationOriginal:
          hasQualificationOriginal ?? this.hasQualificationOriginal,
      hasBirthCertificate: hasBirthCertificate ?? this.hasBirthCertificate,
      hasCriminalRecord: hasCriminalRecord ?? this.hasCriminalRecord,
      hasMilitaryStatus: hasMilitaryStatus ?? this.hasMilitaryStatus,
      hasInsuranceFormS1: hasInsuranceFormS1 ?? this.hasInsuranceFormS1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hasNationalIdCopy': hasNationalIdCopy,
      'hasQualificationOriginal': hasQualificationOriginal,
      'hasBirthCertificate': hasBirthCertificate,
      'hasCriminalRecord': hasCriminalRecord,
      'hasMilitaryStatus': hasMilitaryStatus,
      'hasInsuranceFormS1': hasInsuranceFormS1,
    };
  }

  factory HiringDocumentsModel.fromJson(Map<String, dynamic> json) {
    return HiringDocumentsModel(
      hasNationalIdCopy: (json['hasNationalIdCopy'] as bool?) ?? false,
      hasQualificationOriginal:
          (json['hasQualificationOriginal'] as bool?) ?? false,
      hasBirthCertificate: (json['hasBirthCertificate'] as bool?) ?? false,
      hasCriminalRecord: (json['hasCriminalRecord'] as bool?) ?? false,
      hasMilitaryStatus: (json['hasMilitaryStatus'] as bool?) ?? false,
      hasInsuranceFormS1: (json['hasInsuranceFormS1'] as bool?) ?? false,
    );
  }
}

/// نموذج بيانات الموظف المتكامل
class EmployeeModel {
  final String id;
  final String fullName;
  final String employeeCode;
  final String department;
  final String jobTitle;
  final String hireDate;
  final String nationalId;
  final String contractType;
  final double basicSalary;
  final double allowances;
  final String insuranceNumber;
  final double insurableWage;
  final HiringDocumentsModel documents;

  const EmployeeModel({
    required this.id,
    required this.fullName,
    required this.employeeCode,
    required this.department,
    required this.jobTitle,
    required this.hireDate,
    required this.nationalId,
    required this.contractType,
    required this.basicSalary,
    required this.allowances,
    required this.insuranceNumber,
    required this.insurableWage,
    required this.documents,
  });

  bool get isFileComplete => documents.isComplete;

  double get grossSalary => basicSalary + allowances;

  EmployeeModel copyWith({
    String? id,
    String? fullName,
    String? employeeCode,
    String? department,
    String? jobTitle,
    String? hireDate,
    String? nationalId,
    String? contractType,
    double? basicSalary,
    double? allowances,
    String? insuranceNumber,
    double? insurableWage,
    HiringDocumentsModel? documents,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      employeeCode: employeeCode ?? this.employeeCode,
      department: department ?? this.department,
      jobTitle: jobTitle ?? this.jobTitle,
      hireDate: hireDate ?? this.hireDate,
      nationalId: nationalId ?? this.nationalId,
      contractType: contractType ?? this.contractType,
      basicSalary: basicSalary ?? this.basicSalary,
      allowances: allowances ?? this.allowances,
      insuranceNumber: insuranceNumber ?? this.insuranceNumber,
      insurableWage: insurableWage ?? this.insurableWage,
      documents: documents ?? this.documents,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'employeeCode': employeeCode,
      'department': department,
      'jobTitle': jobTitle,
      'hireDate': hireDate,
      'nationalId': nationalId,
      'contractType': contractType,
      'basicSalary': basicSalary,
      'allowances': allowances,
      'insuranceNumber': insuranceNumber,
      'insurableWage': insurableWage,
      'documents': documents.toJson(),
    };
  }

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final rawDocs = json['documents'];
    HiringDocumentsModel parsedDocs = const HiringDocumentsModel();
    if (rawDocs is Map<String, dynamic>) {
      parsedDocs = HiringDocumentsModel.fromJson(rawDocs);
    } else if (rawDocs is Map) {
      parsedDocs =
          HiringDocumentsModel.fromJson(Map<String, dynamic>.from(rawDocs));
    }

    return EmployeeModel(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      fullName: (json['fullName'] as String?) ?? '',
      employeeCode: (json['employeeCode'] as String?) ?? '',
      department: (json['department'] as String?) ?? 'الإدارة العامة',
      jobTitle: (json['jobTitle'] as String?) ?? '',
      hireDate: (json['hireDate'] as String?) ?? '',
      nationalId: (json['nationalId'] as String?) ?? '',
      contractType: (json['contractType'] as String?) ?? 'محدد المدة',
      basicSalary: (json['basicSalary'] as num?)?.toDouble() ?? 0.0,
      allowances: (json['allowances'] as num?)?.toDouble() ?? 0.0,
      insuranceNumber: (json['insuranceNumber'] as String?) ?? '',
      insurableWage: (json['insurableWage'] as num?)?.toDouble() ?? 0.0,
      documents: parsedDocs,
    );
  }
}

/// شاشة إدارة شؤون الموظفين والأقسام
class EmployeesScreen extends StatefulWidget {
  final VoidCallback? onNavigateToSettings;

  const EmployeesScreen({
    super.key,
    this.onNavigateToSettings,
  });

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  static const String _employeesKey = 'hr_employees_list';
  static const String _departmentsKey = 'hr_departments_list';
  static const int _freeTierMaxEmployees = 5;

  static const List<String> _defaultDepartments = [
    'الإدارة العامة',
    'الحسابات',
    'الموارد البشرية',
    'التشغيل',
  ];

  final TextEditingController _searchCtrl = TextEditingController();

  List<EmployeeModel> _employees = [];
  List<String> _departments = List<String>.from(_defaultDepartments);
  String _selectedDepartmentFilter = 'الكل';
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isProLicensed = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();

    // قراءة الأقسام
    final rawDepts = prefs.getString(_departmentsKey);
    if (rawDepts != null && rawDepts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDepts);
        if (decoded is List) {
          final loadedDepts = decoded
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .toList();
          if (loadedDepts.isNotEmpty) {
            _departments = loadedDepts;
          } else {
            _departments = List<String>.from(_defaultDepartments);
            await prefs.setString(_departmentsKey, jsonEncode(_departments));
          }
        }
      } catch (_) {
        _departments = List<String>.from(_defaultDepartments);
        await prefs.setString(_departmentsKey, jsonEncode(_departments));
      }
    } else {
      _departments = List<String>.from(_defaultDepartments);
      await prefs.setString(_departmentsKey, jsonEncode(_departments));
    }

    // قراءة الموظفين
    final rawEmps = prefs.getString(_employeesKey);
    if (rawEmps != null && rawEmps.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawEmps);
        if (decoded is List) {
          final List<EmployeeModel> parsed = [];
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              parsed.add(EmployeeModel.fromJson(item));
            } else if (item is Map) {
              parsed.add(
                EmployeeModel.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
          _employees = parsed;
        }
      } catch (_) {
        _employees = [];
      }
    } else {
      _employees = [];
    }

    // فحص حالة الترخيص
    _isProLicensed = await _checkProLicenseStatus(prefs);

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// التحقق من حالة التفعيل عبر فحص shared_preferences عن أي مفتاح أو قيمة تحتوي على PRO- أو حالة التفعيل
  Future<bool> _checkProLicenseStatus([SharedPreferences? instance]) async {
    final prefs = instance ?? await SharedPreferences.getInstance();
    final keys = prefs.getKeys();

    for (final key in keys) {
      if (key.toUpperCase().contains('PRO-')) {
        return true;
      }

      final dynamic rawValue = prefs.get(key);

      if (rawValue is bool) {
        if ((key.toLowerCase().contains('pro') ||
                key.toLowerCase().contains('licens')) &&
            rawValue == true) {
          return true;
        }
      } else if (rawValue is String) {
        if (rawValue.toUpperCase().contains('PRO-')) {
          return true;
        }
        // فحص كائنات JSON المخزنة مثل إعدادات النظام الرئيسية
        if (rawValue.trim().startsWith('{')) {
          try {
            final decoded = jsonDecode(rawValue);
            if (decoded is Map) {
              final isPro = decoded['isProLicensed'] == true;
              final serial = (decoded['licenseSerial'] ?? '').toString();
              if (isPro || serial.toUpperCase().startsWith('PRO-')) {
                return true;
              }
            }
          } catch (_) {
            // تجاهل أي نص JSON غير قابل للقراءة
          }
        }
      }
    }
    return false;
  }

  Future<void> _saveEmployees() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_employees.map((e) => e.toJson()).toList());
    await prefs.setString(_employeesKey, encoded);
  }

  Future<void> _saveDepartments() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_departmentsKey, jsonEncode(_departments));
  }

  List<EmployeeModel> get _filteredEmployees {
    final q = _searchQuery.trim().toLowerCase();
    return _employees.where((emp) {
      final matchesDept = _selectedDepartmentFilter == 'الكل' ||
          emp.department == _selectedDepartmentFilter;
      final matchesQuery = q.isEmpty ||
          emp.fullName.toLowerCase().contains(q) ||
          emp.employeeCode.toLowerCase().contains(q);
      return matchesDept && matchesQuery;
    }).toList();
  }

  String _formatMoney(num value) {
    final str = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
    final parts = str.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? _EmpColors.danger : _EmpColors.navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// فتح نافذة إدارة الأقسام (إضافة وحذف)
  Future<void> _openDepartmentsDialog() async {
    final deptInputCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _EmpColors.accentBlueLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_tree_rounded,
                        color: _EmpColors.accentBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'إدارة الأقسام والإدارات',
                        style: GoogleFonts.cairo(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _EmpColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: 460,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: deptInputCtrl,
                              decoration: _inputDecoration(
                                label: 'اسم القسم الجديد',
                                hint: 'مثال: التسويق والمبيعات',
                                icon: Icons.add_business_rounded,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final name = deptInputCtrl.text.trim();
                              if (name.isEmpty) {
                                setDialogState(() {
                                  errorMsg = 'برجاء إدخال اسم القسم.';
                                });
                                return;
                              }
                              if (_departments.contains(name)) {
                                setDialogState(() {
                                  errorMsg = 'هذا القسم موجود بالفعل.';
                                });
                                return;
                              }
                              setState(() {
                                _departments.add(name);
                              });
                              await _saveDepartments();
                              deptInputCtrl.clear();
                              setDialogState(() {
                                errorMsg = null;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _EmpColors.accentBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 15,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(
                              'إضافة',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (errorMsg != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorMsg!,
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            color: _EmpColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        'الأقسام الحالية (${_departments.length}):',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _EmpColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _departments.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final dept = _departments[index];
                            final empCount = _employees
                                .where((e) => e.department == dept)
                                .length;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _EmpColors.scaffoldBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _EmpColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.folder_shared_rounded,
                                    size: 19,
                                    color: _EmpColors.accentBlue,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      dept,
                                      style: GoogleFonts.cairo(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: _EmpColors.navy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border:
                                          Border.all(color: _EmpColors.border),
                                    ),
                                    child: Text(
                                      '$empCount موظف',
                                      style: GoogleFonts.cairo(
                                        fontSize: 11.5,
                                        color: _EmpColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'حذف القسم',
                                    onPressed: () async {
                                      if (_departments.length <= 1) {
                                        setDialogState(() {
                                          errorMsg =
                                              'يجب الإبقاء على قسم واحد على الأقل في النظام.';
                                        });
                                        return;
                                      }
                                      if (empCount > 0) {
                                        setDialogState(() {
                                          errorMsg =
                                              'لا يمكن حذف قسم "$dept" لوجود $empCount موظفين مسجلين عليه.';
                                        });
                                        return;
                                      }
                                      setState(() {
                                        _departments.removeAt(index);
                                        if (_selectedDepartmentFilter == dept) {
                                          _selectedDepartmentFilter = 'الكل';
                                        }
                                      });
                                      await _saveDepartments();
                                      setDialogState(() {
                                        errorMsg = null;
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: _EmpColors.danger,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _EmpColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'إغلاق',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    deptInputCtrl.dispose();
  }

  /// التحقق من حد التراخيص قبل فتح نموذج إضافة موظف جديد
  Future<void> _handleAddEmployeePressed() async {
    final latestLicense = await _checkProLicenseStatus();
    if (mounted && latestLicense != _isProLicensed) {
      setState(() {
        _isProLicensed = latestLicense;
      });
    }

    if (!latestLicense && _employees.length >= _freeTierMaxEmployees) {
      await _showLicenseLimitAlert();
      return;
    }

    await _openEmployeeFormDialog();
  }

  /// رسالة تنبيه الوصول للحد الأقصى في النسخة المجانية
  Future<void> _showLicenseLimitAlert() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _EmpColors.warningBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: _EmpColors.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'النسخة المجانية محدودة',
                    style: GoogleFonts.cairo(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _EmpColors.navy,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'النسخة المجانية تدعم إضافة $_freeTierMaxEmployees موظفين فقط كحد أقصى.\nلإضافة الموظف السادس والاستمتاع بعدد غير محدود من الموظفين، يرجى إدخال كود التفعيل (يبدأ بـ PRO-) من شاشة الإعدادات والتراخيص.',
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                color: _EmpColors.textSecondary,
                height: 1.6,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  'حسناً',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    color: _EmpColors.navy,
                  ),
                ),
              ),
              if (widget.onNavigateToSettings != null)
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    widget.onNavigateToSettings!.call();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _EmpColors.accentBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.vpn_key_rounded, size: 18),
                  label: Text(
                    'الانتقال للإعدادات والتراخيص',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// فتح نموذج إضافة أو تعديل موظف متكامل
  Future<void> _openEmployeeFormDialog({EmployeeModel? existing}) async {
    final isEdit = existing != null;

    final formKey = GlobalKey<FormState>();
    final fullNameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final empCodeCtrl =
        TextEditingController(text: existing?.employeeCode ?? '');
    final jobTitleCtrl = TextEditingController(text: existing?.jobTitle ?? '');
    final hireDateCtrl = TextEditingController(
      text: existing?.hireDate ?? _formatDate(DateTime.now()),
    );
    final nationalIdCtrl =
        TextEditingController(text: existing?.nationalId ?? '');
    final basicSalaryCtrl = TextEditingController(
      text: existing != null ? _numToCleanText(existing.basicSalary) : '',
    );
    final allowancesCtrl = TextEditingController(
      text: existing != null ? _numToCleanText(existing.allowances) : '0',
    );
    final insuranceNumberCtrl =
        TextEditingController(text: existing?.insuranceNumber ?? '');
    final insurableWageCtrl = TextEditingController(
      text: existing != null ? _numToCleanText(existing.insurableWage) : '0',
    );

    final List<String> availableDepts = List<String>.from(_departments);
    if (existing != null && !availableDepts.contains(existing.department)) {
      availableDepts.add(existing.department);
    }

    String selectedDepartment = existing?.department ?? availableDepts.first;
    String selectedContractType = existing?.contractType ?? 'محدد المدة';
    HiringDocumentsModel docs =
        existing?.documents ?? const HiringDocumentsModel();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> pickHireDate() async {
              DateTime initialDate = DateTime.now();
              final parsed = DateTime.tryParse(hireDateCtrl.text.trim());
              if (parsed != null) initialDate = parsed;

              final picked = await showDatePicker(
                context: ctx,
                initialDate: initialDate,
                firstDate: DateTime(1980),
                lastDate: DateTime(2100),
                locale: const Locale('ar', 'EG'),
              );
              if (picked != null) {
                setDialogState(() {
                  hireDateCtrl.text = _formatDate(picked);
                });
              }
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Dialog(
                backgroundColor: Colors.white,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 780,
                    maxHeight: 740,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // رأس النافذة
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: const BoxDecoration(
                          color: _EmpColors.navy,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(14),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _EmpColors.accentBlue,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isEdit
                                    ? Icons.edit_note_rounded
                                    : Icons.person_add_alt_1_rounded,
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
                                    isEdit
                                        ? 'تعديل بيانات الموظف'
                                        : 'إضافة موظف جديد',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'استكمل البيانات الوظيفية والمالية ومسوغات التعيين',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // محتوى النموذج
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FormGroupTitle(
                                  icon: Icons.badge_rounded,
                                  title: 'أولاً: البيانات الشخصية والوظيفية',
                                ),
                                const SizedBox(height: 12),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final isWide = constraints.maxWidth >= 560;
                                    final itemW = isWide
                                        ? (constraints.maxWidth - 14) / 2
                                        : constraints.maxWidth;

                                    return Wrap(
                                      spacing: 14,
                                      runSpacing: 14,
                                      children: [
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: fullNameCtrl,
                                            decoration: _inputDecoration(
                                              label: 'الاسم الكامل *',
                                              icon: Icons.person_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء إدخال الاسم الكامل';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: empCodeCtrl,
                                            decoration: _inputDecoration(
                                              label:
                                                  'الكود الوظيفي (كود البصمة) *',
                                              hint: 'مثال: EMP-101',
                                              icon: Icons.qr_code_2_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء إدخال الكود الوظيفي';
                                              }
                                              final code = v.trim();
                                              final duplicate = _employees.any(
                                                (e) =>
                                                    e.employeeCode
                                                            .toLowerCase() ==
                                                        code.toLowerCase() &&
                                                    e.id != existing?.id,
                                              );
                                              if (duplicate) {
                                                return 'هذا الكود مسجل لموظف آخر';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child:
                                              DropdownButtonFormField<String>(
                                            value: selectedDepartment,
                                            decoration: _inputDecoration(
                                              label: 'القسم / الإدارة *',
                                              icon: Icons.apartment_rounded,
                                            ),
                                            items: availableDepts
                                                .map(
                                                  (d) => DropdownMenuItem(
                                                    value: d,
                                                    child: Text(
                                                      d,
                                                      style:
                                                          GoogleFonts.cairo(),
                                                    ),
                                                  ),
                                                )
                                                .toList(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                setDialogState(() {
                                                  selectedDepartment = val;
                                                });
                                              }
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: jobTitleCtrl,
                                            decoration: _inputDecoration(
                                              label: 'المسمى الوظيفي *',
                                              hint: 'مثال: محاسب أول',
                                              icon: Icons.work_outline_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء إدخال المسمى الوظيفي';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: hireDateCtrl,
                                            readOnly: true,
                                            onTap: pickHireDate,
                                            decoration: _inputDecoration(
                                              label: 'تاريخ التعيين *',
                                              icon:
                                                  Icons.calendar_month_rounded,
                                              suffixIcon: const Icon(
                                                Icons.date_range_rounded,
                                                color: _EmpColors.accentBlue,
                                              ),
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء اختيار تاريخ التعيين';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: nationalIdCtrl,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                14,
                                              ),
                                            ],
                                            decoration: _inputDecoration(
                                              label: 'الرقم القومي *',
                                              hint: '14 رقم',
                                              icon: Icons.credit_card_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء إدخال الرقم القومي';
                                              }
                                              if (v.trim().length != 14) {
                                                return 'الرقم القومي يجب أن يكون 14 رقماً';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: constraints.maxWidth,
                                          child:
                                              DropdownButtonFormField<String>(
                                            value: selectedContractType,
                                            decoration: _inputDecoration(
                                              label: 'نوع العقد *',
                                              icon: Icons.description_rounded,
                                            ),
                                            items: [
                                              DropdownMenuItem(
                                                value: 'محدد المدة',
                                                child: Text(
                                                  'محدد المدة',
                                                  style: GoogleFonts.cairo(),
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'غير محدد المدة',
                                                child: Text(
                                                  'غير محدد المدة',
                                                  style: GoogleFonts.cairo(),
                                                ),
                                              ),
                                            ],
                                            onChanged: (val) {
                                              if (val != null) {
                                                setDialogState(() {
                                                  selectedContractType = val;
                                                });
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 22),

                                _FormGroupTitle(
                                  icon: Icons.payments_rounded,
                                  title: 'ثانياً: البيانات المالية والتأمينية',
                                ),
                                const SizedBox(height: 12),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final isWide = constraints.maxWidth >= 560;
                                    final itemW = isWide
                                        ? (constraints.maxWidth - 14) / 2
                                        : constraints.maxWidth;

                                    return Wrap(
                                      spacing: 14,
                                      runSpacing: 14,
                                      children: [
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: basicSalaryCtrl,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter.allow(
                                                RegExp(r'[0-9.]'),
                                              ),
                                            ],
                                            decoration: _inputDecoration(
                                              label: 'الراتب الأساسي (ج.م) *',
                                              icon: Icons.attach_money_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'برجاء إدخال الراتب الأساسي';
                                              }
                                              final parsed =
                                                  double.tryParse(v.trim());
                                              if (parsed == null ||
                                                  parsed <= 0) {
                                                return 'أدخل مبلغ راتب صحيح';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: allowancesCtrl,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter.allow(
                                                RegExp(r'[0-9.]'),
                                              ),
                                            ],
                                            decoration: _inputDecoration(
                                              label: 'البدلات الثابتة (ج.م)',
                                              icon: Icons
                                                  .add_circle_outline_rounded,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'أدخل 0 في حالة عدم وجود بدلات';
                                              }
                                              final parsed =
                                                  double.tryParse(v.trim());
                                              if (parsed == null || parsed < 0) {
                                                return 'أدخل قيمة صحيحة';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: insuranceNumberCtrl,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            decoration: _inputDecoration(
                                              label: 'الرقم التأميني',
                                              hint: 'اختياري',
                                              icon: Icons.shield_outlined,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          width: itemW,
                                          child: TextFormField(
                                            controller: insurableWageCtrl,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter.allow(
                                                RegExp(r'[0-9.]'),
                                              ),
                                            ],
                                            decoration: _inputDecoration(
                                              label:
                                                  'أجر الاشتراك التأميني (ج.م)',
                                              icon: Icons
                                                  .account_balance_wallet_outlined,
                                            ),
                                            validator: (v) {
                                              if (v == null ||
                                                  v.trim().isEmpty) {
                                                return 'أدخل 0 إذا لم يكن مؤمناً عليه';
                                              }
                                              final parsed =
                                                  double.tryParse(v.trim());
                                              if (parsed == null || parsed < 0) {
                                                return 'أدخل قيمة صحيحة';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 22),

                                // ثالثاً: مسوغات التعيين
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: _FormGroupTitle(
                                        icon: Icons.fact_check_rounded,
                                        title:
                                            'ثالثاً: مسوغات التعيين (${docs.completedCount} / 6)',
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        final allChecked = docs.isComplete;
                                        setDialogState(() {
                                          docs = HiringDocumentsModel(
                                            hasNationalIdCopy: !allChecked,
                                            hasQualificationOriginal:
                                                !allChecked,
                                            hasBirthCertificate: !allChecked,
                                            hasCriminalRecord: !allChecked,
                                            hasMilitaryStatus: !allChecked,
                                            hasInsuranceFormS1: !allChecked,
                                          );
                                        });
                                      },
                                      child: Text(
                                        docs.isComplete
                                            ? 'إلغاء تحديد الكل'
                                            : 'تحديد الكل كمكتمل',
                                        style: GoogleFonts.cairo(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: _EmpColors.accentBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: _EmpColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: _EmpColors.border),
                                  ),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final isWide =
                                          constraints.maxWidth >= 540;
                                      final tileW = isWide
                                          ? (constraints.maxWidth - 2) / 2
                                          : constraints.maxWidth;

                                      return Wrap(
                                        children: [
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value: docs.hasNationalIdCopy,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'صورة البطاقة الشخصية',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasNationalIdCopy:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value:
                                                  docs.hasQualificationOriginal,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'أصل المؤهل الدراسي',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasQualificationOriginal:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value: docs.hasBirthCertificate,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'شهادة الميلاد المميكنة',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasBirthCertificate:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value: docs.hasCriminalRecord,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'الفيش الجنائي (صحيفة الحالة)',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasCriminalRecord:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value: docs.hasMilitaryStatus,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'الموقف من التجنيد',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasMilitaryStatus:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                          SizedBox(
                                            width: tileW,
                                            child: CheckboxListTile(
                                              value: docs.hasInsuranceFormS1,
                                              activeColor:
                                                  _EmpColors.accentBlue,
                                              controlAffinity:
                                                  ListTileControlAffinity
                                                      .leading,
                                              title: Text(
                                                'استمارة س1 تأمينات',
                                                style: GoogleFonts.cairo(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              onChanged: (val) {
                                                setDialogState(() {
                                                  docs = docs.copyWith(
                                                    hasInsuranceFormS1:
                                                        val ?? false,
                                                  );
                                                });
                                              },
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // أزرار الحفظ والإلغاء
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: const BoxDecoration(
                          color: _EmpColors.scaffoldBg,
                          border: Border(
                            top: BorderSide(color: _EmpColors.border),
                          ),
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _EmpColors.navy,
                                side: const BorderSide(
                                  color: _EmpColors.border,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                'إلغاء',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: () async {
                                if (!formKey.currentState!.validate()) {
                                  return;
                                }

                                final newEmp = EmployeeModel(
                                  id: existing?.id ??
                                      DateTime.now()
                                          .microsecondsSinceEpoch
                                          .toString(),
                                  fullName: fullNameCtrl.text.trim(),
                                  employeeCode: empCodeCtrl.text.trim(),
                                  department: selectedDepartment,
                                  jobTitle: jobTitleCtrl.text.trim(),
                                  hireDate: hireDateCtrl.text.trim(),
                                  nationalId: nationalIdCtrl.text.trim(),
                                  contractType: selectedContractType,
                                  basicSalary: double.parse(
                                    basicSalaryCtrl.text.trim(),
                                  ),
                                  allowances: double.tryParse(
                                        allowancesCtrl.text.trim(),
                                      ) ??
                                      0.0,
                                  insuranceNumber:
                                      insuranceNumberCtrl.text.trim(),
                                  insurableWage: double.tryParse(
                                        insurableWageCtrl.text.trim(),
                                      ) ??
                                      0.0,
                                  documents: docs,
                                );

                                setState(() {
                                  if (isEdit) {
                                    final idx = _employees.indexWhere(
                                      (e) => e.id == existing.id,
                                    );
                                    if (idx != -1) {
                                      _employees[idx] = newEmp;
                                    }
                                  } else {
                                    _employees.insert(0, newEmp);
                                  }
                                });

                                await _saveEmployees();
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                _showSnack(
                                  isEdit
                                      ? 'تم تحديث بيانات الموظف بنجاح.'
                                      : 'تمت إضافة الموظف بنجاح.',
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _EmpColors.accentBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.save_rounded, size: 19),
                              label: Text(
                                isEdit ? 'حفظ التعديلات' : 'حفظ بيانات الموظف',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    fullNameCtrl.dispose();
    empCodeCtrl.dispose();
    jobTitleCtrl.dispose();
    hireDateCtrl.dispose();
    nationalIdCtrl.dispose();
    basicSalaryCtrl.dispose();
    allowancesCtrl.dispose();
    insuranceNumberCtrl.dispose();
    insurableWageCtrl.dispose();
  }

  /// تأكيد حذف موظف
  Future<void> _confirmDeleteEmployee(EmployeeModel emp) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Text(
              'تأكيد حذف الموظف',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                color: _EmpColors.navy,
              ),
            ),
            content: Text(
              'هل أنت متأكد من حذف ملف الموظف "${emp.fullName}" (كود: ${emp.employeeCode})؟ لا يمكن التراجع عن هذا الإجراء.',
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                color: _EmpColors.textSecondary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(
                  'إلغاء',
                  style: GoogleFonts.cairo(color: _EmpColors.textSecondary),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _EmpColors.danger,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text(
                  'حذف نهائي',
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _employees.removeWhere((e) => e.id == emp.id);
      });
      await _saveEmployees();
      _showSnack('تم حذف ملف الموظف "${emp.fullName}".');
    }
  }

  String _formatDate(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  String _numToCleanText(double v) {
    return v % 1 == 0 ? v.toInt().toString() : v.toString();
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: _EmpColors.scaffoldBg,
      prefixIcon: Icon(icon, color: _EmpColors.accentBlue, size: 20),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: GoogleFonts.cairo(
        fontSize: 13,
        color: _EmpColors.textSecondary,
      ),
      hintStyle: GoogleFonts.cairo(
        fontSize: 12.5,
        color: _EmpColors.textSecondary,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _EmpColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _EmpColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _EmpColors.accentBlue, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _EmpColors.accentBlue),
      );
    }

    final filtered = _filteredEmployees;
    final completeCount = _employees.where((e) => e.isFileComplete).length;
    final incompleteCount = _employees.length - completeCount;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: _EmpColors.scaffoldBg,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // شريط الرأس والأزرار الرئيسية
                  _WhiteCard(
                    padding: const EdgeInsets.all(20),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'إدارة الموظفين والملفات الوظيفية',
                                  style: GoogleFonts.cairo(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: _EmpColors.navy,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isProLicensed
                                        ? _EmpColors.successBg
                                        : _EmpColors.warningBg,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _isProLicensed
                                        ? 'Pro • موظفين غير محدود'
                                        : 'نسخة مجانية (${_employees.length}/$_freeTierMaxEmployees)',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: _isProLicensed
                                          ? _EmpColors.success
                                          : _EmpColors.warning,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'إجمالي المسجلين: ${_employees.length} موظف  •  ملف مكتمل: $completeCount  •  ناقص مستندات: $incompleteCount',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: _EmpColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _openDepartmentsDialog,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _EmpColors.navy,
                                side: const BorderSide(
                                  color: _EmpColors.border,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.account_tree_rounded,
                                size: 19,
                                color: _EmpColors.accentBlue,
                              ),
                              label: Text(
                                'إدارة الأقسام (${_departments.length})',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _handleAddEmployeePressed,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _EmpColors.accentBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 19,
                              ),
                              label: Text(
                                'إضافة موظف جديد',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // شريط البحث والفلتر حسب القسم
                  _WhiteCard(
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 680;
                        final searchField = TextField(
                          controller: _searchCtrl,
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                          decoration: _inputDecoration(
                            label: 'بحث بالاسم أو الكود الوظيفي...',
                            icon: Icons.search_rounded,
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() {
                                        _searchQuery = '';
                                      });
                                    },
                                    icon: const Icon(Icons.clear_rounded),
                                  )
                                : null,
                          ),
                        );

                        final deptFilter = DropdownButtonFormField<String>(
                          value: _departments.contains(_selectedDepartmentFilter) ||
                                  _selectedDepartmentFilter == 'الكل'
                              ? _selectedDepartmentFilter
                              : 'الكل',
                          decoration: _inputDecoration(
                            label: 'تصفية حسب القسم',
                            icon: Icons.filter_list_rounded,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'الكل',
                              child: Text(
                                'جميع الأقسام',
                                style: GoogleFonts.cairo(),
                              ),
                            ),
                            ..._departments.map(
                              (d) => DropdownMenuItem(
                                value: d,
                                child: Text(d, style: GoogleFonts.cairo()),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedDepartmentFilter = val;
                              });
                            }
                          },
                        );

                        if (isWide) {
                          return Row(
                            children: [
                              Expanded(flex: 3, child: searchField),
                              const SizedBox(width: 14),
                              Expanded(flex: 2, child: deptFilter),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            searchField,
                            const SizedBox(height: 12),
                            deptFilter,
                          ],
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),

                  // قائمة الموظفين أو حالة الفراغ
                  if (_employees.isEmpty)
                    _WhiteCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 48,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: _EmpColors.accentBlueLight,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.people_outline_rounded,
                                size: 42,
                                color: _EmpColors.accentBlue,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'لا يوجد موظفون مسجلون حالياً',
                              style: GoogleFonts.cairo(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: _EmpColors.navy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'ابدأ بإضافة بيانات الموظف الأول وتحديد راتبه ومسـوغات تعيينه.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 13.5,
                                color: _EmpColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: _handleAddEmployeePressed,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _EmpColors.accentBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.person_add_alt_1_rounded),
                              label: Text(
                                'إضافة أول موظف',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (filtered.isEmpty)
                    _WhiteCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 44,
                              color: _EmpColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'لا توجد نتائج مطابقة لبحثك',
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _EmpColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'جرّب تغيير كلمة البحث أو اختيار "جميع الأقسام".',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: _EmpColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final int cols = w >= 1080
                            ? 3
                            : w >= 680
                                ? 2
                                : 1;
                        const double gap = 16;
                        final double cardW = (w - (gap * (cols - 1))) / cols;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: filtered.map((emp) {
                            return SizedBox(
                              width: cardW,
                              child: _EmployeeCard(
                                employee: emp,
                                formattedSalary: _formatMoney(emp.basicSalary),
                                onEdit: () =>
                                    _openEmployeeFormDialog(existing: emp),
                                onDelete: () => _confirmDeleteEmployee(emp),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة موظف احترافية
class _EmployeeCard extends StatelessWidget {
  final EmployeeModel employee;
  final String formattedSalary;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _EmployeeCard({
    required this.employee,
    required this.formattedSalary,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool isComplete = employee.isFileComplete;

    return _WhiteCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // الصف العلوي: الاسم + الكود + شارة حالة الملف
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _EmpColors.accentBlueLight,
                child: Text(
                  employee.fullName.isNotEmpty
                      ? employee.fullName.characters.first
                      : 'م',
                  style: GoogleFonts.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _EmpColors.accentBlue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: _EmpColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'كود وظيفي: ${employee.employeeCode}',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _EmpColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      isComplete ? _EmpColors.successBg : _EmpColors.warningBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isComplete
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 14,
                      color:
                          isComplete ? _EmpColors.success : _EmpColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isComplete ? 'ملف مكتمل' : 'ناقص مستندات',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isComplete
                            ? _EmpColors.success
                            : _EmpColors.warning,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: _EmpColors.border),
          const SizedBox(height: 12),

          _CardInfoRow(
            icon: Icons.apartment_rounded,
            label: 'القسم',
            value: employee.department,
          ),
          const SizedBox(height: 8),
          _CardInfoRow(
            icon: Icons.work_outline_rounded,
            label: 'المسمى الوظيفي',
            value: employee.jobTitle,
          ),
          const SizedBox(height: 8),
          _CardInfoRow(
            icon: Icons.payments_outlined,
            label: 'الراتب الأساسي',
            value: '$formattedSalary ج.م',
            valueColor: _EmpColors.accentBlue,
          ),

          const SizedBox(height: 14),

          // شريط الإجراءات السفلي
          Row(
            children: [
              Text(
                'المسوغات: ${employee.documents.completedCount}/6',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  color: _EmpColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: _EmpColors.accentBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(Icons.edit_rounded, size: 17),
                label: Text(
                  'تعديل',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'حذف الموظف',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: _EmpColors.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _CardInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _EmpColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          '$label:',
          style: GoogleFonts.cairo(
            fontSize: 12.5,
            color: _EmpColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.left,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? _EmpColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}

class _FormGroupTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _FormGroupTitle({
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: _EmpColors.accentBlue),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.cairo(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: _EmpColors.navy,
          ),
        ),
      ],
    );
  }
}

class _WhiteCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _WhiteCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: _EmpColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _EmpColors.border),
        boxShadow: [
          BoxShadow(
            color: _EmpColors.navy.withAlpha(10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
