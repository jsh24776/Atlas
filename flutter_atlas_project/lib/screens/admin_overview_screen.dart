import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';
import '../widgets/password_field.dart';
import '../utils/validators.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';

class _ApprovePendingCommissionsTile extends StatefulWidget {
  final AtlasState state;

  const _ApprovePendingCommissionsTile({required this.state});

  @override
  State<_ApprovePendingCommissionsTile> createState() =>
      _ApprovePendingCommissionsTileState();
}

class _ApprovePendingCommissionsTileState
    extends State<_ApprovePendingCommissionsTile> {
  bool _isApproving = false;

  Future<void> _approveAll() async {
    if (_isApproving) return;
    final pendingCount = widget.state.commissions
        .where((commission) => commission.status == CommissionStatus.pending)
        .length;
    if (pendingCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no pending commissions.')),
      );
      return;
    }

    setState(() => _isApproving = true);
    try {
      await widget.state.approveAllPendingCommissions();
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _isApproving = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Approved $pendingCount pending commissions.')),
    );
  }

  @override
  Widget build(BuildContext context) => InsetGroupedListTile(
        title: _isApproving
            ? 'Approving Pending Commissions…'
            : 'Approve Pending Commissions',
        subtitle: 'Instant authorization for all verified sessions',
        leading: _isApproving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.done_all_rounded),
        onTap: _isApproving
            ? null
            : () async {
                HapticFeedback.mediumImpact();
                await _approveAll();
              },
        showDivider: false,
      );
}

class AdminOverviewScreen extends StatelessWidget {
  final AtlasState state;
  final VoidCallback onNavigateToCoaches;
  final VoidCallback onNavigateToClients;
  final VoidCallback onNavigateToFinance;

  const AdminOverviewScreen({
    super.key,
    required this.state,
    required this.onNavigateToCoaches,
    required this.onNavigateToClients,
    required this.onNavigateToFinance,
  });

