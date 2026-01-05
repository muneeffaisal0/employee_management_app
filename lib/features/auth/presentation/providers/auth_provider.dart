import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:employee_management_app/features/auth/presentation/providers/auth_state.dart';
import 'package:employee_management_app/shared/models/user.dart';
import 'package:employee_management_app/core/services/user_service.dart';
import 'package:employee_management_app/core/services/firebase_service.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

class AuthNotifier extends StateNotifier<AuthState> {
  final UserService _userService = UserService();
  final FirebaseService _firebaseService = FirebaseService();
  firebase_auth.FirebaseAuth? _auth;

  AuthNotifier() : super(AuthInitial()) {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    try {
      await _firebaseService.initialize();
      if (_firebaseService.isInitialized) {
        _auth = firebase_auth.FirebaseAuth.instance;
        _auth!.authStateChanges().listen(_onAuthStateChanged);
      }
      _loadSavedUser();
    } catch (e) {
      print('Firebase auth not available, using local mode: $e');
      _loadSavedUser();
    }
  }

  void _onAuthStateChanged(firebase_auth.User? firebaseUser) {
    if (firebaseUser == null) {
      state = AuthInitial();
    } else {
      // If currently authenticated as admin, don't switch to newly created users
      if (state is AuthAuthenticated) {
        final currentUser = (state as AuthAuthenticated).user;
        if ((currentUser.role == UserRole.admin || currentUser.role == UserRole.seniorManager) &&
            firebaseUser.uid != currentUser.id) {
          print('Admin user authenticated, ignoring auth state change to different user: ${firebaseUser.uid}');
          return;
        }
      }
      _loadUserData(firebaseUser.uid);
    }
  }

  Future<void> _loadUserData(String userId) async {
    try {
      final user = await _userService.getUser(userId);
      if (user != null) {
        // Update last login
        await _userService.updateUser(userId, {
          'lastLoginAt': DateTime.now().toIso8601String(),
        });

        state = AuthAuthenticated(user);
      } else {
        state = AuthError('User data not found');
      }
    } catch (e) {
      state = AuthError('Failed to load user data: $e');
    }
  }

  Future<void> _loadSavedUser() async {
    if (_auth != null) {
      // Check if user is already signed in with Firebase
      final currentUser = _auth!.currentUser;
      if (currentUser != null) {
        await _loadUserData(currentUser.uid);
        return;
      }
    }

    // Fallback to local storage
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    final email = prefs.getString('user_email');
    final name = prefs.getString('user_name');
    final roleString = prefs.getString('user_role');

    if (userId != null && email != null && name != null && roleString != null) {
      final role = UserRole.values.firstWhere(
        (e) => e.name == roleString,
        orElse: () => UserRole.employee,
      );

      final user = User(
        id: userId,
        email: email,
        name: name,
        role: role,
        createdAt: DateTime.now(),
      );

      state = AuthAuthenticated(user);
    }
  }

  Future<void> signIn(String email, String password) async {
    state = AuthLoading();
    try {
      if (_auth != null) {
        // Use Firebase Auth
        final userCredential = await _auth!.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        // User data will be loaded via _onAuthStateChanged
      } else {
        // Fallback to local mock authentication
        await Future.delayed(const Duration(seconds: 1)); // Simulate network delay

        if (email.isNotEmpty && password.length >= 6) {
          final role = _getRoleFromEmail(email);

          final user = User(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            email: email,
            name: _extractNameFromEmail(email),
            role: role,
            createdAt: DateTime.now(),
          );

          // Save to local storage
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_id', user.id);
          await prefs.setString('user_email', user.email);
          await prefs.setString('user_name', user.name);
          await prefs.setString('user_role', user.role.name);

          state = AuthAuthenticated(user);
        } else {
          state = AuthError('Invalid email or password');
        }
      }
    } catch (e) {
      state = AuthError('Authentication failed: ${e.toString()}');
    }
  }

  Future<void> signUp(String email, String password, String name, UserRole role) async {
    state = AuthLoading();
    try {
      if (_auth != null) {
        // Use Firebase Auth
        final userCredential = await _auth!.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final user = User(
          id: userCredential.user!.uid,
          email: email,
          name: name,
          role: role,
          createdAt: DateTime.now(),
        );

        // Create user document in Firestore
        final createdUser = await _userService.createUser(user);
        state = AuthAuthenticated(createdUser);
      } else {
        // Fallback to local mock registration
        await Future.delayed(const Duration(seconds: 1)); // Simulate network delay

        if (email.isNotEmpty && password.length >= 6 && name.isNotEmpty) {
          final user = User(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            email: email,
            name: name,
            role: role,
            createdAt: DateTime.now(),
          );

          // Save to local storage
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_id', user.id);
          await prefs.setString('user_email', user.email);
          await prefs.setString('user_name', user.name);
          await prefs.setString('user_role', user.role.name);

          state = AuthAuthenticated(user);
        } else {
          state = AuthError('Please fill all fields correctly');
        }
      }
    } catch (e) {
      state = AuthError('Registration failed: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    if (_auth != null) {
      await _auth!.signOut();
    } else {
      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    }
    state = AuthUnauthenticated();
  }

  UserRole _getRoleFromEmail(String email) {
    // Demo logic: determine role based on email pattern
    if (email.contains('admin')) return UserRole.admin;
    if (email.contains('senior') || email.contains('manager')) return UserRole.seniorManager;
    if (email.contains('mgr') || email.contains('lead')) return UserRole.manager;
    return UserRole.employee;
  }

  String _extractNameFromEmail(String email) {
    // Extract name from email (before @)
    final namePart = email.split('@').first;
    // Capitalize first letter of each word
    return namePart.split('.').map((word) =>
      word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : word
    ).join(' ');
  }
}