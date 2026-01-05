import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/firebase_service.dart';

// Firebase Service Provider
final firebaseServiceProvider = Provider<FirebaseService>((ref) {
  return FirebaseService();
});