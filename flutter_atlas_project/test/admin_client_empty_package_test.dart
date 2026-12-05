import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/screens/admin_clients_screen.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('add-client action handles an empty package list', (tester) async {
    final state = AtlasState(
      auth: MockFirebaseAuth(),
      firestore: FakeFirebaseFirestore(),
    );
    state.coaches.add(Coach(
      id: 'coach-1',
      name: 'Coach One',
      email: 'coach@example.com',
      phone: '09123456789',
      specialty: 'Strength',
      joinedDate: DateTime(2026),
    ));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: AdminClientsScreen(state: state)),
    ));
    await tester.tap(find.text('Add Client'));
    await tester.pump();

    expect(find.text('Create a package first.'), findsOneWidget);
    expect(find.text('ONBOARD NEW CLIENT'), findsNothing);
    state.dispose();
  });
}
