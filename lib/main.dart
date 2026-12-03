import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'data/trade_repository.dart';
import 'marketplace_app.dart';

const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const _firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _firebaseSenderId = String.fromEnvironment(
  'FIREBASE_MESSAGING_SENDER_ID',
);
const _firebaseAuthDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
const _firebaseStorageBucket = String.fromEnvironment(
  'FIREBASE_STORAGE_BUCKET',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseValues = [
    _firebaseApiKey,
    _firebaseAppId,
    _firebaseProjectId,
    _firebaseSenderId,
  ];
  final hasAnyFirebaseConfig = firebaseValues.any((value) => value.isNotEmpty);
  final hasCompleteFirebaseConfig = firebaseValues.every(
    (value) => value.isNotEmpty,
  );

  if (hasAnyFirebaseConfig && !hasCompleteFirebaseConfig) {
    throw StateError(
      'Firebase configuration is incomplete. Set FIREBASE_API_KEY, '
      'FIREBASE_APP_ID, FIREBASE_PROJECT_ID, and '
      'FIREBASE_MESSAGING_SENDER_ID.',
    );
  }

  final TradeRepository repository;
  if (hasCompleteFirebaseConfig) {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: _firebaseApiKey,
        appId: _firebaseAppId,
        projectId: _firebaseProjectId,
        messagingSenderId: _firebaseSenderId,
        authDomain: _firebaseAuthDomain.isEmpty ? null : _firebaseAuthDomain,
        storageBucket: _firebaseStorageBucket.isEmpty
            ? null
            : _firebaseStorageBucket,
      ),
    );
    repository = FirestoreTradeRepository(FirebaseFirestore.instance);
    debugPrint('✅ Using FIRESTORE repository (project: $_firebaseProjectId)');
  } else {
    repository = DemoTradeRepository();
    debugPrint('⚠️ Using DEMO repository (no Firebase config provided)');
  }

  runApp(MyApp(repository: repository));
}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'data/trade_repository.dart';
import 'marketplace_app.dart';

const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const _firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const _firebaseSenderId = String.fromEnvironment(
  'FIREBASE_MESSAGING_SENDER_ID',
);
const _firebaseAuthDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
const _firebaseStorageBucket = String.fromEnvironment(
  'FIREBASE_STORAGE_BUCKET',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseValues = [
    _firebaseApiKey,
    _firebaseAppId,
    _firebaseProjectId,
    _firebaseSenderId,
  ];
  final hasCompleteFirebaseConfig = firebaseValues.every(
    (value) => value.isNotEmpty,
  );

  if (!hasCompleteFirebaseConfig) {
    throw StateError(
      'Firebase configuration is incomplete. Set FIREBASE_API_KEY, '
      'FIREBASE_APP_ID, FIREBASE_PROJECT_ID, and '
      'FIREBASE_MESSAGING_SENDER_ID.',
    );
  }

  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: _firebaseApiKey,
      appId: _firebaseAppId,
      projectId: _firebaseProjectId,
      messagingSenderId: _firebaseSenderId,
      authDomain: _firebaseAuthDomain.isEmpty ? null : _firebaseAuthDomain,
      storageBucket: _firebaseStorageBucket.isEmpty
          ? null
          : _firebaseStorageBucket,
    ),
  );

  final repository = FirestoreTradeRepository(FirebaseFirestore.instance);
  runApp(MyApp(repository: repository));
}
