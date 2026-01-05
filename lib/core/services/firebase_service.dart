import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;

  FirebaseService._internal();

  late FirebaseFirestore _firestore;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    try {
      print('🔥 Initializing Firebase...');
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      _firestore = FirebaseFirestore.instance;
      _isInitialized = true;

      // Configure Firestore settings
      _firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      print('✅ Firebase initialized successfully');
      print('📱 Running on platform: ${DefaultFirebaseOptions.currentPlatform}');
    } catch (e) {
      print('❌ Firebase initialization failed: $e');
      print('🔄 Falling back to local storage mode');
      _isInitialized = false;
    }
  }

  FirebaseFirestore get firestore {
    if (!_isInitialized) {
      throw Exception('Firebase not initialized. Using local storage mode.');
    }
    return _firestore;
  }

  // Generic collection references
  CollectionReference<Map<String, dynamic>> get users =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get attendance =>
      _firestore.collection('attendance');

  CollectionReference<Map<String, dynamic>> get tasks =>
      _firestore.collection('tasks');

  CollectionReference<Map<String, dynamic>> get reports =>
      _firestore.collection('reports');

  // Helper methods for common operations
  Future<DocumentSnapshot<Map<String, dynamic>>> getDocument(
    String collection,
    String documentId,
  ) async {
    return await _firestore.collection(collection).doc(documentId).get();
  }

  Future<void> setDocument(
    String collection,
    String documentId,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    await _firestore
        .collection(collection)
        .doc(documentId)
        .set(data, SetOptions(merge: merge));
  }

  Future<void> updateDocument(
    String collection,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    await _firestore.collection(collection).doc(documentId).update(data);
  }

  Future<void> deleteDocument(String collection, String documentId) async {
    await _firestore.collection(collection).doc(documentId).delete();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getDocumentStream(
    String collection,
    String documentId,
  ) {
    return _firestore.collection(collection).doc(documentId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCollectionStream(
    String collection, {
    Query<Map<String, dynamic>>? query,
  }) {
    final collectionRef = _firestore.collection(collection);
    return query != null ? query.snapshots() : collectionRef.snapshots();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> getCollection(
    String collection, {
    Query<Map<String, dynamic>>? query,
  }) async {
    final collectionRef = _firestore.collection(collection);
    return query != null ? await query.get() : await collectionRef.get();
  }

  // Batch operations
  Future<void> runBatch(
    Future<void> Function(WriteBatch batch) batchOperations,
  ) async {
    final batch = _firestore.batch();
    await batchOperations(batch);
    await batch.commit();
  }

  // Transaction operations
  Future<T> runTransaction<T>(
    Future<T> Function(Transaction transaction) transactionHandler,
  ) async {
    return await _firestore.runTransaction(transactionHandler);
  }
}