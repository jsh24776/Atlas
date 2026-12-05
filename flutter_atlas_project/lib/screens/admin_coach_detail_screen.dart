import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/coach_avatar_image.dart';
import '../widgets/inset_grouped_list.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';
import '../utils/validators.dart';

class AdminCoachDetailScreen extends StatefulWidget {
  final Coach coach;
  final AtlasState state;

  const AdminCoachDetailScreen(
      {super.key, required this.coach, required this.state});

  @override
  State<AdminCoachDetailScreen> createState() => _AdminCoachDetailScreenState();
}

class _AdminCoachDetailScreenState extends State<AdminCoachDetailScreen> {
  Future<void> _showEditCoachDialog(Coach coach) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: coach.name);
    final phoneController = TextEditingController(text: coach.phone);
    final specialtyController = TextEditingController(text: coach.specialty);
    final rateController = TextEditingController(
      text: coach.commissionType == CommissionType.percentage
          ? (coach.commissionRate * 100).toStringAsFixed(0)
          : coach.commissionRate.toStringAsFixed(0),
    );
    var isSaving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit coach'),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: AtlasValidators.fullName,
                  ),
                  TextFormField(
                    initialValue: coach.email,
                    readOnly: true,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: AtlasValidators.phoneInputFormatters,
                    decoration:
                        const InputDecoration(labelText: 'Phone number'),
                    validator: AtlasValidators.phone,
                  ),
                  TextFormField(
                    controller: specialtyController,
                    decoration: const InputDecoration(labelText: 'Specialty'),
                  ),
                  TextFormField(
                    controller: rateController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText:
                          coach.commissionType == CommissionType.percentage
                              ? 'Commission rate (%)'
                              : 'Commission per session',
                    ),
                    validator: (value) {
                      final rate = double.tryParse(value?.trim() ?? '');
                      if (rate == null || !rate.isFinite || rate < 0) {
                        return 'Enter a valid commission rate';
                      }
                      if (coach.commissionType == CommissionType.percentage &&
                          rate > 100) {
                        return 'Percentage must be 100 or less';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (formKey.currentState?.validate() != true) return;
                      setDialogState(() => isSaving = true);
                      final enteredRate =
                          double.parse(rateController.text.trim());
                      try {
                        await widget.state.updateAdminCoachDetails(
                          coachId: coach.id,
                          name: nameController.text,
                          phone: phoneController.text,
                          specialty: specialtyController.text,
                          commissionRate:
                              coach.commissionType == CommissionType.percentage
                                  ? enteredRate / 100
                                  : enteredRate,
                        );
                      } catch (error, stack) {
                        if (!mounted) return;
                        setDialogState(() => isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(FirebaseErrorMapper.map(
                              error,
                              stackTrace: stack,
                            )),
                          ),
                        );
                        return;
                      }
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) setState(() {});
                    },
              child: Text(isSaving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    phoneController.dispose();
    specialtyController.dispose();
    rateController.dispose();
  }

  void _showReassignClientSheet(Client client) {
    HapticFeedback.mediumImpact();
    final activeCoaches = widget.state.coaches
        .where((coach) => coach.isActive && coach.id != widget.coach.id)
        .toList();
    if (activeCoaches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other active coach is available.')),
      );
      return;
    }
    String newCoachId = activeCoaches.first.id;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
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
                      color:
                          AppTheme.secondaryText(isDark).withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'REASSIGN ${client.name.toUpperCase()}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Text(
                  'Select new primary coach:',
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.secondaryText(isDark)),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: newCoachId,
                  decoration: InputDecoration(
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
                AppleButton(
                  label: 'Confirm Reassignment',
                  isFullWidth: true,
                  onPressed: () async {
                    try {
                      await widget.state.reassignClient(
                        client.id,
                        newCoachId,
                      );
                    } catch (error, stack) {
                      if (!ctx.mounted) return;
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
                    setState(() {});
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final coach = widget.state.coaches
        .firstWhere((c) => c.id == widget.coach.id, orElse: () => widget.coach);
    final assignedClients = widget.state.clients
        .where((c) => c.isActive && c.coachId == coach.id)
        .toList();
    final coachCommissions =
        widget.state.commissions.where((c) => c.coachId == coach.id).toList();
    final totalEarned =
        coachCommissions.fold(0.0, (sum, c) => sum + c.commissionAmount);
    final pendingPayout = coachCommissions
        .where((c) => c.status == CommissionStatus.pending)
        .fold(0.0, (sum, c) => sum + c.commissionAmount);

    return Scaffold(
      appBar: AppBar(
        title: Text(coach.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit coach details',
            onPressed: () => _showEditCoachDialog(coach),
          ),
          IconButton(
            icon: Icon(coach.isActive
                ? Icons.archive_outlined
                : Icons.unarchive_outlined),
            tooltip: coach.isActive ? 'Archive Coach' : 'Restore Coach',
            onPressed: () async {
              try {
                await widget.state.toggleCoachActive(coach.id);
              } catch (error, stack) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(FirebaseErrorMapper.map(
                      error,
                      stackTrace: stack,
                    )),
                  ),
                );
                return;
              }
              if (!context.mounted) return;
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      coach.isActive ? 'Coach archived' : 'Coach restored'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Coach Profile Card
            InsetGroupedCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFE5E5EA),
                    backgroundImage: coachAvatarImageProvider(
                      coach.avatarUrl,
                      photoBase64: coach.photoBase64,
                    ),
                    child: coach.avatarUrl == null && coach.photoBase64 == null
                        ? Text(coach.name.substring(0, 1),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 24))
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    coach.name,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    coach.specialty,
                    style: TextStyle(
                        fontSize: 13, color: AppTheme.secondaryText(isDark)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: coach.certifications.map((cert) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cert,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.secondaryText(isDark)),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Divider(height: 1, color: AppTheme.hairline(isDark)),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMetric('Total Earned',
                          PesoFormatter.format(totalEarned), isDark),
                      _buildMetric(
                        'Pending Payout',
                        PesoFormatter.format(pendingPayout),
                        isDark,
                        color: AppTheme.secondaryText(isDark),
                      ),
                      _buildMetric(
                        'Rate',
                        coach.commissionType == CommissionType.percentage
                            ? '${(coach.commissionRate * 100).toStringAsFixed(0)}%'
                            : PesoFormatter.format(coach.commissionRate),
                        isDark,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Assigned Clients
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ASSIGNED CLIENT ROSTER (${assignedClients.length})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (assignedClients.isEmpty)
              InsetGroupedCard(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No clients currently assigned to this coach.',
                    style: TextStyle(
                        color: AppTheme.secondaryText(isDark), fontSize: 13),
                  ),
                ),
              )
            else
              InsetGroupedCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: assignedClients.map((client) {
                    return InsetGroupedListTile(
                      title: client.name,
                      subtitle:
                          '${client.remainingSessions} sessions left · Goal: ${client.goal}',
                      trailing: TextButton(
                        onPressed: () => _showReassignClientSheet(client),
                        child: const Text('Reassign',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      showDivider: client != assignedClients.last,
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 20),

            // Recent Sessions Commission Log
            Text(
              'COMMISSION LOG',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 10),

            if (coachCommissions.isEmpty)
              InsetGroupedCard(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No commission records for this coach yet.',
                    style: TextStyle(
                        color: AppTheme.secondaryText(isDark), fontSize: 13),
                  ),
                ),
              )
            else
              InsetGroupedCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: coachCommissions.map((comm) {
                    final statusColor = comm.status == CommissionStatus.paid
                        ? (isDark ? Colors.white : Colors.black)
                        : AppTheme.secondaryText(isDark);

                    return InsetGroupedListTile(
                      title: comm.clientName,
                      subtitle:
                          'Session: ${PesoFormatter.format(comm.sessionRevenue)} · Commission: ${PesoFormatter.format(comm.commissionAmount)}',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          comm.status.name.toUpperCase(),
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: statusColor),
                        ),
                      ),
                      showDivider: comm != coachCommissions.last,
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String label, String value, bool isDark, {Color? color}) {
    return Column(
      children: [
        Text(label,
            style:
                TextStyle(fontSize: 11, color: AppTheme.secondaryText(isDark))),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color ?? (isDark ? Colors.white : Colors.black),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
