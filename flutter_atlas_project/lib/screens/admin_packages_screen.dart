import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';

class AdminPackagesScreen extends StatefulWidget {
  final AtlasState state;

  const AdminPackagesScreen({super.key, required this.state});

  @override
  State<AdminPackagesScreen> createState() => _AdminPackagesScreenState();
}

class _AdminPackagesScreenState extends State<AdminPackagesScreen> {
  final Set<String> _togglingPackageIds = {};

  void _showAddPackageSheet() {
    HapticFeedback.mediumImpact();
    final titleCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '12');
    final priceCtrl = TextEditingController(text: '950');
    final descCtrl = TextEditingController();
    var isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setSheetState) => Container(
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
                    'CREATE SESSION PACKAGE',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildField('Package Title', titleCtrl,
                      Icons.inventory_2_outlined, isDark),
                  const SizedBox(height: 10),
                  _buildField('Total Sessions Count', countCtrl,
                      Icons.format_list_numbered, isDark,
                      isNum: true),
                  const SizedBox(height: 10),
                  _buildField('Total Package Price (₱)', priceCtrl,
                      Icons.payments_outlined, isDark,
                      isNum: true),
                  const SizedBox(height: 10),
                  _buildField('Description / Target Goal', descCtrl,
                      Icons.notes_outlined, isDark),
                  const SizedBox(height: 20),
                  AppleButton(
                    label: isSaving ? 'Saving…' : 'Save Package Tier',
                    isFullWidth: true,
                    onPressed: isSaving
                        ? null
                        : () async {
                            final title = titleCtrl.text.trim();
                            final total = int.tryParse(countCtrl.text.trim());
                            final price =
                                double.tryParse(priceCtrl.text.trim());
                            if (title.isEmpty ||
                                total == null ||
                                total <= 0 ||
                                price == null ||
                                !price.isFinite ||
                                price <= 0) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Enter a package title, positive session count, and positive price.',
                                  ),
                                ),
                              );
                              return;
                            }
                            final newPkg = SessionPackage(
                              id: 'pkg_${DateTime.now().millisecondsSinceEpoch}',
                              title: title,
                              totalSessions: total,
                              price: price,
                              isActive: true,
                              description: descCtrl.text.trim().isEmpty
                                  ? 'Standard coaching protocol with dedicated trainer.'
                                  : descCtrl.text.trim(),
                            );
                            setSheetState(() => isSaving = true);
                            try {
                              await widget.state.addPackage(newPkg);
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
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Package saved successfully.'),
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
    );
  }

  void _showRecordSaleSheet() {
    HapticFeedback.mediumImpact();
    final activePackages =
        widget.state.packages.where((package) => package.isActive).toList();
    if (activePackages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an active package first.')),
      );
      return;
    }
    final activeClients =
        widget.state.clients.where((client) => client.isActive).toList();
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Add or restore a client to sell a package.')),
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
                    'SELL PACKAGE TO CLIENT',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black),
                  ),
                  const SizedBox(height: 16),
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
                  Text('Select Package Tier',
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
                  Text('Payment Collection Status',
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
                                  ? (isDark ? Colors.white : Colors.black)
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
                        'Complete Sale (${PesoFormatter.format(currentPackage.price)})',
                    isFullWidth: true,
                    onPressed: isSaving
                        ? null
                        : () async {
                            final client = widget.state.clients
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
                              await widget.state.recordPayment(PaymentRecord(
                                id: widget.state
                                    .newPaymentIdForClient(client.id),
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
                            if (mounted) {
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

  Widget _buildField(
      String label, TextEditingController ctrl, IconData icon, bool isDark,
      {bool isNum = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      style:
          TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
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
          // Header Actions
          Row(
            children: [
              Expanded(
                child: Text(
                  'TRAINING SESSION PACKAGES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  GestureDetector(
                    onTap: _showRecordSaleSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Sell Pack',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.black : Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _showAddPackageSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '+ Tier',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Packages Grid / List
          ...widget.state.packages.map((pkg) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InsetGroupedCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pkg.title,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${pkg.totalSessions} Sessions · ${PesoFormatter.format(pkg.pricePerSession)} / session',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.secondaryText(isDark),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              PesoFormatter.format(pkg.price),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (_togglingPackageIds.contains(pkg.id))
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Switch.adaptive(
                                value: pkg.isActive,
                                activeThumbColor:
                                    isDark ? Colors.white : Colors.black,
                                onChanged: (val) async {
                                  setState(
                                      () => _togglingPackageIds.add(pkg.id));
                                  try {
                                    await widget.state
                                        .togglePackageActive(pkg.id);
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
                                  } finally {
                                    if (mounted) {
                                      setState(() =>
                                          _togglingPackageIds.remove(pkg.id));
                                    }
                                  }
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        val
                                            ? 'Package activated.'
                                            : 'Package deactivated.',
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pkg.description,
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.secondaryText(isDark)),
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
