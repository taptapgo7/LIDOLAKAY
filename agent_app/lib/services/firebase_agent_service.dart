import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';
import '../models/agent_profile.dart';

class FirebaseAgentService {
  FirebaseAgentService._();

  static final FirebaseAgentService instance = FirebaseAgentService._();
  static const String collectionName = 'authorized_agents';

  bool _initialized = false;

  Future<bool> ensureInitialized() async {
    if (_initialized) return true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  CollectionReference<Map<String, dynamic>> get _agentsCollection =>
      FirebaseFirestore.instance.collection(collectionName);

  Future<Map<String, dynamic>?> findAgentForLogin({
    required String identifier,
    required String password,
  }) async {
    final ready = await ensureInitialized();
    if (!ready) {
      throw StateError('Firebase poko inisyalize sou aplikasyon ajan an.');
    }
    final cleanId = identifier.trim();
    final cleanLower = cleanId.toLowerCase();
    final cleanUpper = cleanId.toUpperCase();
    if (cleanId.isEmpty || password.isEmpty) return null;

    QuerySnapshot<Map<String, dynamic>> snap = await _agentsCollection
        .where('username', isEqualTo: cleanLower)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) {
      snap = await _agentsCollection
          .where('code', isEqualTo: cleanUpper)
          .limit(1)
          .get();
    }

    if (snap.docs.isEmpty) {
      snap = await _agentsCollection
          .where('email', isEqualTo: cleanLower)
          .limit(1)
          .get();
    }

    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    final data = Map<String, dynamic>.from(doc.data());
    data['docId'] = doc.id;

    final storedPassword = (data['password'] ?? '').toString();
    if (storedPassword.isEmpty || storedPassword != password) {
      return null;
    }
    return data;
  }

  Stream<AgentProfile?> watchAgentProfile(
    String docId, {
    String? fallbackTier,
    String? fallbackName,
    String? fallbackCode,
  }) {
    if (docId.isEmpty) return Stream.value(null);
    return _agentsCollection.doc(docId).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return AgentProfile.fromFirestore(
        snap.id,
        data,
        fallbackTier: fallbackTier,
        fallbackName: fallbackName,
        fallbackCode: fallbackCode,
      );
    });
  }

  Future<void> updateAgentLastLogin(String docId) async {
    final ready = await ensureInitialized();
    if (!ready) return;
    await _agentsCollection.doc(docId).update({
      'lastLoginAt': FieldValue.serverTimestamp(),
    });
  }
}