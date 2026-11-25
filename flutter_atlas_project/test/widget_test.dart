import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:atlas/main.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/models/gym_account.dart';
import 'package:atlas/models/subscription_payment.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:atlas/widgets/coach_avatar_image.dart';

Map<String, Object?> _expiredRegistrationData() => {
      'gyms': [
        {
          'gymId': 'demo_gym',
          'gymName': 'Expired Demo Gym',
          'gymEmail': 'admin@atlas-gym.com',
          'contactNumber': '',
          'address': '',
          'ownerId': 'demo_owner',
          'createdAt': '2020-01-01T00:00:00.000',
          'trialStartDate': '2020-01-01T00:00:00.000',
          'trialEndDate': '2020-01-08T00:00:00.000',
          'subscriptionStatus': 'freeTrial',
        },
      ],
      'accounts': [],
      'payments': [],
    };

Future<void> _signIn(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Client _client({
  String id = 'client_widget_test',
  String name = 'Test Athlete',
  String coachId = 'coach_alex',
}) =>
    Client(
      id: id,
      name: name,
      age: 30,
      weightKg: 75,
      level: 'Beginner',
      goal: 'Strength',
      phone: '',
      email: 'athlete@example.com',
      currentWorkoutType: WorkoutType.rest,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: const [],
      coachId: coachId,
      totalSessionsPurchased: 0,
      remainingSessions: 0,
      completedSessionsCount: 0,
      paymentStatus: PaymentStatus.pending,
    );

void main() {
  test('authentication starts signed out and only accepts mock credentials',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    expect(state.isLoggedIn, isFalse);
    expect(state.currentRole, isNull);
    expect(await state.login('admin@atlas-gym.com', 'wrong'), isFalse);
    expect(state.isLoggedIn, isFalse);

    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);
    expect(state.currentRole, UserRole.admin);
    state.logout();
    expect(state.isLoggedIn, isFalse);
    expect(state.currentRole, isNull);

    expect(await state.login('coach@atlas-gym.com', 'coach123'), isTrue);
    expect(state.currentRole, UserRole.coach);
  });

  test('admin client edits, archive, restore, and roster persist locally',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    expect(await state.login('coach@atlas-gym.com', 'coach123'), isTrue);
    await expectLater(
      state.setClientActive('c1', isActive: false),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      state.updateClient(_client().copyWith(name: 'Not Allowed')),
      throwsA(isA<StateError>()),
    );
    state.logout();
    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);

    final originalClient = _client();
    await state.addClient(originalClient);
    await state.updateClient(
      originalClient.copyWith(
        name: 'Marcus Updated',
        email: 'marcus.updated@example.com',
        age: 33,
      ),
    );
    await state.reassignClient(originalClient.id, 'coach_elena');
    await state.setClientActive(originalClient.id, isActive: false);
    expect(
        state.clients
            .firstWhere((client) => client.id == originalClient.id)
            .isActive,
        isFalse);

    final restoredState = AtlasState();
    await restoredState.initialize();
    expect(
        await restoredState.login('admin@atlas-gym.com', 'admin123'), isTrue);
    final archivedClient = restoredState.clients
        .firstWhere((client) => client.id == originalClient.id);
    expect(archivedClient.name, 'Marcus Updated');
    expect(archivedClient.email, 'marcus.updated@example.com');
    expect(archivedClient.age, 33);
    expect(archivedClient.coachId, 'coach_elena');
    expect(archivedClient.isActive, isFalse);
    expect(restoredState.archivedClientsCount, 1);
    expect(restoredState.activeClientsCount, 0);

    await restoredState.setClientActive(originalClient.id, isActive: true);
    expect(
      restoredState.clients
          .firstWhere((client) => client.id == originalClient.id)
          .isActive,
      isTrue,
    );
  });

  test('admin-created coach account requires and persists a password change',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);

    final added = await state.addCoach(
      Coach(
        id: 'coach_new_1',
        name: 'Jordan Coach',
        email: 'jordan@atlas.example',
        phone: '+1 555 0102',
        specialty: 'Strength',
        joinedDate: DateTime(2026, 1, 1),
      ),
      temporaryPassword: 'Temporary123',
    );
    expect(added, isTrue);
    expect(
      await state.addCoach(
        Coach(
          id: 'coach_new_2',
          name: 'Duplicate Coach',
          email: 'jordan@atlas.example',
          phone: '',
          specialty: 'Strength',
          joinedDate: DateTime(2026, 1, 1),
        ),
        temporaryPassword: 'Temporary123',
      ),
      isFalse,
    );

    state.logout();
    expect(
      await state.login('jordan@atlas.example', 'Temporary123'),
      isTrue,
    );
    expect(state.currentRole, UserRole.coach);
    expect(state.currentCoachId, 'coach_new_1');
    expect(state.passwordChangeRequired, isTrue);
    expect(
      await state.changeCurrentAccountPassword(newPassword: 'CoachNew123'),
      isTrue,
    );
    expect(state.passwordChangeRequired, isFalse);

    state.logout();
    expect(
      await state.login('jordan@atlas.example', 'Temporary123'),
      isFalse,
    );
    expect(await state.login('jordan@atlas.example', 'CoachNew123'), isTrue);
    expect(
      await state.changeCurrentAccountPassword(
        currentPassword: 'incorrect',
        newPassword: 'CoachUpdated123',
      ),
      isFalse,
    );
    expect(
      await state.changeCurrentAccountPassword(
        currentPassword: 'CoachNew123',
        newPassword: 'CoachUpdated123',
      ),
      isTrue,
    );
    await state.updateCoachProfile(
      name: 'Jordan Updated',
      specialty: 'Performance Training',
      avatarUrl: '/device/photos/jordan.jpg',
    );

    final restoredState = AtlasState();
    await restoredState.initialize();
    expect(
      await restoredState.login('jordan@atlas.example', 'CoachUpdated123'),
      isTrue,
    );
    expect(restoredState.currentCoachId, 'coach_new_1');
    expect(restoredState.coachName, 'Jordan Updated');
    expect(restoredState.coachSpecialty, 'Performance Training');
    expect(restoredState.coachAvatarUrl, '/device/photos/jordan.jpg');
    await restoredState.toggleCoachActive('coach_new_1');
    restoredState.logout();
    expect(
      await restoredState.login('jordan@atlas.example', 'CoachUpdated123'),
      isFalse,
      reason: 'Archived coach accounts must not be able to sign in.',
    );
  });

  test('gym owner registration starts a trial and persists the account',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    await state.registerGymOwner(
      gymName: 'North Atlas Fitness',
      gymEmail: 'info@northatlas.example',
      gymContactNumber: '+1 555 0100',
      gymAddress: '1 Training Way',
      ownerName: 'Jordan Owner',
      ownerEmail: 'jordan@northatlas.example',
      ownerContactNumber: '+1 555 0101',
      password: 'securepass123',
    );

    final gym = state.registeredGyms.singleWhere(
      (item) => item.gymName == 'North Atlas Fitness',
    );
    expect(state.registeredGyms, hasLength(2));
    expect(gym.subscriptionStatus.name, 'freeTrial');
    expect(gym.trialEndDate.difference(gym.trialStartDate),
        const Duration(days: 7));
    expect(state.currentGymId, gym.gymId);
    expect(state.trialWelcomeGymId, gym.gymId);
    expect(state.isLoggedIn, isTrue);
    expect(state.currentRole, UserRole.admin);
    expect(state.gymHasFullAccess(gym.gymId), isTrue);
    expect(state.registeredAccounts.single.role, UserRole.admin);
    expect(
        state.registeredAccounts.single.passwordHash, isNot('securepass123'));
    expect(
        await state.login('jordan@northatlas.example', 'wrongpass'), isFalse);

    final restoredState = AtlasState();
    await restoredState.initialize();
    expect(restoredState.registeredGyms, hasLength(2));
    expect(
      await restoredState.login('jordan@northatlas.example', 'securepass123'),
      isTrue,
    );
    expect(restoredState.currentRole, UserRole.admin);
    expect(restoredState.currentGymId, gym.gymId);
    expect(restoredState.trialWelcomeGymId, isNull);
    await restoredState.refreshSubscriptionStatuses(now: gym.trialEndDate);
    expect(restoredState.gymHasFullAccess(gym.gymId, now: gym.trialEndDate),
        isFalse);
    expect(
      restoredState.subscriptionStatusFor(gym.gymId, now: gym.trialEndDate),
      SubscriptionStatus.expired,
    );
  });

  test('demo payment outcomes persist and only successful payment activates',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);
    final gym = state.registeredGyms.singleWhere(
      (item) => item.gymId == 'demo_gym',
    );

    await expectLater(
      state.recordSubscriptionPayment(
        gymId: gym.gymId,
        method: SubscriptionPaymentMethod.bankTransfer,
        outcome: SubscriptionPaymentStatus.pending,
      ),
      throwsArgumentError,
    );
    final pending = await state.recordSubscriptionPayment(
      gymId: gym.gymId,
      method: SubscriptionPaymentMethod.bankTransfer,
      outcome: SubscriptionPaymentStatus.pending,
      bankReference: 'BANK-REF-001',
    );
    expect(pending.demoTransaction, isTrue);
    expect(pending.bankReference, 'BANK-REF-001');
    expect(
      state.subscriptionStatusFor(gym.gymId),
      SubscriptionStatus.paymentPending,
    );
    final pendingGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == gym.gymId,
    );
    expect(pendingGym.subscriptionPlanId, isNull);
    expect(pendingGym.subscriptionStartDate, isNull);
    expect(pendingGym.nextBillingDate, isNull);
    expect(state.gymHasFullAccess(gym.gymId), isTrue);

    await state.recordSubscriptionPayment(
      gymId: gym.gymId,
      method: SubscriptionPaymentMethod.gcash,
      outcome: SubscriptionPaymentStatus.failed,
    );
    await state.recordSubscriptionPayment(
      gymId: gym.gymId,
      method: SubscriptionPaymentMethod.maya,
      outcome: SubscriptionPaymentStatus.cancelled,
    );
    expect(
      state.subscriptionStatusFor(gym.gymId),
      SubscriptionStatus.paymentPending,
    );

    final successful = await state.recordSubscriptionPayment(
      gymId: gym.gymId,
      method: SubscriptionPaymentMethod.maya,
      outcome: SubscriptionPaymentStatus.successful,
    );
    final activeGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == gym.gymId,
    );
    expect(successful.planId, 'atlas-monthly');
    expect(activeGym.subscriptionStatus, SubscriptionStatus.active);
    expect(activeGym.subscriptionId, successful.subscriptionId);
    expect(activeGym.subscriptionPlanId, successful.planId);
    expect(activeGym.subscriptionStartDate, isNotNull);
    expect(activeGym.nextBillingDate, isNotNull);

    final restoredState = AtlasState();
    await restoredState.initialize();
    expect(restoredState.subscriptionPayments, hasLength(4));
    expect(restoredState.subscriptionPayments.last.transactionId,
        successful.transactionId);
    expect(
      restoredState.registeredGyms
          .singleWhere((item) => item.gymId == gym.gymId)
          .subscriptionStatus,
      SubscriptionStatus.active,
    );
  });

  test('paid subscription expires at its date and can renew without data loss',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AtlasState();
    await state.initialize();
    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);
    final initialGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == 'demo_gym',
    );
    await state.recordSubscriptionPayment(
      gymId: initialGym.gymId,
      method: SubscriptionPaymentMethod.gcash,
      outcome: SubscriptionPaymentStatus.successful,
    );
    final paidGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == initialGym.gymId,
    );
    final expiration = paidGym.expirationDate!;
    expect(
      state.subscriptionStatusFor(
        paidGym.gymId,
        now: expiration.subtract(const Duration(microseconds: 1)),
      ),
      SubscriptionStatus.active,
    );
    expect(
      state.subscriptionStatusFor(paidGym.gymId, now: expiration),
      SubscriptionStatus.expired,
    );
    expect(state.gymHasFullAccess(paidGym.gymId, now: expiration), isFalse);

    await state.refreshSubscriptionStatuses(now: expiration);
    final expiredGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == paidGym.gymId,
    );
    expect(expiredGym.subscriptionStatus, SubscriptionStatus.expired);
    expect(expiredGym.gymName, initialGym.gymName);
    expect(state.subscriptionPayments, hasLength(1));
    final actualExpiredDate = DateTime.now().subtract(const Duration(days: 1));
    state.registeredGyms = state.registeredGyms
        .map(
          (item) => item.gymId == paidGym.gymId
              ? item.copyWith(
                  expirationDate: actualExpiredDate,
                  nextBillingDate: actualExpiredDate,
                )
              : item,
        )
        .toList();
    final renewalStartedAt = DateTime.now();

    await state.recordSubscriptionPayment(
      gymId: paidGym.gymId,
      method: SubscriptionPaymentMethod.maya,
      outcome: SubscriptionPaymentStatus.successful,
    );
    final renewedGym = state.registeredGyms.singleWhere(
      (item) => item.gymId == paidGym.gymId,
    );
    expect(renewedGym.subscriptionStatus, SubscriptionStatus.active);
    expect(
      renewedGym.subscriptionStartDate!
          .isAfter(renewalStartedAt.subtract(const Duration(seconds: 1))),
      isTrue,
    );
    expect(renewedGym.expirationDate!.isAfter(DateTime.now()), isTrue);
    expect(state.subscriptionPayments, hasLength(2));
  });

  testWidgets('gym registration validates both steps and shows trial welcome',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-gym-registration')));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('registration-gym-name')), 'North Atlas Fitness');
    await tester.enterText(find.byKey(const Key('registration-gym-email')),
        'info@northatlas.example');
    await tester.enterText(
        find.byKey(const Key('registration-gym-phone')), '+1 555 0100');
    await tester.enterText(
        find.byKey(const Key('registration-gym-address')), '1 Training Way');
    await tester.ensureVisible(find.byKey(const Key('registration-continue')));
    await tester.tap(find.byKey(const Key('registration-continue')));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('registration-owner-name')), 'Jordan Owner');
    await tester.enterText(find.byKey(const Key('registration-owner-email')),
        'jordan@northatlas.example');
    await tester.enterText(
        find.byKey(const Key('registration-owner-phone')), '+1 555 0101');
    await tester.enterText(
        find.byKey(const Key('registration-owner-password')), 'securepass123');
    await tester.enterText(
        find.byKey(const Key('registration-owner-confirm-password')),
        'securepass123');
    await tester.ensureVisible(find.byKey(const Key('registration-submit')));
    await tester.tap(find.byKey(const Key('registration-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Atlas,'), findsOneWidget);
    expect(find.text('North Atlas Fitness'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Start Using Atlas'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Start Using Atlas'), findsOneWidget);
    await tester.tap(find.text('Start Using Atlas'));
    await tester.pumpAndSettle();
    expect(find.text('Gym Command'), findsOneWidget);
  });

  test('coach profile accepts a local photo path and can remove it', () async {
    final state = AtlasState();
    await state.updateCoachProfile(
      name: state.coachName,
      specialty: state.coachSpecialty,
      avatarUrl: '/device/photos/coach.jpg',
    );
    expect(state.coachAvatarUrl, '/device/photos/coach.jpg');
    expect(
      coachAvatarImageProvider(state.coachAvatarUrl),
      isA<FileImage>(),
    );

    await state.updateCoachProfile(
      name: state.coachName,
      specialty: state.coachSpecialty,
    );
    expect(state.coachAvatarUrl, isNull);
    expect(coachAvatarImageProvider(null), isNull);
    expect(
      coachAvatarImageProvider('https://example.com/coach.jpg'),
      isA<NetworkImage>(),
    );
  });

  testWidgets(
      'onboarding Create Your Gym Account automatically opens gym registration',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    expect(find.text('Meet Atlas.'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Create Your Gym Account'), findsOneWidget);
    await tester.tap(find.text('Create Your Gym Account'));
    await tester.pumpAndSettle();

    expect(find.text('Register your gym'), findsOneWidget);
    expect(find.byKey(const Key('registration-gym-name')), findsOneWidget);
  });

  testWidgets(
      'fresh launch shows onboarding, can skip to login, and accounts work',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    expect(find.text('Meet Atlas.'), findsOneWidget);
    await tester.tap(find.text('Skip Introduction'));
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('Gym Command'), findsNothing);
    expect(find.textContaining('Good morning'), findsNothing);
    expect(find.textContaining('Mock accounts'), findsNothing);
    expect(find.textContaining('admin123'), findsNothing);
    expect(find.textContaining('coach123'), findsNothing);

    await _signIn(
      tester,
      email: 'admin@atlas-gym.com',
      password: 'admin123',
    );
    expect(find.text('Gym Command'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('Gym Command'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);

    await _signIn(
      tester,
      email: 'coach@atlas-gym.com',
      password: 'coach123',
    );
    expect(find.textContaining('Good morning'), findsOneWidget);
    expect(find.text('Gym Command'), findsNothing);
    await tester.tap(find.text('Clients').last);
    await tester.pumpAndSettle();
    expect(find.text('No clients are assigned to you yet.'), findsOneWidget);
    expect(find.text('Marcus Vance'), findsNothing);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tap to edit profile & photo'));
    await tester.pumpAndSettle();
    expect(find.text('Choose from device'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Certifications'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Sign Out'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Sign Out')).bottom,
      lessThan(tester.view.physicalSize.height - 70),
    );
  });

  testWidgets('new coach must change temporary password before dashboard',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    final seedState = AtlasState();
    await seedState.initialize();
    expect(await seedState.login('admin@atlas-gym.com', 'admin123'), isTrue);
    expect(
      await seedState.addCoach(
        Coach(
          id: 'coach_new_1',
          name: 'Jordan Coach',
          email: 'jordan@atlas.example',
          phone: '+1 555 0102',
          specialty: 'Strength',
          joinedDate: DateTime(2026, 1, 1),
        ),
        temporaryPassword: 'Temporary123',
      ),
      isTrue,
    );
    seedState.dispose();

    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'jordan@atlas.example',
      password: 'Temporary123',
    );
    expect(find.text('Set Your Password'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Set Your Password'), findsOneWidget);
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('Set Your Password'), findsNothing);
  });

  testWidgets('admin can edit and archive clients from the roster',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'admin@atlas-gym.com',
      password: 'admin123',
    );
    await tester.tap(find.text('Clients').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'after opening client roster');

    await tester.tap(find.text('Add Client'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'after opening create form');
    final createField = (String label) => find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.labelText == label,
        );
    await tester.enterText(createField('Full Name'), 'Test Athlete');
    await tester.enterText(createField('Age'), '30');
    await tester.enterText(createField('Weight (kg)'), '75');
    expect(tester.takeException(), isNull,
        reason: 'after entering client details');
    await tester.tap(find.text('Register & Assign Client'));
    await tester.pumpAndSettle();
    expect(find.text('Test Athlete'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after client creation');

    await tester.tap(find.byTooltip('Client actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    final nameField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Full Name',
    );
    await tester.enterText(nameField, 'Test Athlete Edited');
    await tester.ensureVisible(find.text('Save Client Details'));
    await tester.tap(find.text('Save Client Details'));
    await tester.pumpAndSettle();
    expect(find.text('Test Athlete Edited'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after client edit');

    await tester.tap(find.byTooltip('Client actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive client'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archived (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Test Athlete Edited'), findsOneWidget);
    expect(find.text('ARCHIVED'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'after client archive');

    await tester.tap(find.byTooltip('Client actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore client'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('archived clients are hidden from coach clients screen',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    final seedState = AtlasState();
    await seedState.initialize();
    expect(await seedState.login('admin@atlas-gym.com', 'admin123'), isTrue);
    await seedState.addClient(_client());
    await seedState.setClientActive(_client().id, isActive: false);
    seedState.dispose();

    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'coach@atlas-gym.com',
      password: 'coach123',
    );
    await tester.tap(find.text('Clients').last);
    await tester.pumpAndSettle();
    expect(find.text('Marcus Vance'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin dashboard fits a narrow phone viewport', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'admin@atlas-gym.com',
      password: 'admin123',
    );

    expect(find.text('Gym Command'), findsOneWidget);
    expect(tester.takeException(), isNull);
    for (final width in [360.0, 480.0, 600.0]) {
      tester.view.physicalSize = Size(width, 720);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Viewport width $width');
    }
  });

  testWidgets('admin can complete a successful demo payment from billing',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'admin@atlas-gym.com',
      password: 'admin123',
    );

    await tester.tap(find.text('Billing').last);
    await tester.pumpAndSettle();
    expect(find.text('Subscription & Billing'), findsNWidgets(2));
    expect(find.text('Free Trial'), findsWidgets);
    expect(find.text('Not Required Yet'), findsOneWidget);
    expect(find.text('₱999 / month'), findsNWidgets(2));
    for (final width in [320.0, 360.0, 600.0]) {
      tester.view.physicalSize = Size(width, 720);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Viewport width $width');
    }
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();

    await tester.dragFrom(const Offset(195, 600), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscribe Now').first);
    await tester.pumpAndSettle();
    expect(find.text('ATLAS MONTHLY PLAN'), findsOneWidget);
    expect(find.text('Multiple Coach Accounts'), findsOneWidget);
    await tester.dragFrom(const Offset(195, 600), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscribe Now').last);
    await tester.pumpAndSettle();
    expect(find.text('Demo Payment Portal'), findsOneWidget);
    for (final width in [320.0, 360.0, 600.0]) {
      tester.view.physicalSize = Size(width, 720);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Viewport width $width');
    }
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('subscription-payment-portal')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Payment successful'), findsNWidgets(2));
    expect(find.text('ATLAS MONTHLY PLAN'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'Payment result layout');
    await tester.drag(
      find.byKey(const Key('subscription-payment-status')),
      const Offset(0, -800),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-status-return')));
    await tester.pumpAndSettle();
    final layoutError = tester.takeException();
    expect(layoutError, isNull, reason: 'Billing overview layout');
    expect(find.text('Active'), findsWidgets);
    expect(find.text('Payment history'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expired gym is restricted until admin renews', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'atlas_registration_v1': jsonEncode(_expiredRegistrationData()),
    });
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'admin@atlas-gym.com',
      password: 'admin123',
    );
    expect(find.text('Subscription Expired'), findsOneWidget);
    expect(find.byKey(const Key('expired-renew-subscription')), findsOneWidget);

    await tester.tap(find.byKey(const Key('expired-renew-subscription')));
    await tester.pumpAndSettle();
    expect(find.text('Subscription & Billing'), findsNWidgets(2));
    expect(find.byKey(const Key('subscription-overview-list')), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('subscription-overview-list')),
      const Offset(0, -800),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription-overview-subscribe')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('subscription-plan-list')),
      const Offset(0, -800),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription-plan-subscribe')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('subscription-payment-portal')),
      const Offset(0, -1200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Payment successful'), findsNWidgets(2));

    await tester.drag(
      find.byKey(const Key('subscription-payment-status')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('payment-status-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Gym Command'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expired coach sees no billing or renewal controls',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
      'atlas_registration_v1': jsonEncode(_expiredRegistrationData()),
    });
    await tester.pumpWidget(const AtlasApp());
    await tester.pumpAndSettle();
    await _signIn(
      tester,
      email: 'coach@atlas-gym.com',
      password: 'coach123',
    );

    expect(find.text('Subscription Expired'), findsOneWidget);
    expect(
        find.textContaining('Coaches cannot access billing'), findsOneWidget);
    expect(find.byKey(const Key('expired-renew-subscription')), findsNothing);
    expect(find.text('Today'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
