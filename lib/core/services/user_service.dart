import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../shared/models/user.dart';
import '../services/firebase_service.dart';

class UserService {
  final FirebaseService _firebase = FirebaseService();

  User _userFromFirestore(Map<String, dynamic> data) {
    return User(
      id: data['id'] as String,
      email: data['email'] as String,
      name: data['name'] as String,
      role: UserRole.values.firstWhere(
        (role) => role.name == data['role'],
        orElse: () => UserRole.employee,
      ),
      managerId: data['managerId'] as String?,
      managerName: data['managerName'] as String?,
      createdAt: DateTime.parse(data['createdAt'] as String),
      lastLoginAt: data['lastLoginAt'] != null
          ? DateTime.parse(data['lastLoginAt'] as String)
          : null,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Future<User> createUser(User user, {String? password, bool isAdminCreation = false}) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, user creation skipped');
      throw Exception('Firebase not available');
    }

    try {
      User finalUser = user;

      // If user ID is not set, create in Firebase Auth first
      if (user.id.isEmpty) {
        final userCredential = await firebase_auth.FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: user.email,
          password: password ?? '12345678', // Default temporary password
        );
        finalUser = user.copyWith(id: userCredential.user!.uid);

        // If this is admin creation, immediately sign out the new user to prevent auto-login
        // if (isAdminCreation) {
        //   print('Admin creating user, signing out new user immediately');
        //   await firebase_auth.FirebaseAuth.instance.signOut();
        // }
      }


      final userData = {
        'id': finalUser.id,
        'email': finalUser.email,
        'name': finalUser.name,
        'role': finalUser.role.name,
        'managerId': finalUser.managerId,
        'managerName': finalUser.managerName,
        'createdAt': finalUser.createdAt.toIso8601String(),
        'lastLoginAt': finalUser.lastLoginAt?.toIso8601String(),
        'isActive': finalUser.isActive,
      };

      await _firebase.setDocument('users', finalUser.id, userData);
      print('User created successfully: ${finalUser.email}');
      return finalUser;
    } catch (e) {
      print('Error creating user: $e');
      rethrow;
    }
  }

 

Future<int> getCollectionCount(String collectionName) async {
  // Get a reference to the collection
  final CollectionReference collectionRef = 
      FirebaseFirestore.instance.collection(collectionName);

  // Perform the count aggregation query
  AggregateQuerySnapshot snapshot = await collectionRef.count().get();

  // The count is available in the 'count' property of the snapshot
  // The value is an integer
  final int count = snapshot.count ?? 0;
  
  print('The number of items in $collectionName is: $count');
  return count;
}

// Example usage:
// Future<void> main() async {
//   // Initialize Firebase first
//   // await Firebase.initializeApp();
//   int usersCount = await getCollectionCount('users');
//   print('Total users: $usersCount');
// }


  Future<User?> getUser(String userId) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning null');
      return null;
    }

    try {
      final doc = await _firebase.getDocument('users', userId);
      if (doc.exists && doc.data() != null) {
        return _userFromFirestore(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  Future<List<User>> getUsersByManager(String managerId) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning empty list');
      return [];
    }

    try {
      final query = _firebase.users.where('managerId', isEqualTo: managerId);
      final snapshot = await _firebase.getCollection('users', query: query);

      return snapshot.docs
          .map((doc) => _userFromFirestore(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting users by manager: $e');
      return [];
    }
  }

  Future<List<User>> getAllUsers() async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, returning empty list');
      return [];
    }

    try {
      final snapshot = await _firebase.getCollection('users');
      return snapshot.docs
          .map((doc) => _userFromFirestore(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting all users: $e');
      return [];
    }
  }

  Future<void> updateUser(String userId, Map<String, dynamic> updates) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, user update skipped');
      return;
    }

    await _firebase.updateDocument('users', userId, updates);
  }

  Stream<List<User>> getUsersStream() {
    if (!_firebase.isInitialized) {
      return Stream.value([]);
    }

    return _firebase.getCollectionStream('users').map(
      (snapshot) => snapshot.docs
          .map((doc) => _userFromFirestore(doc.data()))
          .toList(),
    );
  }

  Future<void> resetUserPassword(String email) async {
    if (!_firebase.isInitialized) {
      print('Firebase not available, password reset skipped');
      throw Exception('Firebase not available');
    }

    try {
      await firebase_auth.FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      print('Password reset email sent to: $email');
    } catch (e) {
      print('Error sending password reset email: $e');
      rethrow;
    }
  }
}