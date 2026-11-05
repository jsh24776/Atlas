import 'package:flutter/material.dart';

import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

class ChangePasswordScreen extends StatefulWidget {
  final AtlasState state;

  const ChangePasswordScreen({super.key, required this.state});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    final isRequired = widget.state.passwordChangeRequired;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final changed = await widget.state.changeCurrentAccountPassword(
        currentPassword: isRequired ? null : _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;
      if (!changed) {
        setState(() {
          _isLoading = false;
          _error = isRequired
              ? 'Could not update your password. Please try again.'
              : 'Current password is incorrect.';
        });
      }
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not save your password: $error';
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not save your password: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRequired = widget.state.passwordChangeRequired;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !isRequired,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !isRequired,
          title: Text(isRequired ? 'Set Your Password' : 'Change Password'),
          actions: [
            if (isRequired)
              TextButton(
                onPressed: widget.state.logout,
                child: const Text('Sign Out'),
              ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isRequired
                            ? 'Create a new password before continuing.'
                            : 'Choose a new password for your account.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.secondaryText(isDark),
                            ),
                      ),
                      const SizedBox(height: 20),
                      InsetGroupedCard(
                        child: Column(
                          children: [
                            if (!isRequired) ...[
                              TextFormField(
                                key: const Key('current-password'),
                                controller: _currentPasswordController,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  labelText: 'Current password',
                                ),
                                validator: (value) =>
                                    (value ?? '').isEmpty ? 'Required.' : null,
                              ),
                              Divider(color: AppTheme.hairline(isDark)),
                            ],
                            TextFormField(
                              key: const Key('new-password'),
                              controller: _newPasswordController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                labelText: 'New password',
                              ),
                              validator: (value) {
                                if ((value ?? '').trim().length < 8) {
                                  return 'Use at least 8 characters.';
                                }
                                return null;
                              },
                            ),
                            Divider(color: AppTheme.hairline(isDark)),
                            TextFormField(
                              key: const Key('confirm-password'),
                              controller: _confirmPasswordController,
                              obscureText: true,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                labelText: 'Confirm new password',
                              ),
                              validator: (value) =>
                                  value != _newPasswordController.text
                                      ? 'Passwords do not match.'
                                      : null,
                            ),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      ApplePillButton(
                        key: const Key('save-password'),
                        label: _isLoading ? 'Saving…' : 'Save Password',
                        onPressed: _isLoading ? null : _submit,
                        width: double.infinity,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