  void _showAddCoachSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final temporaryPasswordCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '40');
    CommissionType commType = CommissionType.percentage;
    final formKey = GlobalKey<FormState>();
    String? duplicateEmailError;
    bool isSaving = false;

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
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryText(isDark)
                              .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'ADD FITNESS COACH',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInputField(
                        context, 'Full Name', nameCtrl, Icons.person_outline),
                    const SizedBox(height: 10),
                    _buildInputField(
                      context,
                      'Email Address',
                      emailCtrl,
                      Icons.mail_outline,
                      serverError: duplicateEmailError,
                      onChanged: (_) =>
                          setSheetState(() => duplicateEmailError = null),
                    ),
                    const SizedBox(height: 10),
                    _buildInputField(context, 'Phone Number', phoneCtrl,
                        Icons.phone_outlined),
                    const SizedBox(height: 10),
                    AtlasPasswordField(
                      controller: temporaryPasswordCtrl,
                      labelText: 'Temporary Password (8+ characters)',
                      prefixIcon: Icons.lock_outline,
                      validator: AtlasValidators.password,
                      filled: true,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Give this password to the coach. They must change it when they first sign in.',
                      style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                            color: AppTheme.secondaryText(isDark),
                          ),
                    ),
                    const SizedBox(height: 10),
                    _buildInputField(
                        context,
                        'Specialty (e.g. Strength, HYROX)',
                        specialtyCtrl,
                        Icons.fitness_center_outlined),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setSheetState(
                                () => commType = CommissionType.percentage),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: commType == CommissionType.percentage
                                    ? (isDark ? Colors.white : Colors.black)
                                    : AppTheme.hairline(isDark),
                                width: commType == CommissionType.percentage
                                    ? 2
                                    : 1,
                              ),
                            ),
                            child: const Text('Percentage (%)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setSheetState(() =>
                                commType = CommissionType.fixedPerSession),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color:
                                    commType == CommissionType.fixedPerSession
                                        ? (isDark ? Colors.white : Colors.black)
                                        : AppTheme.hairline(isDark),
                                width:
                                    commType == CommissionType.fixedPerSession
                                        ? 2
                                        : 1,
                              ),
                            ),
                            child: const Text('Fixed (₱/session)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildInputField(
                      context,
                      commType == CommissionType.percentage
                          ? 'Commission Rate (% e.g. 40)'
                          : 'Rate (₱/session e.g. 500)',
                      rateCtrl,
                      Icons.payments_outlined,
                      validator: (value) {
                        final rate = double.tryParse(value?.trim() ?? '');
                        if (rate == null || !rate.isFinite || rate < 0) {
                          return 'Enter a valid commission rate.';
                        }
                        if (commType == CommissionType.percentage &&
                            rate > 100) {
                          return 'Percentage must be between 0 and 100.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    AppleButton(
                      label: isSaving ? 'Creating…' : 'Create Coach Profile',
                      isFullWidth: true,
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (formKey.currentState?.validate() != true) {
                                return;
                              }
                              final email = emailCtrl.text.trim();
                              if (nameCtrl.text.trim().isEmpty ||
                                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(email) ||
                                  temporaryPasswordCtrl.text.trim().length <
                                      8) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a name, valid email, and temporary password with at least 8 characters.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final double val =
                                  double.parse(rateCtrl.text.trim());
                              final newCoach = Coach(
                                id: 'coach_${DateTime.now().millisecondsSinceEpoch}',
                                name: nameCtrl.text.trim(),
                                email: email.toLowerCase(),
                                phone: phoneCtrl.text.trim(),
                                specialty: specialtyCtrl.text.trim().isEmpty
                                    ? 'Personal Trainer'
                                    : specialtyCtrl.text.trim(),
                                commissionType: commType,
                                commissionRate:
                                    commType == CommissionType.percentage
                                        ? (val / 100.0)
                                        : val,
                                joinedDate: DateTime.now(),
                              );
                              final bool added;
                              setSheetState(() => isSaving = true);
                              try {
                                added = await state.addCoach(
                                  newCoach,
                                  temporaryPassword: temporaryPasswordCtrl.text,
                                );
                              } catch (error, stack) {
                                if (!context.mounted) return;
                                final message = FirebaseErrorMapper.map(error,
                                    stackTrace: stack);
                                setSheetState(() => isSaving = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(message),
                                  ),
                                );
                                return;
                              }
                              if (!context.mounted || !ctx.mounted) return;
                              if (!added) {
                                setSheetState(() => isSaving = false);
                                setSheetState(() => duplicateEmailError =
                                    'This email is already taken');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('This email is already taken'),
                                  ),
                                );
                                return;
                              }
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
    );
  }

  void _showRecordPaymentSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    final activePackages =
        state.packages.where((package) => package.isActive).toList();
    if (activePackages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an active package first.')),
      );
      return;
    }
    final activeClients =
        state.clients.where((client) => client.isActive).toList();
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Add or restore a client to record a sale.')),
      );
      return;
    }
    String selectedClientId = activeClients.first.id;
    String selectedPackageId = activePackages.first.id;
    PaymentStatus pStatus = PaymentStatus.paid;
    var isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final currentPackage = activePackages.firstWhere(
              (p) => p.id == selectedPackageId,
              orElse: () => activePackages.first);

          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryText(isDark)
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'RECORD PACKAGE SALE',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Select Client
                  Text('Select Client',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryText(isDark))),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedClientId,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF1C1C1E)
                          : const Color(0xFFF2F2F7),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none),
                    ),
                    items: activeClients
                        .map((c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (val) =>
                        setSheetState(() => selectedClientId = val!),
                  ),
                  const SizedBox(height: 12),
                  // Select Package
                  Text('Select Package',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryText(isDark))),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPackageId,
                    decoration: InputDecoration(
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
                                '${p.title} (${PesoFormatter.format(p.price)})')))
                        .toList(),
                    onChanged: (val) =>
                        setSheetState(() => selectedPackageId = val!),
                  ),
                  const SizedBox(height: 12),
                  // Payment status toggle
                  Text('Payment Status',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryText(isDark))),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              setSheetState(() => pStatus = PaymentStatus.paid),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: pStatus == PaymentStatus.paid
                                  ? (isDark ? Colors.white : Colors.black)
                                  : AppTheme.hairline(isDark),
                              width: pStatus == PaymentStatus.paid ? 2 : 1,
                            ),
                          ),
                          child: const Text('Collected / Paid'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setSheetState(
                              () => pStatus = PaymentStatus.pending),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: pStatus == PaymentStatus.pending
                                  ? AppTheme.secondaryText(isDark)
                                  : AppTheme.hairline(isDark),
                              width: pStatus == PaymentStatus.pending ? 2 : 1,
                            ),
                          ),
                          child: const Text('Pending Invoice'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppleButton(
                    label:
                        'Record Transaction (${PesoFormatter.format(currentPackage.price)})',
                    isFullWidth: true,
                    onPressed: isSaving
                        ? null
                        : () async {
                            final client = state.clients
                                .where((c) => c.id == selectedClientId)
                                .firstOrNull;
                            if (client == null) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'This client is no longer available.'),
                                ),
                              );
                              return;
                            }
                            setSheetState(() => isSaving = true);
                            try {
                              await state.recordPayment(PaymentRecord(
                                id: state.newPaymentIdForClient(client.id),
                                clientId: client.id,
                                clientName: client.name,
                                packageId: currentPackage.id,
                                packageTitle: currentPackage.title,
                                amount: currentPackage.price,
                                status: pStatus,
                                date: DateTime.now(),
                              ));
                            } catch (error, stack) {
                              if (!ctx.mounted) return;
                              setSheetState(() => isSaving = false);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(FirebaseErrorMapper.map(
                                    error,
                                    stackTrace: stack,
                                  )),
                                ),
                              );
                              return;
                            }
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    pStatus == PaymentStatus.paid
                                        ? 'Package sale recorded and sessions credited.'
                                        : 'Pending invoice recorded; no sessions were credited.',
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _buildInputField(BuildContext context, String label,
      TextEditingController ctrl, IconData icon,
      {String? serverError,
      ValueChanged<String>? onChanged,
      String? Function(String?)? validator}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultValidator = switch (label) {
      'Full Name' => AtlasValidators.fullName,
      'Email Address' => AtlasValidators.email,
      'Phone Number' => AtlasValidators.phone,
      _ => null,
    };
    final fieldValidator = validator ?? defaultValidator;
    return TextFormField(
      controller: ctrl,
      keyboardType: label == 'Email Address'
          ? TextInputType.emailAddress
          : label == 'Phone Number'
              ? TextInputType.phone
              : null,
      inputFormatters:
          label == 'Phone Number' ? AtlasValidators.phoneInputFormatters : null,
      validator: fieldValidator,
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

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          Text(
            'GYM EXECUTIVE OVERVIEW',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 12),

          // Primary Financial Highlights Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1C1C1E) : Colors.black,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? const Color(0xFF2C2C2E) : Colors.transparent,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'TOTAL RECORDED REVENUE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkGroupedBackground
                            : AppColors.lightGroupedBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'LIVE RECORD',
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  PesoFormatter.format(state.totalRecordedRevenue),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.5,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 16),
                Divider(color: Colors.white.withValues(alpha: 0.15), height: 1),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Gym Net Share',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            PesoFormatter.format(state.gymRevenueShare),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coach Commissions',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            PesoFormatter.format(state.totalCoachCommissions),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending Invoices',
                            style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            PesoFormatter.format(state.pendingPayments),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: state.pendingPayments > 0
                                  ? AppTheme.secondaryText(isDark)
                                  : Colors.white,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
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

          const SizedBox(height: 16),

          // Operational 2x2 Grid Metrics
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context: context,
                  label: 'TOTAL COACHES',
                  value: '${state.totalCoaches}',
                  subvalue:
                      '${state.activeCoachesCount} active · ${state.archivedCoachesCount} archived',
                  icon: Icons.badge_outlined,
                  onTap: onNavigateToCoaches,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  context: context,
                  label: 'TOTAL CLIENTS',
                  value: '${state.totalClients}',
                  subvalue: '${state.activeClientsCount} active memberships',
                  icon: Icons.people_outline,
                  onTap: onNavigateToClients,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  context: context,
                  label: 'SESSIONS COMPLETED',
                  value: '${state.completedSessionsCount}',
                  subvalue:
                      'Out of ${state.totalCoachingSessionsCount} scheduled',
                  icon: Icons.check_circle_outline,
                  onTap: onNavigateToFinance,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  context: context,
                  label: 'REMAINING SESSIONS',
                  value: '${state.totalRemainingClientSessions}',
                  subvalue: '${state.lowSessionClientsCount} renewals due',
                  icon: Icons.timelapse_outlined,
                  onTap: onNavigateToClients,
                  valueColor: state.lowSessionClientsCount > 0
                      ? (isDark ? Colors.white : Colors.black)
                      : null,
                  isDark: isDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Quick Management Actions
          Text(
            'EXECUTIVE ACTIONS',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 10),

          InsetGroupedCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                InsetGroupedListTile(
                  title: 'Add New Fitness Coach',
                  subtitle: 'Register trainer, specialty and commission rate',
                  leading:
                      const Icon(Icons.person_add_alt_1_outlined, size: 22),
                  onTap: () => _showAddCoachSheet(context),
                  showDivider: true,
                ),
                InsetGroupedListTile(
                  title: 'Record Package Sale',
                  subtitle: 'Credit client sessions and record gym revenue',
                  leading: const Icon(Icons.receipt_long_outlined, size: 22),
                  onTap: () => _showRecordPaymentSheet(context),
                  showDivider: true,
                ),
                _ApprovePendingCommissionsTile(state: state),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Low Sessions Renewal Warning Section if any
          if (state.lowSessionClients.isNotEmpty) ...[
            Text(
              'CLIENTS NEEDING RENEWAL',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 10),
            InsetGroupedCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: state.lowSessionClients.map((client) {
                  final coach = state.coaches
                          .where((c) => c.id == client.coachId)
                          .firstOrNull ??
                      Coach(
                        id: '',
                        name: 'Coach unavailable',
                        email: '',
                        phone: '',
                        specialty: '',
                        joinedDate: DateTime.fromMillisecondsSinceEpoch(0),
                      );
                  return ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkGroupedBackground
                            : AppColors.lightGroupedBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.priority_high_rounded,
                          color: AppTheme.secondaryText(isDark),
                          size: 20,
                        ),
                      ),
                    ),
                    title: Text(
                      client.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    subtitle: Text(
                      'Coach: ${coach.name} · ${client.remainingSessions} sessions left',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.secondaryText(isDark)),
                    ),
                    trailing: AppleButton(
                      label: 'Renew',
                      isOutlined: true,
                      onPressed: () => _showRecordPaymentSheet(context),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required BuildContext context,
    required String label,
    required String value,
    required String subvalue,
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
    Color? valueColor,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.hairline(isDark)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppTheme.secondaryText(isDark),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(icon, size: 16, color: AppTheme.secondaryText(isDark)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: valueColor ?? (isDark ? Colors.white : Colors.black),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subvalue,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.secondaryText(isDark),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
