part of 'atlas_state.dart';

mixin _AtlasStateGym on _AtlasStateAuth {
  SubscriptionStatus subscriptionStatusFor(
    String gymId, {
    DateTime? now,
  }) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final currentTime = now ?? DateTime.now();
    final paidExpiration = gym.expirationDate ?? gym.nextBillingDate;
    if (gym.subscriptionStatus == SubscriptionStatus.active &&
        paidExpiration != null &&
        !currentTime.isBefore(paidExpiration)) {
      return SubscriptionStatus.expired;
    }
    if ((gym.subscriptionStatus == SubscriptionStatus.freeTrial ||
            gym.subscriptionStatus == SubscriptionStatus.paymentPending) &&
        !currentTime.isBefore(gym.trialEndDate)) {
      return SubscriptionStatus.expired;
    }
    return gym.subscriptionStatus;
  }

  bool gymHasFullAccess(String gymId, {DateTime? now}) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final currentTime = now ?? DateTime.now();
    final status = subscriptionStatusFor(gymId, now: currentTime);
    if (status == SubscriptionStatus.active) return true;
    return (status == SubscriptionStatus.freeTrial ||
            status == SubscriptionStatus.paymentPending) &&
        !currentTime.isBefore(gym.trialStartDate) &&
        currentTime.isBefore(gym.trialEndDate);
  }

  Duration trialRemainingFor(String gymId, {DateTime? now}) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final remaining = gym.trialEndDate.difference(now ?? DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> refreshSubscriptionStatuses({DateTime? now}) async {
    final currentTime = now ?? DateTime.now();
    var changed = false;
    final updatedGyms = registeredGyms.map((gym) {
      final paidExpiration = gym.expirationDate ?? gym.nextBillingDate;
      final paidSubscriptionExpired =
          gym.subscriptionStatus == SubscriptionStatus.active &&
              paidExpiration != null &&
              !currentTime.isBefore(paidExpiration);
      final trialExpired = (gym.subscriptionStatus ==
                  SubscriptionStatus.freeTrial ||
              gym.subscriptionStatus == SubscriptionStatus.paymentPending) &&
          !currentTime.isBefore(gym.trialEndDate);
      if (trialExpired || paidSubscriptionExpired) {
        changed = true;
        return gym.copyWith(subscriptionStatus: SubscriptionStatus.expired);
      }
      return gym;
    }).toList();
    if (!changed) return;
    registeredGyms = updatedGyms;
    if (currentRole == UserRole.admin) {
      for (final gym in updatedGyms) {
        final wasExpired = gym.subscriptionStatus == SubscriptionStatus.expired;
        if (wasExpired) {
          await _gymsRepository.update(gymToDocument(gym));
        }
      }
    }
    notifyListeners();
  }

  Future<void> registerGymOwner({
    required String gymName,
    required String gymEmail,
    required String gymContactNumber,
    required String gymAddress,
    String? gymType,
    String? gymLogoPath,
    required String ownerName,
    required String ownerEmail,
    String? ownerUsername,
    required String ownerContactNumber,
    required String password,
  }) async {
    if (!isInitialized) {
      throw StateError('Registration data has not been initialized.');
    }
    final normalizedEmail = ownerEmail.trim().toLowerCase();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase did not return the new user.');
      }
      final now = DateTime.now();
      final gymId = _firestore.collection('gyms').doc().id;
      final gymDoc = AtlasGymDocument(
        id: gymId,
        name: gymName.trim(),
        ownerUid: user.uid,
        subscriptionPlan: AtlasMonthlyPlan.id,
        subscriptionStatus: 'trial',
        trialStartedAt: now,
        trialEndsAt: now.add(const Duration(days: 7)),
        appData: {
          'gymEmail': gymEmail.trim(),
          'contactNumber': gymContactNumber.trim(),
          'address': gymAddress.trim(),
          'gymType': gymType?.trim().isEmpty ?? true ? null : gymType?.trim(),
        },
      );
      final userDoc = AtlasUserDocument(
        id: user.uid,
        name: ownerName.trim(),
        email: normalizedEmail,
        phone: ownerContactNumber.trim(),
        role: 'admin',
        gymId: gymId,
        isActive: true,
        photoUrl: null,
        appData: {
          if (ownerUsername?.trim().isNotEmpty ?? false)
            'username': ownerUsername!.trim(),
        },
      );
      final batch = _firestore.batch();
      batch.set(_firestore.collection('gyms').doc(gymId), {
        ...gymDoc.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_firestore.collection('users').doc(user.uid), {
        ...userDoc.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      try {
        await batch.commit();
      } on FirebaseException catch (error, stack) {
        try {
          await user.delete();
        } on FirebaseAuthException catch (cleanupError, cleanupStack) {
          debugPrint(
              'Failed to remove orphaned owner auth user: $cleanupError');
          debugPrint('$cleanupStack');
          await _auth.signOut();
        }
        throw AtlasAppException(
          FirebaseErrorMapper.map(error, stackTrace: stack),
          code: error.code,
        );
      }
      final gymRecord = gymFromDocument(gymDoc);
      registeredGyms = [gymRecord];
      await _activateSession(
        user,
        userDoc,
        gymDoc,
        showTrialWelcome: true,
      );
      // Firebase Storage is disabled; the selected logo remains local-only.
    } on FirebaseAuthException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
        field: error.code == 'email-already-in-use' ? 'email' : null,
      );
    } on FirebaseException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    }
  }

  Future<SubscriptionPaymentRecord> recordSubscriptionPayment({
    required String gymId,
    required SubscriptionPaymentMethod method,
    required SubscriptionPaymentStatus outcome,
    String? bankReference,
    String? proofPath,
  }) async {
    if (!isInitialized) {
      throw StateError('Registration data has not been initialized.');
    }
    if (!isLoggedIn || currentRole != UserRole.admin || currentGymId != gymId) {
      throw StateError(
          'Only the signed-in gym administrator can submit payment.');
    }
    if (method == SubscriptionPaymentMethod.bankTransfer &&
        (bankReference == null || bankReference.trim().isEmpty)) {
      throw ArgumentError('Enter the bank transfer reference number.');
    }
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final now = DateTime.now();
    final transactionId = 'txn_${now.microsecondsSinceEpoch}';
    final payment = SubscriptionPaymentRecord(
      transactionId: transactionId,
      gymId: gymId,
      subscriptionId: gym.subscriptionId ?? 'subscription_$gymId',
      planId: AtlasMonthlyPlan.id,
      amount: AtlasMonthlyPlan.price,
      paymentMethod: method,
      paymentStatus: outcome,
      referenceNumber:
          'ATLAS-${now.microsecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      createdAt: now,
      bankReference:
          bankReference?.trim().isEmpty ?? true ? null : bankReference!.trim(),
      proofPath: proofPath,
    );
    final payments = [...subscriptionPayments, payment];
    final gyms = registeredGyms.map((item) {
      if (item.gymId != gymId) return item;
      return switch (outcome) {
        SubscriptionPaymentStatus.successful => _applySuccessfulPayment(
            item,
            payment,
            now,
          ),
        SubscriptionPaymentStatus.pending =>
          item.subscriptionStatus == SubscriptionStatus.active
              ? item
              : item.copyWith(
                  subscriptionStatus: SubscriptionStatus.paymentPending,
                ),
        SubscriptionPaymentStatus.failed ||
        SubscriptionPaymentStatus.cancelled =>
          item,
      };
    }).toList();
    await _subscriptionPaymentsRepository.create(
      gymId,
      subscriptionPaymentToDocument(payment),
    );
    for (final updatedGym in gyms.where((item) => item.gymId == gymId)) {
      await _gymsRepository.update(gymToDocument(updatedGym));
    }
    registeredGyms = gyms;
    subscriptionPayments = payments;
    notifyListeners();
    return payment;
  }
}
