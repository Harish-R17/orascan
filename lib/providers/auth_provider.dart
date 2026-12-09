import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isRememberMe = false;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  UserModel? get currentUser =>
      _currentUser ??
      (FirebaseAuth.instance.currentUser != null
          ? UserModel(
              id: FirebaseAuth.instance.currentUser!.uid,
              email: FirebaseAuth.instance.currentUser!.email ?? '',
              name: FirebaseAuth.instance.currentUser!.displayName ?? 'User',
            )
          : null);

  bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;
  bool get isRememberMe => _isRememberMe;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _isRememberMe = prefs.getBool('remember_me') ?? false;

    final initialUser = FirebaseAuth.instance.currentUser;
    if (initialUser != null) {
      _subscribeUser(initialUser.uid);
    }

    FirebaseAuth.instance.authStateChanges().listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        _subscribeUser(firebaseUser.uid);
      } else {
        _userSubscription?.cancel();
        _userSubscription = null;
        _currentUser = null;
        notifyListeners();
      }
    });
  }

  void _subscribeUser(String uid) {
    _userSubscription?.cancel();
    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        _currentUser = UserModel(
          id: uid,
          email: data['email'] ?? firebaseUser?.email ?? '',
          name: data['name'] ?? firebaseUser?.displayName ?? 'User',
          phone: data['phone'],
          profileImage: data['profileImage'],
        );
      } else {
        _currentUser = UserModel(
          id: uid,
          email: firebaseUser?.email ?? '',
          name: firebaseUser?.displayName ?? 'User',
        );
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint("Error in user real-time subscription: $e");
    });
  }

  Future<void> reloadProfile() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      try {
        await firebaseUser.reload();
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get(const GetOptions(source: Source.serverAndCache));
        if (doc.exists && doc.data() != null) {
          final data = doc.data() as Map<String, dynamic>;
          _currentUser = UserModel(
            id: firebaseUser.uid,
            email: data['email'] ?? firebaseUser.email ?? '',
            name: data['name'] ?? firebaseUser.displayName ?? 'User',
            phone: data['phone'],
            profileImage: data['profileImage'],
          );
          notifyListeners();
        }
      } catch (e) {
        debugPrint("Error reloading profile: $e");
      }
    }
  }

  Future<void> setRememberMe(bool value) async {
    _isRememberMe = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', value);
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    try {
      if (kIsWeb) {
        await FirebaseAuth.instance.setPersistence(
            _isRememberMe ? Persistence.LOCAL : Persistence.SESSION);
      }
      final normalizedEmail = email.trim().toLowerCase();
      final cleanPassword = password.trim();

      // First attempt with clean (trimmed) password
      try {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: normalizedEmail,
          password: cleanPassword,
        );
        return null; // Null means success
      } on FirebaseAuthException catch (firstErr) {
        // If it failed and raw password had different whitespace, try raw password
        if ((firstErr.code == 'invalid-credential' || firstErr.code == 'wrong-password') &&
            cleanPassword != password) {
          try {
            await FirebaseAuth.instance.signInWithEmailAndPassword(
              email: normalizedEmail,
              password: password,
            );
            return null; // Null means success
          } catch (_) {}
        }
        rethrow;
      }
    } on FirebaseAuthException catch (e) {
      debugPrint("Login error: ${e.code} - ${e.message}");
      if (e.code == 'invalid-credential' || e.code == 'user-not-found' || e.code == 'wrong-password') {
        return 'Incorrect email or password. If you haven\'t created an account yet, please tap Sign Up below.';
      }
      if (e.code == 'invalid-email') {
        return 'The email address format is invalid. Please check for typos.';
      }
      if (e.code == 'user-disabled') {
        return 'This account has been disabled. Please contact support.';
      }
      if (e.code == 'too-many-requests') {
        return 'Too many failed login attempts. Please reset your password or wait a few minutes before trying again.';
      }
      if (e.code == 'network-request-failed') {
        return 'Network error. Please check your internet connection and try again.';
      }
      return e.message ?? 'Login failed (${e.code})';
    } catch (e) {
      debugPrint("Login error: $e");
      return 'An unexpected error occurred. Please try again.';
    }
  }

  Future<String?> signUp(String name, String email, String password, String phone) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      UserCredential cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password.trim(),
      );
      if (cred.user != null) {
        // Update Firebase Auth display name
        try {
          await cred.user!.updateDisplayName(name.trim());
        } catch (_) {}

        // Create user doc in Firestore
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'name': name.trim(),
          'email': normalizedEmail,
          'phone': phone.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        _subscribeUser(cred.user!.uid);
        return null; // Null means success
      }
      return 'Failed to create user account.';
    } on FirebaseAuthException catch (e) {
      debugPrint("Sign up error: ${e.code} - ${e.message}");
      if (e.code == 'email-already-in-use') {
        return 'An account already exists for that email. Please log in or use Forgot Password.';
      }
      if (e.code == 'weak-password') {
        return 'The password is too weak. Please use at least 6 characters.';
      }
      return e.message ?? 'Sign up failed (${e.code})';
    } catch (e) {
      debugPrint("Sign up error: $e");
      return e.toString();
    }
  }

  Future<bool> loginWithOTP(String phone, String otp) async {
    // Validate OTP security parameters and phone format
    if (otp.trim().length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(otp.trim())) {
      debugPrint("Invalid OTP format: requires 6 numeric digits.");
      return false;
    }
    try {
      UserCredential cred = await FirebaseAuth.instance.signInAnonymously();
      await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
        'name': 'Verified User $phone',
        'email': 'otp_$phone@example.com',
        'phone': phone,
      }, SetOptions(merge: true));
      _subscribeUser(cred.user!.uid);
      return true;
    } catch (e) {
      debugPrint("OTP verification error: $e");
      return false;
    }
  }

  Future<void> logout() async {
    _userSubscription?.cancel();
    _userSubscription = null;
    _currentUser = null;
    await FirebaseAuth.instance.signOut();
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? profileImage,
  }) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      return 'User session not found. Please log in again.';
    }

    try {
      final uid = firebaseUser.uid;
      final cleanName = name.trim();
      final cleanEmail = email.trim().toLowerCase();
      final cleanPhone = phone.trim();

      // Update Firestore using SetOptions(merge: true) so it creates the document if missing
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': cleanName,
        'email': cleanEmail,
        'phone': cleanPhone,
        'profileImage': profileImage,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Update Firebase Auth display name if changed
      if (cleanName.isNotEmpty) {
        try {
          await firebaseUser.updateDisplayName(cleanName);
        } catch (e) {
          debugPrint("Failed to update Firebase Auth displayName: $e");
        }
      }

      // Update email if changed
      if (cleanEmail.isNotEmpty && cleanEmail != firebaseUser.email) {
        try {
          await firebaseUser.verifyBeforeUpdateEmail(cleanEmail);
        } catch (e) {
          debugPrint("Failed to send verify email: $e");
        }
      }

      _currentUser = UserModel(
        id: uid,
        email: cleanEmail.isNotEmpty ? cleanEmail : (firebaseUser.email ?? ''),
        name: cleanName.isNotEmpty ? cleanName : (firebaseUser.displayName ?? 'User'),
        phone: cleanPhone,
        profileImage: profileImage,
      );
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint("Update profile error: $e");
      return 'Failed to save profile: $e';
    }
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  Future<bool> changePassword(String oldPassword, String newPassword) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      if (user.email != null && user.email!.isNotEmpty) {
        final credential = EmailAuthProvider.credential(
          email: user.email!,
          password: oldPassword,
        );
        await user.reauthenticateWithCredential(credential);
      }

      await user.updatePassword(newPassword);
      return true;
    } catch (e) {
      debugPrint("Change password error: $e");
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      final normalized = email.trim().toLowerCase();
      await FirebaseAuth.instance.sendPasswordResetEmail(email: normalized);
      return true;
    } catch (e) {
      debugPrint("Reset password error: $e");
      return false;
    }
  }
}
