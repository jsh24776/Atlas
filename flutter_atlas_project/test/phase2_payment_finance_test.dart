import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/models/gym_account.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('scheduled session value uses package rate or defaults to 85', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.coach)
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    state.coaches.add(_coach());
    state.clients
      ..add(_client(id: 'with-package', packageId: 'package-1'))
      ..add(_client(id: 'without-package', packageId: 'missing-package'));
    state.packages.add(_package());

    await state
        .addSession(_session(id: 'session-package', clientId: 'with-package'));
    await state.addSession(
      _session(id: 'session-default', clientId: 'without-package'),
    );

    final packageSchedule =
        await firestore.collection('schedules').doc('session-package').get();
    final defaultSchedule =
        await firestore.collection('schedules').doc('session-default').get();
    expect(packageSchedule.data()?['sessionValue'], 50);
    expect(defaultSchedule.data()?['sessionValue'], 85);
    state.dispose();
  });

  test('onboarding writes one payment and credits only paid clients', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.admin)
      ..currentAccountId = 'admin-1';
    state.coaches.add(_coach());
    state.packages.add(_package(sessions: 8));

    await state.addClient(
      _client(
        id: 'paid-client',
        email: 'paid@example.com',
        phone: '09171234567',
        packageId: 'package-1',
        paymentStatus: PaymentStatus.paid,
      ),
    );
    await state.addClient(
      _client(
        id: 'pending-client',
        email: 'pending@example.com',
        phone: '09171234568',
        packageId: 'package-1',
        paymentStatus: PaymentStatus.pending,
      ),
    );

    final paidClient =
        await firestore.collection('clients').doc('paid-client').get();
    final pendingClient =
        await firestore.collection('clients').doc('pending-client').get();
    final payments = await firestore.collection('payments').get();
    final paidHistory = await firestore
        .collection('clients')
        .doc('paid-client')
        .collection('packageHistory')
        .get();
    final pendingHistory = await firestore
        .collection('clients')
        .doc('pending-client')
        .collection('packageHistory')
        .get();

    expect(paidClient.data()?['sessionsTotal'], 8);
    expect(paidClient.data()?['sessionsRemaining'], 8);
    expect(paidClient.data()?['paymentStatus'], 'paid');
    expect(pendingClient.data()?['sessionsTotal'], 0);
    expect(pendingClient.data()?['sessionsRemaining'], 0);
    expect(pendingClient.data()?['paymentStatus'], 'pending');
    expect(payments.docs, hasLength(2));
    expect(
      payments.docs.map((payment) => payment.data()['status']).toSet(),
      {'paid', 'pending'},
    );
    expect(
      paidClient.data()?['paymentStatuses'],
      {
        payments.docs
            .firstWhere((payment) => payment.data()['status'] == 'paid')
            .id: 'paid'
      },
    );
    expect(
      pendingClient.data()?['paymentStatuses'],
      {
        payments.docs
            .firstWhere((payment) => payment.data()['status'] == 'pending')
            .id: 'pending'
      },
    );
    expect(paidHistory.docs, hasLength(1));
    expect(pendingHistory.docs, isEmpty);
    state.dispose();
  });

  test('recordPayment guards paid and pending IDs in the client transaction',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.admin)
      ..currentAccountId = 'admin-1';
    final client = _client(id: 'client-1', packageId: 'package-1');
    final package = _package(sessions: 8);
    state.clients.add(client);
    state.coaches.add(_coach());
    state.packages.add(package);
    await firestore
        .collection('clients')
        .doc(client.id)
        .set(clientToDocument(client, 'gym-1').toMap());
    await firestore
        .collection('packages')
        .doc(package.id)
        .set(packageToDocument(package, 'gym-1').toMap());
    await firestore.collection('users').doc('coach-1').set(coachToUserDocument(
          coach: _coach(),
          gymId: 'gym-1',
          uid: 'coach-1',
        ).toMap());

    final paid = _payment(
      id: state.newPaymentIdForClient(client.id),
      status: PaymentStatus.paid,
    );
    await state.recordPayment(paid);
    await expectLater(
      state.recordPayment(paid),
      throwsA(isA<StateError>()),
    );

    final otherClient = _client(
      id: 'client-2',
      email: 'other@example.com',
      phone: '09171234570',
      packageId: package.id,
    );
    state.clients.add(otherClient);
    await firestore
        .collection('clients')
        .doc(otherClient.id)
        .set(clientToDocument(otherClient, 'gym-1').toMap());
    await expectLater(
      state.recordPayment(
        _payment(id: paid.id, clientId: otherClient.id),
      ),
      throwsA(isA<ArgumentError>()),
    );
    final originalPayment =
        await firestore.collection('payments').doc(paid.id).get();
    expect(originalPayment.data()?['clientId'], client.id);

    var storedClient =
        await firestore.collection('clients').doc(client.id).get();
    var paidDoc = await firestore.collection('payments').doc(paid.id).get();
    expect(storedClient.data()?['sessionsTotal'], 18);
    expect(storedClient.data()?['sessionsRemaining'], 12);
    expect(storedClient.data()?['paymentStatuses']?[paid.id], 'paid');
    expect(paidDoc.data()?['status'], 'paid');
    expect(
      (await firestore
              .collection('clients')
              .doc(client.id)
              .collection('packageHistory')
              .get())
          .docs,
      hasLength(1),
    );

    final currentClient =
        state.clients.firstWhere((item) => item.id == client.id);
    await state.updateClient(currentClient.copyWith(name: 'Jordan Updated'));
    storedClient = await firestore.collection('clients').doc(client.id).get();
    expect(storedClient.data()?['paymentStatuses']?[paid.id], 'paid');

    final pending = _payment(
      id: state.newPaymentIdForClient(client.id),
      status: PaymentStatus.pending,
    );
    await state.recordPayment(pending);
    state.payments.add(pending);
    await expectLater(
      state.recordPayment(pending),
      throwsA(isA<StateError>()),
    );
    final pendingDoc =
        await firestore.collection('payments').doc(pending.id).get();
    storedClient = await firestore.collection('clients').doc(client.id).get();
    expect(pendingDoc.data()?['status'], 'pending');
    expect(storedClient.data()?['paymentStatuses']?[pending.id], 'pending');
    expect(storedClient.data()?['sessionsTotal'], 18);
    expect(storedClient.data()?['sessionsRemaining'], 12);

    expect(await state.markPaymentAsPaid(pending.id), isTrue);
    expect(await state.markPaymentAsPaid(pending.id), isFalse);
    storedClient = await firestore.collection('clients').doc(client.id).get();
    expect(storedClient.data()?['paymentStatuses']?[pending.id], 'paid');
    expect(storedClient.data()?['sessionsTotal'], 26);
    expect(storedClient.data()?['sessionsRemaining'], 20);
    state.dispose();
  });

  test('marking an invoice paid repeatedly credits sessions only once',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.admin);
    final client = _client(id: 'client-1', packageId: 'package-1');
    final payment = _payment();
    state.clients.add(client);
    state.payments.add(payment);

    await firestore
        .collection('clients')
        .doc(client.id)
        .set(clientToDocument(client, 'gym-1').toMap());
    await firestore
        .collection('packages')
        .doc('package-1')
        .set(packageToDocument(_package(sessions: 8), 'gym-1').toMap());
    await firestore.collection('users').doc('coach-1').set(coachToUserDocument(
          coach: _coach(),
          gymId: 'gym-1',
          uid: 'coach-1',
        ).toMap());
    await firestore
        .collection('payments')
        .doc(payment.id)
        .set(paymentToDocument(
          payment,
          gymId: 'gym-1',
          coachId: 'coach-1',
        ).toMap());

    final firstResult = await state.markPaymentAsPaid(payment.id);
    final secondResult = await state.markPaymentAsPaid(payment.id);

    final updatedClient =
        await firestore.collection('clients').doc(client.id).get();
    final history = await firestore
        .collection('clients')
        .doc(client.id)
        .collection('packageHistory')
        .get();
    final updatedPayment =
        await firestore.collection('payments').doc(payment.id).get();
    expect(firstResult, isTrue);
    expect(secondResult, isFalse);
    expect(updatedClient.data()?['sessionsTotal'], 18);
    expect(updatedClient.data()?['sessionsRemaining'], 12);
    expect(updatedPayment.data()?['status'], 'paid');
    expect(history.docs, hasLength(1));
    state.dispose();
  });

  test('an archived coach prevents applying a pending invoice', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.admin);
    final client = _client(id: 'client-1', packageId: 'package-1');
    final payment = _payment();
    state.clients.add(client);
    state.payments.add(payment);

    await firestore
        .collection('clients')
        .doc(client.id)
        .set(clientToDocument(client, 'gym-1').toMap());
    await firestore
        .collection('packages')
        .doc('package-1')
        .set(packageToDocument(_package(sessions: 8), 'gym-1').toMap());
    await firestore.collection('users').doc('coach-1').set(coachToUserDocument(
          coach: _coach().copyWith(isActive: false),
          gymId: 'gym-1',
          uid: 'coach-1',
        ).toMap());
    await firestore
        .collection('payments')
        .doc(payment.id)
        .set(paymentToDocument(
          payment,
          gymId: 'gym-1',
          coachId: 'coach-1',
        ).toMap());

    await expectLater(
      state.markPaymentAsPaid(payment.id),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('archived'),
        ),
      ),
    );

    final unchangedClient =
        await firestore.collection('clients').doc(client.id).get();
    final unchangedPayment =
        await firestore.collection('payments').doc(payment.id).get();
    expect(unchangedClient.data()?['sessionsRemaining'], 4);
    expect(unchangedPayment.data()?['status'], 'pending');
    state.dispose();
  });

  test('cancelling a session changes only status fields', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.coach)..currentCoachId = 'coach-1';
    final session = _session(id: 'session-1', clientId: 'client-1');
    state.sessions.add(session);
    final schedule = sessionToDocument(session, 'gym-1').toMap()
      ..['sessionValue'] = 250.0
      ..['notes'] = 'Keep this note';
    await firestore.collection('schedules').doc(session.id).set(schedule);

    await state.cancelSession(session.id);

    final cancelled =
        await firestore.collection('schedules').doc(session.id).get();
    expect(cancelled.data()?['status'], 'cancelled');
    expect(cancelled.data()?['appStatus'], 'cancelled');
    expect(cancelled.data()?['sessionValue'], 250.0);
    expect(cancelled.data()?['notes'], 'Keep this note');
    expect(session.status, SessionStatus.cancelled);
    await expectLater(
      state.cancelSession(session.id),
      throwsA(isA<StateError>()),
    );
    state.dispose();
  });

  test('coach subscription refresh does not write the gym document', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore, UserRole.coach);
    final now = DateTime(2026, 4, 25);
    final gym = GymRecord(
      gymId: 'gym-1',
      gymName: 'Atlas Gym',
      gymEmail: 'gym@example.com',
      contactNumber: '09171234567',
      address: 'Manila',
      ownerId: 'admin-1',
      createdAt: now,
      trialStartDate: now.subtract(const Duration(days: 30)),
      trialEndDate: now.subtract(const Duration(days: 20)),
      subscriptionStatus: SubscriptionStatus.active,
      expirationDate: now.subtract(const Duration(days: 1)),
    );
    state.registeredGyms.add(gym);
    await firestore
        .collection('gyms')
        .doc(gym.gymId)
        .set(gymToDocument(gym).toMap());

    await state.refreshSubscriptionStatuses(now: now);

    final storedGym = await firestore.collection('gyms').doc(gym.gymId).get();
    expect(state.registeredGyms.single.subscriptionStatus,
        SubscriptionStatus.expired);
    expect(storedGym.data()?['subscriptionStatus'], 'active');
    state.dispose();
  });

  test('commission totals remain separated by payment status', () {
    final state = _state(FakeFirebaseFirestore(), UserRole.admin);
    state.commissions.addAll([
      _commission('pending', CommissionStatus.pending, 10),
      _commission('approved', CommissionStatus.approved, 20),
      _commission('paid', CommissionStatus.paid, 30),
    ]);

    expect(state.pendingCommissions, 10);
    expect(state.approvedCommissions, 20);
    expect(state.paidCommissions, 30);
    state.dispose();
  });
}

