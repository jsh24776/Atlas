import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/weight_units.dart';
import '../utils/validators.dart';

class AdminClientsScreen extends StatefulWidget {
  final AtlasState state;
  final VoidCallback? onNavigateToPackages;
  final VoidCallback? onNavigateToCoaches;

  const AdminClientsScreen({
    super.key,
    required this.state,
    this.onNavigateToPackages,
    this.onNavigateToCoaches,
  });

  @override
  State<AdminClientsScreen> createState() => _AdminClientsScreenState();
}

class _AdminClientsScreenState extends State<AdminClientsScreen> {
  String _searchQuery = '';
  String _clientFilter = 'Active';

  void _showClientError(Object error, {StackTrace? stackTrace}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content:
              Text(FirebaseErrorMapper.map(error, stackTrace: stackTrace))),
    );
  }

  void _showEditClientSheet(Client client) {
    final formKey = GlobalKey<FormState>();
    String? duplicateEmailError;
    String? duplicatePhoneError;
    var isSaving = false;
    final nameCtrl = TextEditingController(text: client.name);
    final ageCtrl = TextEditingController(text: '${client.age}');
    final initialWeightText = WeightUnits.formatInput(
      client.weightKg,
      isKg: widget.state.isKg,
    );
    final weightCtrl = TextEditingController(text: initialWeightText);
    final phoneCtrl = TextEditingController(text: client.phone);
    final emailCtrl = TextEditingController(text: client.email);
    final goalCtrl = TextEditingController(text: client.goal);
    var selectedLevel = client.level;
    const levels = ['Beginner', 'Intermediate', 'Advanced', 'Elite'];
    if (!levels.contains(selectedLevel)) selectedLevel = levels.first;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'EDIT CLIENT',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 16),
                    _buildInput(
                        'Full Name', nameCtrl, Icons.person_outline, isDark),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Age',
                      ageCtrl,
                      Icons.cake_outlined,
                      isDark,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Weight (${WeightUnits.label(widget.state.isKg)})',
                      weightCtrl,
                      Icons.monitor_weight_outlined,
                      isDark,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedLevel,
                      decoration: InputDecoration(
                        labelText: 'Training Level',
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1C1C1E)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: levels
                          .map((level) => DropdownMenuItem(
                                value: level,
                                child: Text(level),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() => selectedLevel = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Email Address',
                      emailCtrl,
                      Icons.mail_outline,
                      isDark,
                      serverError: duplicateEmailError,
                      onChanged: (_) =>
                          setSheetState(() => duplicateEmailError = null),
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Phone Number',
                      phoneCtrl,
                      Icons.phone_outlined,
                      isDark,
                      serverError: duplicatePhoneError,
                      onChanged: (_) =>
                          setSheetState(() => duplicatePhoneError = null),
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                        'Primary Goal', goalCtrl, Icons.flag_outlined, isDark),
                    const SizedBox(height: 20),
                    ApplePillButton(
                      label: isSaving ? 'Saving…' : 'Save Client Details',
                      width: double.infinity,
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (formKey.currentState?.validate() != true) {
                                return;
                              }
                              final age = int.tryParse(ageCtrl.text.trim());
                              final weight =
                                  double.tryParse(weightCtrl.text.trim());
                              if (nameCtrl.text.trim().isEmpty ||
                                  age == null ||
                                  age < 0 ||
                                  weight == null ||
                                  !weight.isFinite ||
                                  weight < 0) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a name, valid age, and valid weight.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final weightKg =
                                  WeightUnits.parseInputToKilograms(
                                weightCtrl.text,
                                isKg: widget.state.isKg,
                                unchangedOriginalKilograms: client.weightKg,
                                initialInput: initialWeightText,
                              );
                              final updated = client.copyWith(
                                name: nameCtrl.text.trim(),
                                age: age,
                                weightKg: weightKg,
                                level: selectedLevel,
                                email: emailCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                goal: goalCtrl.text.trim(),
                              );
                              try {
                                setSheetState(() => isSaving = true);
                                await widget.state.updateClient(updated);
                              } catch (error, stack) {
                                if (!ctx.mounted) return;
                                setSheetState(() => isSaving = false);
                                if (error is AtlasAppException &&
                                    error.field == 'email') {
                                  setSheetState(() =>
                                      duplicateEmailError = error.message);
                                } else if (error is AtlasAppException &&
                                    error.field == 'phone') {
                                  setSheetState(() =>
                                      duplicatePhoneError = error.message);
                                }
                                _showClientError(error, stackTrace: stack);
                                return;
                              }
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).then((_) {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        nameCtrl.dispose();
        ageCtrl.dispose();
        weightCtrl.dispose();
        phoneCtrl.dispose();
        emailCtrl.dispose();
        goalCtrl.dispose();
      });
    });
  }

  Future<void> _toggleClientActive(Client client) async {
    final shouldArchive = client.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(shouldArchive ? 'Archive client?' : 'Restore client?'),
        content: Text(
          shouldArchive
              ? '${client.name} will be hidden from the active coach roster. Their profile and history will be kept.'
              : '${client.name} will return to the active client roster.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(shouldArchive ? 'Archive' : 'Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.state.setClientActive(
        client.id,
        isActive: !shouldArchive,
      );
    } catch (error, stack) {
      _showClientError(error, stackTrace: stack);
    }
  }

  Future<void> _deleteClient(Client client) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete client?'),
        content: Text(
          'Delete ${client.name} and remove their scheduled workouts? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.state.deleteClient(client.id);
    } catch (error, stack) {
      _showClientError(error, stackTrace: stack);
    }
  }

  void _showReassignSheet(Client client) {
    HapticFeedback.mediumImpact();
    final activeCoaches =
        widget.state.coaches.where((coach) => coach.isActive).toList();
    if (activeCoaches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Add an active coach before reassigning.')),
      );
      return;
    }
    String newCoachId = activeCoaches.any((coach) => coach.id == client.coachId)
        ? client.coachId
        : activeCoaches.first.id;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: (isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText)
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'REASSIGN COACH',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Client: ${client.name}',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: newCoachId,
                  decoration: InputDecoration(
                    labelText: 'Select New Coach',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1C1C1E)
                        : const Color(0xFFF2F2F7),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                  items: activeCoaches
                      .map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (val) => setSheetState(() => newCoachId = val!),
                ),
                const SizedBox(height: 20),
                ApplePillButton(
                  label: 'Save Reassignment',
                  width: double.infinity,
                  onPressed: () async {
                    try {
                      await widget.state.reassignClient(
                        client.id,
                        newCoachId,
                      );
                    } catch (error, stack) {
                      if (!ctx.mounted) return;
                      _showClientError(error, stackTrace: stack);
                      return;
                    }
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddClientSheet() {
    HapticFeedback.mediumImpact();
    final activeCoaches =
        widget.state.coaches.where((coach) => coach.isActive).toList();
    if (activeCoaches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Create a coach first.'),
          action: widget.onNavigateToCoaches == null
              ? null
              : SnackBarAction(
                  label: 'Create coach',
                  onPressed: widget.onNavigateToCoaches!,
                ),
        ),
      );
      return;
    }
    final activePackages =
        widget.state.packages.where((package) => package.isActive).toList();
    if (activePackages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Create a package first.'),
          action: widget.onNavigateToPackages == null
              ? null
              : SnackBarAction(
                  label: 'Create package',
                  onPressed: widget.onNavigateToPackages!,
                ),
        ),
      );
      return;
    }
    final nameCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final goalCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? duplicateEmailError;
    String? duplicatePhoneError;
    var isSaving = false;
    var paymentStatus = PaymentStatus.paid;
    String selectedCoachId = activeCoaches.first.id;
    String selectedPackageId = activePackages.first.id;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? AppColors.darkSecondaryText
                                  : AppColors.lightSecondaryText)
                              .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'ONBOARD NEW CLIENT',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInput(
                        'Full Name', nameCtrl, Icons.person_outline, isDark),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Age',
                      ageCtrl,
                      Icons.cake_outlined,
                      isDark,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Weight (${WeightUnits.label(widget.state.isKg)})',
                      weightCtrl,
                      Icons.monitor_weight_outlined,
                      isDark,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Email Address',
                      emailCtrl,
                      Icons.mail_outline,
                      isDark,
                      serverError: duplicateEmailError,
                      onChanged: (_) =>
                          setSheetState(() => duplicateEmailError = null),
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                      'Phone Number',
                      phoneCtrl,
                      Icons.phone_outlined,
                      isDark,
                      serverError: duplicatePhoneError,
                      onChanged: (_) =>
                          setSheetState(() => duplicatePhoneError = null),
                    ),
                    const SizedBox(height: 10),
                    _buildInput(
                        'Primary Goal', goalCtrl, Icons.flag_outlined, isDark),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCoachId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Assign Primary Coach',
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1C1C1E)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                      ),
                      items: activeCoaches
                          .map((c) => DropdownMenuItem(
                              value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (val) =>
                          setSheetState(() => selectedCoachId = val!),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedPackageId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Initial Package',
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1C1C1E)
                            : const Color(0xFFF2F2F7),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                      ),
                      items: activePackages
                          .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                  '${p.title} (${p.totalSessions} sessions)')))
                          .toList(),
                      onChanged: (val) =>
                          setSheetState(() => selectedPackageId = val!),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Initial Payment Status',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.secondaryText(isDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => setSheetState(
                                    () => paymentStatus = PaymentStatus.paid),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: paymentStatus == PaymentStatus.paid
                                    ? (isDark ? Colors.white : Colors.black)
                                    : AppTheme.hairline(isDark),
                                width:
                                    paymentStatus == PaymentStatus.paid ? 2 : 1,
                              ),
                            ),
                            child: const Text('Paid'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving
                                ? null
                                : () => setSheetState(() =>
                                    paymentStatus = PaymentStatus.pending),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: paymentStatus == PaymentStatus.pending
                                    ? AppTheme.secondaryText(isDark)
                                    : AppTheme.hairline(isDark),
                                width: paymentStatus == PaymentStatus.pending
                                    ? 2
                                    : 1,
                              ),
                            ),
                            child: const Text('Pending invoice'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ApplePillButton(
                      label: isSaving ? 'Saving…' : 'Register & Assign Client',
                      width: double.infinity,
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (formKey.currentState?.validate() != true) {
                                return;
                              }
                              final age = int.tryParse(ageCtrl.text.trim());
                              final weight =
                                  double.tryParse(weightCtrl.text.trim());
                              if (nameCtrl.text.trim().isEmpty ||
                                  age == null ||
                                  age < 0 ||
                                  weight == null ||
                                  !weight.isFinite ||
                                  weight < 0) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a name, valid age, and valid weight.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final selectedPkg = widget.state.packages
                                  .where((p) => p.id == selectedPackageId)
                                  .firstOrNull;
                              if (selectedPkg == null) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(
                                      content:
                                          Text('Select an available package.')),
                                );
                                return;
                              }
                              final weightKg = WeightUnits.toKilograms(
                                weight,
                                isKg: widget.state.isKg,
                              );
                              final newClient = Client(
                                id: 'client_${DateTime.now().microsecondsSinceEpoch}',
                                name: nameCtrl.text.trim(),
                                age: age,
                                weightKg: weightKg,
                                level: 'Beginner',
                                goal: goalCtrl.text.trim().isEmpty
                                    ? 'General Fitness'
                                    : goalCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                currentWorkoutType: WorkoutType.rest,
                                weightHistory: weight == 0
                                    ? const []
                                    : [
                                        WeightLog(
                                            date: DateTime.now(),
                                            weightKg: weightKg)
                                      ],
                                pastWorkouts: const [],
                                assignedExercises: const [],
                                coachId: selectedCoachId,
                                packageId: selectedPackageId,
                                totalSessionsPurchased:
                                    selectedPkg.totalSessions,
                                remainingSessions: selectedPkg.totalSessions,
                                completedSessionsCount: 0,
                                paymentStatus: paymentStatus,
                              );
                              try {
                                setSheetState(() => isSaving = true);
                                await widget.state.addClient(newClient);
                              } catch (error, stack) {
                                if (!ctx.mounted) return;
                                setSheetState(() => isSaving = false);
                                if (error is AtlasAppException &&
                                    error.field == 'email') {
                                  setSheetState(() =>
                                      duplicateEmailError = error.message);
                                } else if (error is AtlasAppException &&
                                    error.field == 'phone') {
                                  setSheetState(() =>
                                      duplicatePhoneError = error.message);
                                }
                                _showClientError(error, stackTrace: stack);
                                return;
                              }
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      paymentStatus == PaymentStatus.paid
                                          ? 'Client onboarded with a paid package.'
                                          : 'Client onboarded with a pending invoice; no sessions were credited.',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).then((_) {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        nameCtrl.dispose();
        ageCtrl.dispose();
        weightCtrl.dispose();
        phoneCtrl.dispose();
        emailCtrl.dispose();
        goalCtrl.dispose();
      });
    });
  }

  Widget _buildInput(
    String label,
    TextEditingController ctrl,
    IconData icon,
    bool isDark, {
    TextInputType? keyboardType,
    String? serverError,
    ValueChanged<String>? onChanged,
  }) {
    final validator = switch (label) {
      'Full Name' => AtlasValidators.fullName,
      'Email Address' => AtlasValidators.email,
      'Phone Number' => AtlasValidators.phone,
      _ => null,
    };
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType ??
          switch (label) {
            'Email Address' => TextInputType.emailAddress,
            'Phone Number' => TextInputType.phone,
            _ => null,
          },
      inputFormatters:
          label == 'Phone Number' ? AtlasValidators.phoneInputFormatters : null,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: onChanged,
      style:
          TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        errorText: serverError,
        prefixIcon: Icon(icon, size: 18),
        filled: true,
        fillColor: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredClients = widget.state.clients.where((c) {
      if (_clientFilter == 'Active' && !c.isActive) return false;
      if (_clientFilter == 'Archived' && c.isActive) return false;
      if (_searchQuery.isEmpty) return true;
      return c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.goal.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search & Add Bar
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search clients or goals...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor:
                        isDark ? AppColors.darkCard : AppColors.lightCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark
                            ? AppColors.darkHairline
                            : AppColors.lightHairline,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ApplePillButton(
                label: 'Add Client',
                icon: Icon(
                  Icons.add,
                  size: 16,
                  color: isDark ? Colors.black : Colors.white,
                ),
                width: 124,
                height: 44,
                onPressed: _showAddClientSheet,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            children: [
              for (final filter in ['Active', 'Archived', 'All'])
                ChoiceChip(
                  label: Text(
                    switch (filter) {
                      'Active' => 'Active (${widget.state.activeClientsCount})',
                      'Archived' =>
                        'Archived (${widget.state.archivedClientsCount})',
                      _ => 'All (${widget.state.totalClients})',
                    },
                  ),
                  selected: _clientFilter == filter,
                  onSelected: (_) => setState(() => _clientFilter = filter),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Overview Count Header
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GYM MEMBERSHIP ROSTER (${filteredClients.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.state.totalRemainingClientSessions} total sessions left',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Clients List
          if (filteredClients.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 42,
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _searchQuery.isEmpty
                        ? 'No clients yet. Create a client to get started.'
                        : 'No clients match your search.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkSecondaryText
                          : AppColors.lightSecondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ...filteredClients.map((client) {
            final coach = widget.state.coaches
                .where((c) => c.id == client.coachId)
                .firstOrNull;
            final package = widget.state.packages
                .where((p) => p.id == client.packageId)
                .firstOrNull;
            final isLow = client.isLowOnSessions;
            final isZero = client.remainingSessions <= 0;

            final badgeBackground = isDark
                ? AppColors.darkGroupedBackground
                : AppColors.lightGroupedBackground;
            final badgeTextColor =
                isDark ? AppColors.darkPrimaryText : AppColors.lightPrimaryText;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkHairline
                        : AppColors.lightHairline,
                    width: 0.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFE5E5EA),
                          child: Text(
                            client.name.isEmpty
                                ? '?'
                                : client.name.substring(0, 1),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                client.isActive ? 'ACTIVE' : 'ARCHIVED',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                client.goal,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 140),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: badgeBackground,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.darkHairline
                                    : AppColors.lightHairline,
                              ),
                            ),
                            child: Text(
                              isZero
                                  ? 'EXPIRED'
                                  : '${isLow ? 'LOW · ' : ''}${client.remainingSessions} / ${client.totalSessionsPurchased} SESSIONS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: badgeTextColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.darkHairline
                          : AppColors.lightHairline,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Assigned Coach',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                coach?.name ?? 'Coach unavailable',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Package Tier',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                package?.title.split(' ').firstOrNull ??
                                    'No package',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<String>(
                          tooltip: 'Client actions',
                          onSelected: (action) {
                            switch (action) {
                              case 'edit':
                                _showEditClientSheet(client);
                              case 'reassign':
                                _showReassignSheet(client);
                              case 'toggle':
                                _toggleClientActive(client);
                              case 'delete':
                                _deleteClient(client);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit details'),
                            ),
                            const PopupMenuItem(
                              value: 'reassign',
                              child: Text('Reassign coach'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                client.isActive
                                    ? 'Archive client'
                                    : 'Restore client',
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete client'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
