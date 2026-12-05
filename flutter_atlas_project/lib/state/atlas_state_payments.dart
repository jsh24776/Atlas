part of 'atlas_state.dart';

mixin _AtlasStatePayments on _AtlasStateCore {
  @override
  String newPaymentIdForClient(String clientId) {
    if (clientId.isEmpty) {
      throw ArgumentError.value(clientId, 'clientId', 'Client ID is required.');
    }
    return 'payment:${Uri.encodeComponent(clientId)}:'
        '${_firestore.collection('payments').doc().id}';
  }

  Future<void> recordPayment(PaymentRecord payment) async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Only a gym administrator can record payments.');
    }
    if (payment.id.trim().isEmpty ||
        !payment.amount.isFinite ||
        payment.amount <= 0) {
      throw ArgumentError(
        'A payment needs an ID and a positive finite amount.',
      );
    }
    final clientIndex = clients.indexWhere((c) => c.id == payment.clientId);
    if (clientIndex == -1) throw StateError('Choose a client in this gym.');
    final client = clients[clientIndex];
    final paymentIdPrefix = 'payment:${Uri.encodeComponent(client.id)}:';
    if (!payment.id.startsWith(paymentIdPrefix) ||
        payment.id.length == paymentIdPrefix.length) {
      throw ArgumentError.value(
        payment.id,
        'paymentId',
        'Generate a unique payment ID for this client.',
      );
    }
    if (payment.status != PaymentStatus.paid &&
        payment.status != PaymentStatus.pending) {
      throw ArgumentError.value(
        payment.status,
        'status',
        'Payments must be paid or pending.',
      );
    }
    final package =
        packages.where((p) => p.id == payment.packageId).firstOrNull;
    if (package == null || !package.isActive) {
      throw StateError('Choose an active package.');
    }
    _validateSessionPackage(package);
    if ((payment.amount - package.price).abs() > 0.000001) {
      throw ArgumentError('Payment amount must match the selected package.');
    }
    final coach = coaches.where((c) => c.id == client.coachId).firstOrNull;
    final commissionAmount = coach == null
        ? 0.0
        : coach.commissionType == CommissionType.percentage
            ? payment.amount * coach.commissionRate
            : coach.commissionRate;
    final paymentDocument = paymentToDocument(
      payment,
      gymId: currentGymId!,
      coachId: client.coachId,
      commissionAmount: commissionAmount,
    );
    final paymentRef = _firestore.collection('payments').doc(payment.id);
    final clientRef = _firestore.collection('clients').doc(client.id);
    final historyRef =
        clientRef.collection('packageHistory').doc('payment_${payment.id}');
    final gymId = currentGymId!;
    final creditedCounts =
        await _firestore.runTransaction<({int? total, int? remaining})>(
      (transaction) async {
        final clientSnapshot = await transaction.get(clientRef);
        if (!clientSnapshot.exists) {
          throw StateError('The client for this payment no longer exists.');
        }
        final clientData = clientSnapshot.data()!;
        if (clientData['gymId'] != gymId) {
          throw StateError('The client does not belong to this gym.');
        }
        if (clientData['status'] != 'active') {
          throw StateError('Restore this client before selling a package.');
        }
        final paymentStatuses = _paymentStatusesForClient(clientData);
        if (paymentStatuses.containsKey(payment.id)) {
          throw StateError('This payment has already been recorded.');
        }
        paymentStatuses[payment.id] = payment.status.name;

        if (payment.status == PaymentStatus.paid) {
          final total = (clientData['sessionsTotal'] as num?)?.toInt() ?? 0;
          final remaining =
              (clientData['sessionsRemaining'] as num?)?.toInt() ?? 0;
          transaction.update(clientRef, {
            'packageId': package.id,
            'sessionsTotal': total + package.totalSessions,
            'sessionsRemaining': remaining + package.totalSessions,
            'paymentStatus': PaymentStatus.paid.name,
            'paymentStatuses': paymentStatuses,
          });
          final history = ClientPackageHistoryDocument(
            id: historyRef.id,
            gymId: gymId,
            packageId: package.id,
            startDate: payment.date,
            endDate: payment.date.add(const Duration(days: 30)),
            pricePaid: payment.amount,
          );
          transaction.set(historyRef, history.toMap());
          transaction.set(paymentRef, paymentDocument.toMap());
          return (
            total: total + package.totalSessions,
            remaining: remaining + package.totalSessions,
          );
        }

        transaction.update(clientRef, {'paymentStatuses': paymentStatuses});
        transaction.set(paymentRef, paymentDocument.toMap());
        return (total: null, remaining: null);
      },
    );
    if (creditedCounts.total != null && creditedCounts.remaining != null) {
      clients[clientIndex] = client.copyWith(
        packageId: package.id,
        totalSessionsPurchased: creditedCounts.total,
        remainingSessions: creditedCounts.remaining,
        paymentStatus: PaymentStatus.paid,
      );
    }
    notifyListeners();
  }

  Future<bool> markPaymentAsPaid(String paymentId) async {
    final gymId = currentGymId;
    if (currentRole != UserRole.admin || gymId == null) {
      throw StateError('Only a gym administrator can mark invoices as paid.');
    }
    final paymentIndex = payments.indexWhere((item) => item.id == paymentId);
    if (paymentIndex < 0) throw StateError('The invoice could not be found.');
    final payment = payments[paymentIndex];
    final paymentRef = _firestore.collection('payments').doc(paymentId);
    final clientRef = _firestore.collection('clients').doc(payment.clientId);
    final now = DateTime.now();
    final creditedCounts =
        await _firestore.runTransaction<({int total, int remaining})?>(
      (transaction) async {
        final paymentSnapshot = await transaction.get(paymentRef);
        if (!paymentSnapshot.exists) {
          throw StateError('The invoice no longer exists.');
        }
        final paymentData = paymentSnapshot.data()!;
        if (paymentData['gymId'] != gymId) {
          throw StateError('The invoice does not belong to this gym.');
        }
        if (paymentData['status'] == PaymentStatus.paid.name) return null;
        if (paymentData['status'] != PaymentStatus.pending.name) {
          throw StateError('Only pending invoices can be marked as paid.');
        }

        final packageId = paymentData['packageId'] as String?;
        if (packageId == null || packageId.isEmpty) {
          throw StateError('This invoice has no linked package.');
        }
        final packageRef = _firestore.collection('packages').doc(packageId);
        final clientSnapshot = await transaction.get(clientRef);
        final packageSnapshot = await transaction.get(packageRef);
        if (!clientSnapshot.exists) {
          throw StateError('The client for this invoice no longer exists.');
        }
        if (!packageSnapshot.exists) {
          throw StateError('The package for this invoice no longer exists.');
        }
        final clientData = clientSnapshot.data()!;
        if (clientData['gymId'] != gymId) {
          throw StateError('The client does not belong to this gym.');
        }
        if (paymentData['clientId'] != payment.clientId) {
          throw StateError('The invoice is linked to a different client.');
        }
        if (clientData['status'] != 'active') {
          throw StateError('Restore this client before applying the invoice.');
        }
        final paymentStatuses = _paymentStatusesForClient(clientData);
        final appliedStatus = paymentStatuses[paymentId];
        if (appliedStatus == PaymentStatus.paid.name) {
          throw StateError(
            'This invoice is already recorded as paid but is still pending. Refresh and retry.',
          );
        }
        if (appliedStatus != null &&
            appliedStatus != PaymentStatus.pending.name) {
          throw StateError('The client payment guard is invalid.');
        }
        final coachId = clientData['assignedCoachId'] as String?;
        if (coachId == null || coachId.isEmpty) {
          throw StateError(
              'Assign an active coach before applying the invoice.');
        }
        final coachRef = _firestore.collection('users').doc(coachId);
        final coachSnapshot = await transaction.get(coachRef);
        if (!coachSnapshot.exists ||
            coachSnapshot.data()?['gymId'] != gymId ||
            coachSnapshot.data()?['role'] != 'coach' ||
            coachSnapshot.data()?['isActive'] != true) {
          throw StateError(
            'The assigned coach is archived or unavailable. Reassign an active coach before applying the invoice.',
          );
        }
        final packageData = packageSnapshot.data()!;
        if (packageData['gymId'] != gymId) {
          throw StateError(
              'The package for this invoice belongs to another gym.');
        }
        final sessionsIncluded =
            (packageData['sessionsIncluded'] as num?)?.toInt() ?? 0;
        if (sessionsIncluded <= 0) {
          throw StateError('The linked package has no valid sessions.');
        }
        final paymentAmount = paymentData['amount'];
        if (paymentAmount is! num ||
            !paymentAmount.toDouble().isFinite ||
            paymentAmount <= 0) {
          throw StateError('The invoice has an invalid payment amount.');
        }
        final historyRef =
            clientRef.collection('packageHistory').doc('payment_$paymentId');
        final total = (clientData['sessionsTotal'] as num?)?.toInt() ?? 0;
        final remaining =
            (clientData['sessionsRemaining'] as num?)?.toInt() ?? 0;
        final history = ClientPackageHistoryDocument(
          id: historyRef.id,
          gymId: gymId,
          packageId: packageId,
          startDate: now,
          endDate: now.add(const Duration(days: 30)),
          pricePaid: paymentAmount.toDouble(),
        );
        paymentStatuses[paymentId] = PaymentStatus.paid.name;
        transaction.update(paymentRef, {
          'status': PaymentStatus.paid.name,
          'paidAt': Timestamp.fromDate(now),
        });
        transaction.update(clientRef, {
          'packageId': packageId,
          'sessionsTotal': total + sessionsIncluded,
          'sessionsRemaining': remaining + sessionsIncluded,
          'paymentStatus': PaymentStatus.paid.name,
          'paymentStatuses': paymentStatuses,
        });
        transaction.set(historyRef, history.toMap());
        return (
          total: total + sessionsIncluded,
          remaining: remaining + sessionsIncluded,
        );
      },
    );
    if (creditedCounts == null) {
      payment.status = PaymentStatus.paid;
      notifyListeners();
      return false;
    }

    payments[paymentIndex] = PaymentRecord(
      id: payment.id,
      clientId: payment.clientId,
      clientName: payment.clientName,
      packageId: payment.packageId,
      packageTitle: payment.packageTitle,
      amount: payment.amount,
      status: PaymentStatus.paid,
      date: now,
      paymentMethod: payment.paymentMethod,
    );
    final clientIndex =
        clients.indexWhere((item) => item.id == payment.clientId);
    if (clientIndex >= 0) {
      clients[clientIndex] = clients[clientIndex].copyWith(
        packageId: payment.packageId,
        totalSessionsPurchased: creditedCounts.total,
        remainingSessions: creditedCounts.remaining,
        paymentStatus: PaymentStatus.paid,
      );
    }
    notifyListeners();
    return true;
  }
}
