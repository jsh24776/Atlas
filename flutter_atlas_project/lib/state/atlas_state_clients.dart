part of 'atlas_state.dart';

mixin _AtlasStateClients on _AtlasStateCore {
  // --- Admin Client & Package Actions ---
  Future<void> reassignClient(String clientId, String newCoachId) async {
    _requireAdminClientAccess();
    if (!coaches.any((coach) => coach.id == newCoachId && coach.isActive)) {
      throw ArgumentError.value(
        newCoachId,
        'newCoachId',
        'Unknown active coach',
      );
    }
    final index = clients.indexWhere((c) => c.id == clientId);
    if (index == -1) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClient = clients[index].copyWith(coachId: newCoachId);
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  Future<void> updateClient(Client updatedClient) async {
    _requireAdminClientAccess();
    final nameError = AtlasValidators.fullName(updatedClient.name);
    final emailError = AtlasValidators.email(updatedClient.email);
    final phoneError = AtlasValidators.phone(updatedClient.phone);
    if (nameError != null ||
        emailError != null ||
        phoneError != null ||
        updatedClient.age < 0 ||
        updatedClient.weightKg < 0) {
      throw ArgumentError(
        nameError ?? emailError ?? phoneError ?? 'Enter valid client details.',
      );
    }
    final index = clients.indexWhere((client) => client.id == updatedClient.id);
    if (index == -1) {
      throw ArgumentError.value(
        updatedClient.id,
        'clientId',
        'Unknown client',
      );
    }
    final duplicate = await _clientsRepository.duplicateContact(
      gymId: currentGymId!,
      email: AtlasValidators.normalizeEmail(updatedClient.email),
      phone: updatedClient.phone.trim(),
      excludeClientId: updatedClient.id,
    );
    if (duplicate == 'email') {
      throw const AtlasAppException('This email is already taken',
          field: 'email');
    }
    if (duplicate == 'phone') {
      throw const AtlasAppException(
        'A client with this phone number already exists',
        field: 'phone',
      );
    }
    final knownLogs = clients[index]
        .weightHistory
        .map((log) => '${log.date.microsecondsSinceEpoch}:${log.weightKg}')
        .toSet();
    for (final log in updatedClient.weightHistory) {
      final signature = '${log.date.microsecondsSinceEpoch}:${log.weightKg}';
      if (knownLogs.contains(signature)) continue;
      await _clientProgressRepository.create(
        updatedClient.id,
        ClientProgressDocument(
          id: '',
          gymId: currentGymId!,
          date: log.date,
          weight: log.weightKg,
          recordedBy: currentAccountId!,
        ),
      );
    }
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  Future<void> setClientActive(String clientId,
      {required bool isActive}) async {
    _requireAdminClientAccess();
    final index = clients.indexWhere((client) => client.id == clientId);
    if (index == -1) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClient = clients[index].copyWith(isActive: isActive);
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  void _requireAdminClientAccess() {
    if (!isLoggedIn || currentRole != UserRole.admin) {
      throw StateError('Only a signed-in administrator can manage clients.');
    }
  }

  Future<void> addClient(Client client) async {
    if (!isLoggedIn || currentRole != UserRole.admin) {
      throw StateError('Only a signed-in administrator can add a client.');
    }
    if (client.paymentStatus != PaymentStatus.paid &&
        client.paymentStatus != PaymentStatus.pending) {
      throw ArgumentError.value(
        client.paymentStatus,
        'paymentStatus',
        'Initial client payments must be paid or pending.',
      );
    }
    if (clients.any((existing) => existing.id == client.id)) {
      throw ArgumentError.value(client.id, 'clientId', 'Client already exists');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    final nameError = AtlasValidators.fullName(client.name);
    final emailError = AtlasValidators.email(client.email);
    final phoneError = AtlasValidators.phone(client.phone);
    if (nameError != null ||
        emailError != null ||
        phoneError != null ||
        !coaches.any(
          (coach) => coach.id == client.coachId && coach.isActive,
        )) {
      throw ArgumentError(
        nameError ??
            emailError ??
            phoneError ??
            'Select an active coach for this client.',
      );
    }
    final duplicate = await _clientsRepository.duplicateContact(
      gymId: gymId,
      email: AtlasValidators.normalizeEmail(client.email),
      phone: client.phone.trim(),
    );
    if (duplicate == 'email') {
      throw const AtlasAppException(
        'This email is already taken',
        field: 'email',
      );
    }
    if (duplicate == 'phone') {
      throw const AtlasAppException(
        'A client with this phone number already exists',
        field: 'phone',
      );
    }
    final package =
        packages.where((item) => item.id == client.packageId).firstOrNull;
    if (package == null || !package.isActive) {
      throw StateError('Choose an active package for this client.');
    }
    _validateSessionPackage(package);
    final now = DateTime.now();
    final normalizedClient = client.copyWith(
      email: AtlasValidators.normalizeEmail(client.email),
      packageId: package.id,
      totalSessionsPurchased: client.paymentStatus == PaymentStatus.paid
          ? package.totalSessions
          : 0,
      remainingSessions: client.paymentStatus == PaymentStatus.paid
          ? package.totalSessions
          : 0,
      completedSessionsCount: 0,
    );
    final clientDocument = clientToDocument(normalizedClient, gymId);
    final clientRef = _firestore.collection('clients').doc(client.id);
    final assignedCoach =
        coaches.where((item) => item.id == client.coachId).firstOrNull;
    final commissionAmount = assignedCoach == null
        ? 0.0
        : assignedCoach.commissionType == CommissionType.percentage
            ? package.price * assignedCoach.commissionRate
            : assignedCoach.commissionRate;
    final payment = PaymentRecord(
      id: newPaymentIdForClient(client.id),
      clientId: client.id,
      clientName: client.name.trim(),
      packageId: package.id,
      packageTitle: package.title,
      amount: package.price,
      status: client.paymentStatus,
      date: now,
    );
    final paymentDocument = paymentToDocument(
      payment,
      gymId: gymId,
      coachId: client.coachId,
      commissionAmount: commissionAmount,
    );
    final batch = _firestore.batch();
    batch.set(clientRef, {
      ...clientDocument.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'paymentStatuses': {payment.id: payment.status.name},
    });
    batch.set(
      _firestore.collection('payments').doc(payment.id),
      paymentDocument.toMap(),
    );
    if (client.paymentStatus == PaymentStatus.paid) {
      final historyRef = clientRef.collection('packageHistory').doc();
      final history = ClientPackageHistoryDocument(
        id: historyRef.id,
        gymId: gymId,
        packageId: package.id,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        pricePaid: package.price,
      );
      batch.set(historyRef, history.toMap());
    }
    for (final log in client.weightHistory) {
      final progressRef = clientRef.collection('progress').doc();
      final progress = ClientProgressDocument(
        id: progressRef.id,
        gymId: gymId,
        date: log.date,
        weight: log.weightKg,
        recordedBy: currentAccountId!,
      );
      batch.set(progressRef, progress.toMap());
    }
    await batch.commit();
  }

  Future<void> deleteClient(String clientId) async {
    _requireAdminClientAccess();
    if (!clients.any((client) => client.id == clientId)) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final relatedSessions =
        sessions.where((session) => session.clientId == clientId).toList();
    for (final session in relatedSessions) {
      await _schedulesRepository.delete(session.id);
    }
    await _clientsRepository.delete(clientId);
  }
}
