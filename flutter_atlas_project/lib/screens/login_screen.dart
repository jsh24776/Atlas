import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';
import '../widgets/onboarding_widgets.dart';
import 'gym_registration_screen.dart';

class LoginScreen extends StatefulWidget {
  final AtlasState state;
  final bool initialOpenRegistration;

  const LoginScreen({
    super.key,
    required this.state,
    this.initialOpenRegistration = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String? _loginError;

  @override
  void initState() {
    super.initState();
    if (widget.initialOpenRegistration) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => GymRegistrationScreen(
              state: widget.state,
            ),
          ),
        );
      });
    }
  }

  Future<void> _performLogin() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _isLoading = true;
      _loginError = null;
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final success = await widget.state.login(
      _emailController.text,
      _passwordController.text,
    );
    if (!success) {
      setState(() {
        _isLoading = false;
        _loginError = 'Email or password is incorrect.';
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    const Center(
                      child: AtlasLogo(size: 56),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        'ATLAS',
                        style:
                            Theme.of(context).textTheme.displayLarge?.copyWith(
                                  letterSpacing: 4,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 24,
                                ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'BUILT FOR THE WORK BEHIND THE RESULTS',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              letterSpacing: 1.2,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Text(
                      'SIGN IN',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                    ),
                    const SizedBox(height: 8),
                    InsetGroupedCard(
                      child: Column(
                        children: [
                          TextFormField(
                            key: const Key('login-email'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              fontSize: 15,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              labelText: 'Email Address',
                              labelStyle: TextStyle(
                                fontSize: 13,
                                color: AppTheme.secondaryText(isDark),
                              ),
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                size: 20,
                                color: AppTheme.secondaryText(isDark),
                              ),
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (email.isEmpty) return 'Enter your email.';
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(email)) {
                                return 'Enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                          Divider(
                            height: 1,
                            color: AppTheme.hairline(isDark),
                          ),
                          TextFormField(
                            key: const Key('login-password'),
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _performLogin(),
                            style: TextStyle(
                              fontSize: 15,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              labelText: 'Password',
                              labelStyle: TextStyle(
                                fontSize: 13,
                                color: AppTheme.secondaryText(isDark),
                              ),
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                size: 20,
                                color: AppTheme.secondaryText(isDark),
                              ),
                              suffixIcon: IconButton(
                                key: const Key('toggle-password-visibility'),
                                tooltip: _isPasswordVisible
                                    ? 'Hide password'
                                    : 'Show password',
                                onPressed: () => setState(
                                  () =>
                                      _isPasswordVisible = !_isPasswordVisible,
                                ),
                                icon: Icon(
                                  _isPasswordVisible
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 20,
                                  color: AppTheme.secondaryText(isDark),
                                ),
                              ),
                            ),
                            validator: (value) => (value ?? '').isEmpty
                                ? 'Enter your password.'
                                : null,
                          ),
                        ],
                      ),
                    ),
                    if (_loginError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _loginError!,
                        key: const Key('login-error'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ApplePillButton(
                      key: const Key('login-submit'),
                      label: _isLoading ? 'Signing In…' : 'Log In',
                      icon: _isLoading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isDark ? Colors.black : Colors.white,
                              ),
                            )
                          : null,
                      onPressed: _isLoading ? null : _performLogin,
                      width: double.infinity,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: const Key('open-gym-registration'),
                      onPressed: _isLoading
                          ? null
                          : () async {
                              await Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => GymRegistrationScreen(
                                    state: widget.state,
                                  ),
                                ),
                              );
                            },
                      child: const Text('Register a new gym'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
