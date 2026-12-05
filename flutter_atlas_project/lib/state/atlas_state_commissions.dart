part of 'atlas_state.dart';

mixin _AtlasStateCommissions on _AtlasStateCore {
  Future<void> updateCommissionStatus(
    String commissionId,
    CommissionStatus status,
  ) async {
    final gymId = currentGymId;
    if (currentRole != UserRole.admin || gymId == null) {
      throw StateError('Only an administrator can approve commission payouts.');
    }
    final index = commissions.indexWhere((c) => c.id == commissionId);
    if (index == -1) {
      throw StateError('The commission record could not be found.');
    }
    final commission = commissions[index];
    if ((status != CommissionStatus.approved &&
            status != CommissionStatus.paid) ||
        (status == CommissionStatus.approved &&
            commission.status != CommissionStatus.pending) ||
        (status == CommissionStatus.paid &&
            commission.status != CommissionStatus.approved)) {
      throw StateError('The commission status has changed. Refresh and retry.');
    }
    final paidAt =
        status == CommissionStatus.paid ? DateTime.now() : commission.paidAt;
    await _commissionsRepository.update(
      commissionToDocument(
        CommissionRecord(
          id: commission.id,
          coachId: commission.coachId,
          coachName: commission.coachName,
          sessionId: commission.sessionId,
          clientName: commission.clientName,
          sessionRevenue: commission.sessionRevenue,
          commissionAmount: commission.commissionAmount,
          status: status,
          createdAt: commission.createdAt,
          paidAt: paidAt,
        ),
        gymId: gymId,
      ),
    );
    commission
      ..status = status
      ..paidAt = paidAt;
    notifyListeners();
  }

  Future<void> approveAllPendingCommissions() async {
    final gymId = currentGymId;
    if (currentRole != UserRole.admin || gymId == null) {
      throw StateError('Only an administrator can approve commissions.');
    }
    final pending = commissions
        .where((commission) => commission.status == CommissionStatus.pending)
        .toList();
    var approvedCount = 0;
    final failures = <String>[];
    for (final commission in pending) {
      try {
        await _commissionsRepository.update(
          commissionToDocument(
            CommissionRecord(
              id: commission.id,
              coachId: commission.coachId,
              coachName: commission.coachName,
              sessionId: commission.sessionId,
              clientName: commission.clientName,
              sessionRevenue: commission.sessionRevenue,
              commissionAmount: commission.commissionAmount,
              status: CommissionStatus.approved,
              createdAt: commission.createdAt,
              paidAt: commission.paidAt,
            ),
            gymId: gymId,
          ),
        );
        commission.status = CommissionStatus.approved;
        approvedCount++;
      } catch (error, stack) {
        failures.add(
          '${commission.coachName}: ${FirebaseErrorMapper.map(error, stackTrace: stack)}',
        );
      }
    }
    if (approvedCount > 0) notifyListeners();
    if (failures.isNotEmpty) {
      throw AtlasAppException(
        'Approved $approvedCount of ${pending.length} pending commissions. '
        'Failed: ${failures.join('; ')}',
      );
    }
  }
}
