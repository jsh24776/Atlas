import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'data/onboarding_storage.dart';
import 'firebase_firestore.dart';
import 'firebase_options.dart';
import 'models/atlas_models.dart';
import 'state/atlas_state.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/admin_navigation_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/trial_welcome_screen.dart';
import 'screens/subscription_access_gate.dart';
import 'screens/change_password_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  atlasFirestoreInstance().settings = const Settings(
    persistenceEnabled: true,
  );
  runApp(const AtlasApp());
}

class AtlasApp extends StatefulWidget {
  const AtlasApp({super.key, this.state});

  /// Optional state injection keeps widget tests on the same Firebase-backed
  /// code path without connecting them to a real Firebase project.
  final AtlasState? state;

  @override
  State<AtlasApp> createState() => _AtlasAppState();
}

class _AtlasAppState extends State<AtlasApp> {
  late final AtlasState _state;
  final OnboardingStorage _onboarding = OnboardingStorage();
  Timer? _subscriptionStatusTimer;
  late final Future<void> _initializeState;

  // Lives here (not inside the MaterialApp) so it survives login/logout
  // rebuilds. It is independent from auth, subscription and trial state.
  bool _onboardingCompleted = false;
  bool _openRegistrationOnStart = false;

  @override
  void initState() {
    super.initState();
    _state = widget.state ?? AtlasState();
    _initializeState = _initialize();
    _subscriptionStatusTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(_state.refreshSubscriptionStatuses()),
    );
  }

  Future<void> _initialize() async {
    await _state.initialize();
    _onboardingCompleted = await _onboarding.isCompleted();

    // Someone already signed in from before onboarding existed must never see
    // it, not even after their first logout.
    if (!_onboardingCompleted && _state.isLoggedIn) {
      await _onboarding.markCompletedForExistingUser();
      _onboardingCompleted = true;
    }
  }

  Future<void> _handleOnboardingFinished(OnboardingResult result) async {
    try {
      await _onboarding.saveResult(result);
    } catch (error) {
      // Never block the user if local storage fails.
      debugPrint('Could not save onboarding result: $error');
    }
    if (!mounted) return;
    setState(() {
      _onboardingCompleted = true;
      _openRegistrationOnStart =
          result.destination == OnboardingDestination.register;
    });
  }

  @override
  void dispose() {
    _subscriptionStatusTimer?.cancel();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initializeState,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Could not load Atlas data: ${snapshot.error}'),
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        return _buildAuthenticatedApp();
      },
    );
  }

  Widget _buildAuthenticatedApp() {
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        final Widget initialScreen;
        if (!_state.isLoggedIn || _state.currentRole == null) {
          // First launch shows onboarding; every later launch goes straight
          // to the existing login screen.
          initialScreen = _onboardingCompleted
              ? LoginScreen(
                  state: _state,
                  initialOpenRegistration: _openRegistrationOnStart,
                )
              : OnboardingScreen(onFinished: _handleOnboardingFinished);
        } else if (_state.passwordChangeRequired) {
          initialScreen = ChangePasswordScreen(state: _state);
        } else if (_state.trialWelcomeGymId != null) {
          initialScreen = TrialWelcomeScreen(
            state: _state,
            gymId: _state.trialWelcomeGymId!,
          );
        } else if (_state.currentGymId != null) {
          initialScreen = SubscriptionAccessGate(
            state: _state,
            gymId: _state.currentGymId!,
            role: _state.currentRole!,
          );
        } else if (_state.currentRole == UserRole.admin) {
          initialScreen = AdminNavigationScreen(state: _state);
        } else {
          initialScreen = MainNavigationScreen(state: _state);
        }

        return MaterialApp(
          // The key forces a fresh MaterialApp when the session changes or
          // onboarding finishes, so `home` is re-evaluated.
          key: ValueKey<String>(
            '${_state.authSessionRevision}|$_onboardingCompleted',
          ),
          title: 'ATLAS Gym & Performance',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _state.themeMode,
          home: initialScreen,
        );
      },
    );
  }
}
