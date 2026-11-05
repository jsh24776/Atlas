import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

class GymRegistrationScreen extends StatefulWidget {
  final AtlasState state;

  const GymRegistrationScreen({super.key, required this.state});

  @override
  State<GymRegistrationScreen> createState() => _GymRegistrationScreenState();
}

class _GymRegistrationScreenState extends State<GymRegistrationScreen> {
  final _gymFormKey = GlobalKey<FormState>();
  final _ownerFormKey = GlobalKey<FormState>();
  final _gymName = TextEditingController();
  final _gymEmail = TextEditingController();
  final _gymPhone = TextEditingController();
  final _gymAddress = TextEditingController();
  final _gymType = TextEditingController();
  final _ownerName = TextEditingController();
  final _ownerEmail = TextEditingController();
  final _ownerPhone = TextEditingController();
  final _ownerUsername = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  int _step = 0;
  bool _isLoading = false;
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;
  String? _gymLogoPath;
  String? _error;

  @override
  void dispose() {
    _gymName.dispose();
    _gymEmail.dispose();
    _gymPhone.dispose();
    _gymAddress.dispose();
    _gymType.dispose();
    _ownerName.dispose();
    _ownerEmail.dispose();
    _ownerPhone.dispose();
    _ownerUsername.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) =>
      (value?.trim().isEmpty ?? true) ? 'Enter $label.' : null;

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter an email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  Future<void> _chooseLogo() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (!mounted || image == null) return;
      final directory = await getApplicationDocumentsDirectory();
      final logos = Directory(
        '${directory.path}${Platform.pathSeparator}gym_logos',
      );
      await logos.create(recursive: true);
      final extension = image.name.contains('.')
          ? image.name.substring(image.name.lastIndexOf('.'))
          : '.jpg';
      final logo = await File(image.path).copy(
        '${logos.path}${Platform.pathSeparator}gym_${DateTime.now().microsecondsSinceEpoch}$extension',
      );
      if (mounted) setState(() => _gymLogoPath = logo.path);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _error =
          'Could not select the gym logo: ${error.message ?? error.code}');
    } on FileSystemException catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not save the gym logo: ${error.message}');
    }
  }

  Future<void> _submit() async {
    if (_isLoading || !_ownerFormKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await widget.state.registerGymOwner(
        gymName: _gymName.text,
        gymEmail: _gymEmail.text,
        gymContactNumber: _gymPhone.text,
        gymAddress: _gymAddress.text,
        gymType: _gymType.text,
        gymLogoPath: _gymLogoPath,
        ownerName: _ownerName.text,
        ownerEmail: _ownerEmail.text,
        ownerUsername: _ownerUsername.text,
        ownerContactNumber: _ownerPhone.text,
        password: _password.text,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
    } on ArgumentError catch (error) {
      setState(() {
        _isLoading = false;
        _error = error.message.toString();
      });
    } on StateError catch (error) {
      setState(() {
        _isLoading = false;
        _error = error.message;
      });
    }
  }

  Widget _textField({
    Key? key,
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      key: key,
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: obscureText ? 1 : maxLines,
      onChanged: onChanged,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: suffixIcon,
      ),
    );
  }

  Widget _gymStep() {
    return Form(
      key: _gymFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Gym information',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          InsetGroupedCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _textField(
                  key: const Key('registration-gym-name'),
                  controller: _gymName,
                  label: 'Gym name *',
                  validator: (value) => _required(value, 'your gym name'),
                ),
                _textField(
                  key: const Key('registration-gym-email'),
                  controller: _gymEmail,
                  label: 'Gym email *',
                  validator: _emailValidator,
                  keyboardType: TextInputType.emailAddress,
                ),
                _textField(
                  key: const Key('registration-gym-phone'),
                  controller: _gymPhone,
                  label: 'Gym contact number *',
                  validator: (value) =>
                      _required(value, 'a gym contact number'),
                  keyboardType: TextInputType.phone,
                ),
                _textField(
                  key: const Key('registration-gym-address'),
                  controller: _gymAddress,
                  label: 'Gym address *',
                  validator: (value) => _required(value, 'the gym address'),
                  maxLines: 2,
                ),
                _textField(
                  key: const Key('registration-gym-type'),
                  controller: _gymType,
                  label: 'Gym type (optional)',
                  validator: (_) => null,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _chooseLogo,
            icon: const Icon(Icons.image_outlined),
            label: Text(_gymLogoPath == null
                ? 'Upload gym logo (optional)'
                : 'Gym logo selected'),
          ),
        ],
      ),
    );
  }

  Widget _ownerStep() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final password = _password.text;
    final passwordStrength = password.isEmpty
        ? 0
        : [
            password.length >= 8,
            RegExp(r'[A-Z]').hasMatch(password),
            RegExp(r'[0-9]').hasMatch(password),
            RegExp(r'[^A-Za-z0-9]').hasMatch(password),
          ].where((meetsRequirement) => meetsRequirement).length;
    final strengthLabel = switch (passwordStrength) {
      0 => '',
      1 => 'Weak',
      2 => 'Fair',
      3 => 'Good',
      _ => 'Strong',
    };
    return Form(
      key: _ownerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Gym owner account',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          InsetGroupedCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                _textField(
                  key: const Key('registration-owner-name'),
                  controller: _ownerName,
                  label: 'Full name *',
                  validator: (value) => _required(value, 'your full name'),
                ),
                _textField(
                  key: const Key('registration-owner-email'),
                  controller: _ownerEmail,
                  label: 'Email address *',
                  validator: _emailValidator,
                  keyboardType: TextInputType.emailAddress,
                ),
                _textField(
                  key: const Key('registration-owner-phone'),
                  controller: _ownerPhone,
                  label: 'Contact number *',
                  validator: (value) => _required(value, 'a contact number'),
                  keyboardType: TextInputType.phone,
                ),
                _textField(
                  key: const Key('registration-owner-username'),
                  controller: _ownerUsername,
                  label: 'Username (optional)',
                  validator: (_) => null,
                ),
                _textField(
                  key: const Key('registration-owner-password'),
                  controller: _password,
                  label: 'Password * (at least 8 characters)',
                  validator: (value) {
                    if ((value ?? '').length < 8) {
                      return 'Use at least 8 characters.';
                    }
                    return null;
                  },
                  obscureText: !_passwordVisible,
                  onChanged: (_) => setState(() {}),
                  suffixIcon: IconButton(
                    tooltip:
                        _passwordVisible ? 'Hide password' : 'Show password',
                    onPressed: () =>
                        setState(() => _passwordVisible = !_passwordVisible),
                    icon: Icon(_passwordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                  ),
                ),
                if (password.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Password strength: $strengthLabel',
                            style: TextStyle(
                              color: AppTheme.secondaryText(isDark),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        for (var index = 0; index < 4; index++)
                          Container(
                            width: 24,
                            height: 4,
                            margin: const EdgeInsets.only(left: 4),
                            color: index < passwordStrength
                                ? (isDark ? Colors.white : Colors.black)
                                : (isDark ? Colors.white12 : Colors.black12),
                          ),
                      ],
                    ),
                  ),
                ],
                _textField(
                  key: const Key('registration-owner-confirm-password'),
                  controller: _confirmPassword,
                  label: 'Confirm password *',
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match.'
                      : null,
                  obscureText: !_confirmPasswordVisible,
                  suffixIcon: IconButton(
                    tooltip: _confirmPasswordVisible
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: () => setState(
                      () => _confirmPasswordVisible = !_confirmPasswordVisible,
                    ),
                    icon: Icon(_confirmPasswordVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'This creates a local demo Gym Owner account. No payment is collected here.',
            style: TextStyle(
              color: AppTheme.secondaryText(isDark),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register your gym'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (_step == 1) {
              setState(() {
                _step = 0;
                _error = null;
              });
            } else {
              Navigator.of(context).pop();
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                LinearProgressIndicator(value: _step == 0 ? 0.5 : 1),
                const SizedBox(height: 12),
                Text('STEP ${_step + 1} OF 2',
                    style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _step == 0
                      ? KeyedSubtree(key: const ValueKey(0), child: _gymStep())
                      : KeyedSubtree(
                          key: const ValueKey(1), child: _ownerStep()),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    key: const Key('registration-error'),
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (_step == 0)
                  AppleButton(
                    key: const Key('registration-continue'),
                    label: 'Continue',
                    isFullWidth: true,
                    onPressed: () {
                      if (_gymFormKey.currentState!.validate()) {
                        setState(() {
                          _step = 1;
                          _error = null;
                        });
                      }
                    },
                  )
                else ...[
                  AppleButton(
                    key: const Key('registration-submit'),
                    label:
                        _isLoading ? 'Creating account…' : 'Create Gym Account',
                    isFullWidth: true,
                    onPressed: _isLoading ? null : _submit,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => setState(() {
                              _step = 0;
                              _error = null;
                            }),
                    child: const Text('Back to gym information'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
