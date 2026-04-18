// Admin Setup Utility
// This file contains instructions and code to set up the admin account

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Admin credentials - hardcoded as per requirements
const String ADMIN_EMAIL = 'admin@gmail.com';
const String ADMIN_PASSWORD = 'admin123';

/// Setup admin account in Firebase
/// This function should be called once to create the admin account
///
/// Usage: Call this from a debug screen or run once during initial setup
Future<void> setupAdminAccount() async {
  try {
    // Try to create the admin account
    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
          email: ADMIN_EMAIL,
          password: ADMIN_PASSWORD,
        );

    if (credential.user != null) {
      // Create admin user document in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
            'email': ADMIN_EMAIL,
            'name': 'Administrator',
            'roles': ['admin'],
            'primaryRole': 'admin',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'isActive': true,
          });

      // Update display name
      await credential.user!.updateDisplayName('Administrator');

      print('✅ Admin account created successfully!');
      print('Email: $ADMIN_EMAIL');
      print('Password: $ADMIN_PASSWORD');
    }
  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      print('ℹ️  Admin account already exists.');
      print('Email: $ADMIN_EMAIL');
      print('Password: $ADMIN_PASSWORD');

      // Sign in to verify it works
      try {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: ADMIN_EMAIL,
          password: ADMIN_PASSWORD,
        );
        print('✅ Admin login verified successfully!');
        await FirebaseAuth.instance.signOut();
      } catch (loginError) {
        print('❌ Admin account exists but login failed: $loginError');
      }
    } else {
      print('❌ Error creating admin account: ${e.message}');
      rethrow;
    }
  } catch (e) {
    print('❌ Unexpected error: $e');
    rethrow;
  }
}

/// Verify admin account exists and is properly configured
Future<bool> verifyAdminAccount() async {
  try {
    // Try to sign in
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: ADMIN_EMAIL,
      password: ADMIN_PASSWORD,
    );

    if (credential.user != null) {
      // Check Firestore document
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      await FirebaseAuth.instance.signOut();

      if (doc.exists) {
        final data = doc.data()!;
        final roles = List<String>.from(data['roles'] ?? []);
        return roles.contains('admin');
      }
    }
    return false;
  } catch (e) {
    print('Admin verification failed: $e');
    return false;
  }
}

/// Instructions for manual Firebase Console setup:
/// 
/// 1. Go to Firebase Console (https://console.firebase.google.com/)
/// 2. Select your project
/// 3. Navigate to Authentication > Users
/// 4. Click "Add user"
/// 5. Enter:
///    - Email: admin@gmail.com
///    - Password: admin123
/// 6. Click "Add user"
/// 
/// The Firestore document will be automatically created on first login
/// through the app.
