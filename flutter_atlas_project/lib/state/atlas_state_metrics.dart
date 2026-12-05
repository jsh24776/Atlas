part of 'atlas_state.dart';

mixin _AtlasStateMetrics on _AtlasStateCore {
  // --- Calculated Statistics & Real Metrics (Zero Hardcoding) ---
  int get totalCoaches => coaches.length;
  int get activeCoachesCount => coaches.where((c) => c.isActive).length;
  int get archivedCoachesCount => coaches.where((c) => !c.isActive).length;

  int get totalClients => clients.length;
  int get activeClientsCount => clients.where((c) => c.isActive).length;
  int get archivedClientsCount => clients.where((c) => !c.isActive).length;
  int get lowSessionClientsCount =>
      clients.where((c) => c.isActive && c.isLowOnSessions).length;
  List<Client> get lowSessionClients =>
      clients.where((c) => c.isActive && c.isLowOnSessions).toList();

  int get totalCoachingSessionsCount => sessions.length;
  int get completedSessionsCount =>
      sessions.where((s) => s.status == SessionStatus.completed).length;
  int get totalRemainingClientSessions => clients
      .where((c) => c.isActive)
      .fold(0, (total, c) => total + c.remainingSessions);

  double get totalRecordedRevenue => payments
      .where((p) => p.status == PaymentStatus.paid)
      .fold(0.0, (total, p) => total + p.amount);

  double get pendingPayments => payments
      .where((p) => p.status == PaymentStatus.pending)
      .fold(0.0, (total, p) => total + p.amount);

  double get totalCoachCommissions =>
      commissions.fold(0.0, (total, c) => total + c.commissionAmount);

  double get approvedCommissions => commissions
      .where((c) => c.status == CommissionStatus.approved)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get pendingCommissions => commissions
      .where((c) => c.status == CommissionStatus.pending)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get paidCommissions => commissions
      .where((c) => c.status == CommissionStatus.paid)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get gymRevenueShare => totalRecordedRevenue - totalCoachCommissions;

  // Active Coach Helper
  Coach get activeCoach => coaches.firstWhere(
        (c) => c.id == currentCoachId,
        orElse: () =>
            coaches.firstOrNull ??
            Coach(
              id: currentAccountId ?? '',
              name: currentUserDocument?.name ?? 'Coach',
              email: currentUserDocument?.email ?? '',
              phone: currentUserDocument?.phone ?? '',
              specialty: 'Personal Trainer',
              joinedDate: currentUserDocument?.createdAt ?? DateTime.now(),
            ),
      );

  String get coachName => activeCoach.name;
  String get coachSpecialty => activeCoach.specialty;
  String? get coachAvatarUrl => activeCoach.avatarUrl;
  List<String> get certifications => activeCoach.certifications;

  int get weeklySessionsCount {
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - DateTime.monday));
    final weekEnd = weekStart.add(const Duration(days: 7));
    return sessions
        .where((session) =>
            session.coachId == currentCoachId &&
            !session.date.isBefore(weekStart) &&
            session.date.isBefore(weekEnd) &&
            session.status != SessionStatus.cancelled)
        .length;
  }

  int get adherenceRate {
    final coachSessions = sessions
        .where((session) =>
            session.coachId == currentCoachId &&
            session.status != SessionStatus.cancelled)
        .toList();
    if (coachSessions.isEmpty) return 0;
    final completedCount = coachSessions
        .where((session) => session.status == SessionStatus.completed)
        .length;
    return (completedCount * 100 / coachSessions.length).round();
  }

  int get totalHoursCoached =>
      sessions
          .where((session) =>
              session.coachId == currentCoachId &&
              session.status == SessionStatus.completed)
          .fold<int>(0, (total, session) => total + session.durationMinutes) ~/
      60;

  // Coach-specific metrics for the current logged-in coach
  int get currentCoachClientsCount =>
      clients.where((c) => c.isActive && c.coachId == currentCoachId).length;

  int get currentCoachCompletedSessions => sessions
      .where((s) =>
          s.coachId == currentCoachId && s.status == SessionStatus.completed)
      .length;

  double get currentCoachTotalEarned => commissions
      .where((c) => c.coachId == currentCoachId)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get currentCoachPendingPayout => commissions
      .where((c) =>
          c.coachId == currentCoachId && c.status == CommissionStatus.pending)
      .fold(0.0, (total, c) => total + c.commissionAmount);
}
