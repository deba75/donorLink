import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        
        if (snapshot.hasData) {
          // User is logged in, get their role and navigate accordingly
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(snapshot.data!.uid)
                .snapshots(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              
              if (userSnapshot.hasError) {
                // Handle Firestore permission errors - sign out user and return to login
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  await FirebaseAuth.instance.signOut();
                });
                return const LoginScreen();
              }
              
              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                
                // Handle both old single role and new multiple roles structure
                List<String> userRoles = [];
                if (userData['roles'] != null) {
                  // New multi-role structure
                  userRoles = List<String>.from(userData['roles']);
                } else if (userData['role'] != null) {
                  // Old single role structure - convert to array
                  userRoles = [userData['role'] as String];
                }
                
                final primaryRole = userData['primaryRole'] as String? ?? 
                    (userRoles.isNotEmpty ? userRoles.first : 'donor');
                
                // Navigate based on primary role or show role selection
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (userRoles.length > 1) {
                    // User has multiple roles, navigate to role selection with roles data
                    Navigator.pushReplacementNamed(
                      context, 
                      '/role-selection',
                      arguments: {
                        'userRoles': userRoles,
                        'primaryRole': primaryRole,
                        'userData': userData,
                      },
                    );
                  } else {
                    // Single role, navigate directly
                    final role = primaryRole;
                    switch (role) {
                      case 'donor':
                        Navigator.pushReplacementNamed(context, '/donor-home');
                        break;
                      case 'hospital':
                        Navigator.pushReplacementNamed(context, '/hospital-home');
                        break;
                      case 'admin':
                        Navigator.pushReplacementNamed(context, '/admin-home');
                        break;
                      default:
                        Navigator.pushReplacementNamed(context, '/donor-home');
                    }
                  }
                });
                
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              } else {
                // User document doesn't exist, sign out and return to login
                WidgetsBinding.instance.addPostFrameCallback((_) async {
                  await FirebaseAuth.instance.signOut();
                });
                return const LoginScreen();
              }
            },
          );
        } else {
          // User is not logged in
          return const LoginScreen();
        }
      },
    );
  }
}