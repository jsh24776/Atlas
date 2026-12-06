import 'package:atlas/screens/admin_finance_screen.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('finance summary fits on narrow screens', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AtlasState(
      auth: MockFirebaseAuth(),
      firestore: FakeFirebaseFirestore(),
    );
    state.payments.add(
      PaymentRecord(
        id: 'payment-1',
        clientId: 'client-1',
        clientName: 'Client',
        packageId: 'package-1',
        packageTitle: 'Package',
        amount: 30000,
        status: PaymentStatus.paid,
        date: DateTime(2026),
      ),
    );
    state.payments.add(
      PaymentRecord(
        id: 'payment-2',
        clientId: 'client-2',
        clientName: 'Another Client',
        packageId: 'package-2',
        packageTitle: 'Another Package',
        amount: 10500,
        status: PaymentStatus.pending,
        date: DateTime(2026),
      ),
    );
    state.commissions.add(
      CommissionRecord(
        id: 'commission-1',
        coachId: 'coach-1',
        coachName: 'Coach',
        sessionId: 'session-1',
        clientName: 'Client',
        sessionRevenue: 1000,
        commissionAmount: 280,
        status: CommissionStatus.pending,
        createdAt: DateTime(2026),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminFinanceScreen(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Collected Revenue'), findsOneWidget);
    expect(find.text('Total Commissions'), findsOneWidget);
    expect(find.text('Net Gym Share'), findsOneWidget);
    expect(find.text('₱30,000'), findsOneWidget);
    expect(find.text('₱280'), findsNWidgets(2));
    expect(find.text('₱29,720'), findsOneWidget);
    expect(find.text('Outstanding Pending Invoices:'), findsOneWidget);
    expect(find.text('₱10,500'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });
}
