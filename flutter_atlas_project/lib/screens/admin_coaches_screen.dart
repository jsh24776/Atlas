import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/coach_avatar_image.dart';
import '../widgets/inset_grouped_list.dart';
import '../widgets/apple_segmented_control.dart';
import '../widgets/password_field.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';
import '../utils/validators.dart';
import 'admin_coach_detail_screen.dart';

class AdminCoachesScreen extends StatefulWidget {
  final AtlasState state;

  const AdminCoachesScreen({super.key, required this.state});

  @override
  State<AdminCoachesScreen> createState() => _AdminCoachesScreenState();
}

class _AdminCoachesScreenState extends State<AdminCoachesScreen> {
  int _selectedFilterIndex = 0; // 0: All, 1: Active, 2: Archived

  void _showAddCoachSheet(BuildContext context) {
    HapticFeedback.mediumImpact();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final temporaryPasswordCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '40');
    final formKey = GlobalKey<FormState>();
    String? duplicateEmailError;
    bool isSaving = false;
    CommissionType commType = CommissionType.percentage;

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
                      'ADD COACH TO ROSTER',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInput(
                        context, 'Full Name', nameCtrl, Icons.person_outline),
                    const SizedBox(height: 10),
                    _buildInput(
                      context,
                      'Email Address',
                      emailCtrl,
                      Icons.mail_outline,
                      serverError: duplicateEmailError,
                      onChanged: (_) =>
                          setSheetState(() => duplicateEmailError = null),
                    ),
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
                    _buildInput(context, 'Phone Number', phoneCtrl,
                        Icons.phone_outlined),
                    const SizedBox(height: 10),
                    _buildInput(context, 'Specialty & Credentials',
                        specialtyCtrl, Icons.fitness_center_outlined),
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
                    _buildInput(
                      context,
                      commType == CommissionType.percentage
                          ? 'Rate (% e.g. 40)'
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
                      label: isSaving ? 'Creating…' : 'Confirm & Enlist Coach',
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
                                  double.tryParse(rateCtrl.text) ?? 40.0;
                              final newCoach = Coach(
                                id: 'coach_${DateTime.now().millisecondsSinceEpoch}',
                                name: nameCtrl.text.trim(),
                                email: email.toLowerCase(),
                                phone: phoneCtrl.text.trim(),
                                specialty: specialtyCtrl.text.trim().isEmpty
                                    ? 'Strength Coach'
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
                                added = await widget.state.addCoach(
                                  newCoach,
                                  temporaryPassword: temporaryPasswordCtrl.text,
                                );
                              } on Object catch (error, stack) {
                                if (!context.mounted) return;
                                final message = FirebaseErrorMapper.map(
                                  error,
                                  stackTrace: stack,
                                );
                                setSheetState(() => isSaving = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Could not create coach: $message'),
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
                                    content: Text(
                                      'This email is already taken',
                                    ),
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

  static Widget _buildInput(BuildContext context, String label,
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
              : label.contains('Rate')
                  ? TextInputType.number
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

    final filteredCoaches = widget.state.coaches.where((c) {
      if (_selectedFilterIndex == 1) return c.isActive;
      if (_selectedFilterIndex == 2) return !c.isActive;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter Segmented Control
          AppleSegmentedControl(
            labels: [
              'All (${widget.state.totalCoaches})',
              'Active (${widget.state.activeCoachesCount})',
              'Archived (${widget.state.archivedCoachesCount})',
            ],
            selectedIndex: _selectedFilterIndex,
            onChanged: (idx) => setState(() => _selectedFilterIndex = idx),
          ),
          const SizedBox(height: 16),

          // Header with Add Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'COACHING STAFF ROSTER',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
              ),
              GestureDetector(
                onTap: () => _showAddCoachSheet(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.add,
                          size: 14,
                          color: isDark ? Colors.black : Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        'Add Coach',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Coach Cards List
          if (filteredCoaches.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: Text(
                'No coaches found for this status.',
                style: TextStyle(color: AppTheme.secondaryText(isDark)),
              ),
            )
          else
            ...filteredCoaches.map((coach) {
              final assignedClients = widget.state.clients
                  .where((c) => c.isActive && c.coachId == coach.id)
                  .length;
              final completedSessions = widget.state.sessions
                  .where((s) =>
                      s.coachId == coach.id &&
                      s.status == SessionStatus.completed)
                  .length;
              final rateLabel = coach.commissionType ==
                      CommissionType.percentage
                  ? '${(coach.commissionRate * 100).toStringAsFixed(0)}% commission'
                  : '${PesoFormatter.format(coach.commissionRate)}/session';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminCoachDetailScreen(
                            coach: coach, state: widget.state),
                      ),
                    );
                  },
                  child: InsetGroupedCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: isDark
                                  ? const Color(0xFF2C2C2E)
                                  : const Color(0xFFE5E5EA),
                              backgroundImage: coachAvatarImageProvider(
                                  coach.avatarUrl,
                                  photoBase64: coach.photoBase64),
                              child: coach.avatarUrl == null &&
                                      coach.photoBase64 == null
                                  ? Text(coach.name.substring(0, 1),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18))
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          coach.name,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: coach.isActive
                                              ? (isDark
                                                  ? AppColors
                                                      .darkGroupedBackground
                                                  : AppColors
                                                      .lightGroupedBackground)
                                              : (isDark
                                                  ? Colors.white10
                                                  : Colors.black12),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          coach.isActive
                                              ? 'ACTIVE'
                                              : 'ARCHIVED',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            color:
                                                AppTheme.secondaryText(isDark),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    coach.specialty,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.secondaryText(isDark),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: AppTheme.secondaryText(isDark)),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: AppTheme.hairline(isDark)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildMiniStat('Rate', rateLabel, isDark),
                            ),
                            Expanded(
                              child: _buildMiniStat(
                                  'Clients', '$assignedClients active', isDark),
                            ),
                            Expanded(
                              child: _buildMiniStat('Sessions',
                                  '$completedSessions done', isDark),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: AppTheme.secondaryText(isDark)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