AtlasState _state(FakeFirebaseFirestore firestore, UserRole role) => AtlasState(
      auth: MockFirebaseAuth(),
      firestore: firestore,
    )
      ..currentGymId = 'gym-1'
      ..currentRole = role
      ..isLoggedIn = true;

Coach _coach() => Coach(
      id: 'coach-1',
      name: 'Taylor Coach',
      email: 'coach@example.com',
      phone: '555-0100',
      specialty: 'Strength',
      joinedDate: DateTime(2026, 1, 1),
    );

SessionPackage _package({int sessions = 6}) => SessionPackage(
      id: 'package-1',
      title: 'Six sessions',
      totalSessions: sessions,
      price: 300,
      description: 'Training package',
    );

Client _client({
  required String id,
  String email = 'client@example.com',
  String phone = '09171234569',
  required String packageId,
  PaymentStatus paymentStatus = PaymentStatus.paid,
}) =>
    Client(
      id: id,
      name: 'Jordan Client',
      age: 28,
      weightKg: 75,
      level: 'Intermediate',
      goal: 'Strength',
      phone: phone,
      email: email,
      currentWorkoutType: WorkoutType.push,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench Press',
          muscleGroup: 'Chest',
        ),
      ],
      coachId: 'coach-1',
      packageId: packageId,
      totalSessionsPurchased: 10,
      remainingSessions: 4,
      paymentStatus: paymentStatus,
    );

CoachingSession _session({
  required String id,
  required String clientId,
}) =>
    CoachingSession(
      id: id,
      clientId: clientId,
      clientName: 'Jordan Client',
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench Press',
          muscleGroup: 'Chest',
        ),
      ],
      date: DateTime(2026, 4, 25),
      startTime: '12:00',
      durationMinutes: 45,
    );

PaymentRecord _payment({
  String id = 'payment:client-1:existing',
  String clientId = 'client-1',
  PaymentStatus status = PaymentStatus.pending,
}) =>
    PaymentRecord(
      id: id,
      clientId: clientId,
      clientName: 'Jordan Client',
      packageId: 'package-1',
      packageTitle: 'Six sessions',
      amount: 300,
      status: status,
      date: DateTime(2026, 4, 25),
    );

CommissionRecord _commission(
  String id,
  CommissionStatus status,
  double amount,
) =>
    CommissionRecord(
      id: id,
      coachId: 'coach-1',
      coachName: 'Taylor Coach',
      sessionId: 'session-$id',
      clientName: 'Jordan Client',
      sessionRevenue: 100,
      commissionAmount: amount,
      status: status,
      createdAt: DateTime(2026, 4, 25),
    );
