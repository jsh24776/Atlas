import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../data/subscription_plan.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

typedef SubmitSubscriptionPayment = Future<SubscriptionPaymentRecord> Function({
  required String gymId,
  required SubscriptionPaymentMethod method,
  required SubscriptionPaymentStatus outcome,
  String? bankReference,
  String? proofPath,
});

class SubscriptionPaymentPortalScreen extends StatefulWidget {
  final GymRecord gym;
  final SubmitSubscriptionPayment onSubmit;
  final VoidCallback onBack;
  final ValueChanged<SubscriptionPaymentRecord> onSubmitted;

  const SubscriptionPaymentPortalScreen({
    super.key,
    required this.gym,
    required this.onSubmit,
    required this.onBack,
    required this.onSubmitted,
  });

  @override
  State<SubscriptionPaymentPortalScreen> createState() =>
      _SubscriptionPaymentPortalScreenState();
}

class _SubscriptionPaymentPortalScreenState
    extends State<SubscriptionPaymentPortalScreen> {
  final _bankReferenceController = TextEditingController();
  SubscriptionPaymentMethod _method = SubscriptionPaymentMethod.gcash;
  SubscriptionPaymentStatus _outcome = SubscriptionPaymentStatus.successful;
  String? _proofPath;
  String? _error;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _bankReferenceController.dispose();
    super.dispose();
  }

  String _methodLabel(SubscriptionPaymentMethod method) => switch (method) {
        SubscriptionPaymentMethod.gcash => 'GCash',
        SubscriptionPaymentMethod.maya => 'Maya',
        SubscriptionPaymentMethod.bankTransfer => 'Bank Transfer',
      };

  String _outcomeLabel(SubscriptionPaymentStatus outcome) => switch (outcome) {
        SubscriptionPaymentStatus.successful => 'Successful',
        SubscriptionPaymentStatus.pending => 'Pending',
        SubscriptionPaymentStatus.failed => 'Failed',
        SubscriptionPaymentStatus.cancelled => 'Cancelled',
      };

  Future<void> _chooseProof() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (!mounted || image == null) return;
      final file = File(image.path);
      if (await file.length() > 4 * 1024 * 1024) {
        setState(() => _error = 'Choose a proof image smaller than 4 MB.');
        return;
      }
      final directory = await getApplicationDocumentsDirectory();
      final proofDirectory = Directory(
        '${directory.path}${Platform.pathSeparator}payment_proofs',
      );
      await proofDirectory.create(recursive: true);
      final extension = image.name.contains('.')
          ? image.name.substring(image.name.lastIndexOf('.'))
          : '.jpg';
      final proof = await file.copy(
        '${proofDirectory.path}${Platform.pathSeparator}proof_${DateTime.now().microsecondsSinceEpoch}$extension',
      );
      if (!mounted) return;
      setState(() {
        _proofPath = proof.path;
        _error = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _error =
          'Could not select the proof image: ${error.message ?? error.code}');
    } on FileSystemException catch (error) {
      if (!mounted) return;
      setState(
          () => _error = 'Could not save the proof image: ${error.message}');
    }
  }

  Future<void> _submit() async {
    if (_method == SubscriptionPaymentMethod.bankTransfer &&
        _bankReferenceController.text.trim().isEmpty) {
      setState(() => _error = 'Enter the bank transfer reference number.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final payment = await widget.onSubmit(
        gymId: widget.gym.gymId,
        method: _method,
        outcome: _outcome,
        bankReference: _bankReferenceController.text.trim(),
        proofPath: _proofPath,
      );
      if (mounted) widget.onSubmitted(payment);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      key: const Key('subscription-payment-portal'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        TextButton.icon(
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Back to plan'),
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Demo Payment Portal',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Choose a payment method for ${widget.gym.gymName}.',
          style: TextStyle(color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DEMO ONLY - NO REAL MONEY WILL BE TRANSFERRED.',
                style: TextStyle(
                  color: AppTheme.secondaryText(isDark),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const _PaymentSummaryRow(
                label: 'Plan',
                value: AtlasMonthlyPlan.name,
              ),
              const SizedBox(height: 8),
              _PaymentSummaryRow(
                label: 'Amount due',
                value: AtlasMonthlyPlan.priceLabel,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Payment method',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SubscriptionPaymentMethod.values.map((method) {
            return ChoiceChip(
              key: Key('payment-method-${method.name}'),
              label: Text(_methodLabel(method)),
              selected: _method == method,
              selectedColor: isDark ? Colors.white24 : Colors.black12,
              side: BorderSide(color: AppTheme.hairline(isDark)),
              onSelected: (_) => setState(() {
                _method = method;
                _error = null;
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        InsetGroupedCard(
          child: _method == SubscriptionPaymentMethod.bankTransfer
              ? _buildBankTransfer(isDark)
              : _buildWalletInstructions(isDark),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Demo result',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Select the simulated outcome for this test transaction.',
                style: TextStyle(color: AppTheme.secondaryText(isDark)),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<SubscriptionPaymentStatus>(
                key: const Key('payment-demo-outcome'),
                initialValue: _outcome,
                decoration: const InputDecoration(
                  labelText: 'Simulated payment status',
                ),
                items: SubscriptionPaymentStatus.values
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(_outcomeLabel(status)),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (status) {
                        if (status != null) setState(() => _outcome = status);
                      },
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            key: const Key('payment-error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        AppleButton(
          key: const Key('payment-submit'),
          label: _isSubmitting
              ? 'Processing...'
              : _method == SubscriptionPaymentMethod.bankTransfer
                  ? 'Confirm Bank Transfer'
                  : 'Continue Payment',
          isFullWidth: true,
          onPressed: _isSubmitting ? null : _submit,
        ),
        const SizedBox(height: 10),
        Text(
          'Never enter or share a PIN, OTP, or banking password in this demo.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.secondaryText(isDark),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildWalletInstructions(bool isDark) {
    final name = _methodLabel(_method);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$name demo checkout',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Continue to simulate a $name payment. No wallet app will open, and no wallet credentials are collected.',
          style: TextStyle(color: AppTheme.secondaryText(isDark)),
        ),
      ],
    );
  }

  Widget _buildBankTransfer(bool isDark) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FICTIONAL DEMO BANK DETAILS',
            style: TextStyle(
              color: AppTheme.secondaryText(isDark),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text('Bank: Atlas Demo Bank (not a real bank)'),
          const SizedBox(height: 4),
          const Text('Account name: Atlas Demo Account (fictional)'),
          const SizedBox(height: 4),
          const Text('Account number: 0000-0000-0000 (fictional)'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('payment-bank-reference'),
            controller: _bankReferenceController,
            decoration: const InputDecoration(
              labelText: 'Transfer reference number',
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('payment-proof-upload'),
            onPressed: _isSubmitting ? null : _chooseProof,
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(
              _proofPath == null ? 'Upload optional proof' : 'Proof selected',
            ),
          ),
          if (_proofPath != null)
            Text(
              _proofPath!.split(Platform.pathSeparator).last,
              style: TextStyle(
                color: AppTheme.secondaryText(isDark),
                fontSize: 12,
              ),
            ),
        ],
      );
}

class _PaymentSummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _PaymentSummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppTheme.secondaryText(
                  Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
}
