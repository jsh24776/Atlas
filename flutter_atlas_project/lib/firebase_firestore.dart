import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Firestore database ID configured for the ATLAS Firebase project.
const atlasFirestoreDatabaseId = '(default)';

FirebaseFirestore atlasFirestoreInstance() => FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: atlasFirestoreDatabaseId,
    );
