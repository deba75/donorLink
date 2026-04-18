import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase_options.dart';

class FirebaseConnectionTest extends StatefulWidget {
  const FirebaseConnectionTest({Key? key}) : super(key: key);

  @override
  State<FirebaseConnectionTest> createState() => _FirebaseConnectionTestState();
}

class _FirebaseConnectionTestState extends State<FirebaseConnectionTest> {
  String _status = 'Testing Firebase Connection...';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _testFirebaseConnection();
  }

  Future<void> _testFirebaseConnection() async {
    try {
      setState(() {
        _status = 'Step 1: Checking Firebase initialization...';
      });

      // Check if Firebase is initialized
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      setState(() {
        _status = 'Step 2: Firebase initialized successfully!\n';
      });

      // Test Firestore connection
      setState(() {
        _status += 'Step 3: Testing Firestore connection...';
      });

      // Try to access Firestore (this will show if rules are blocking)
      final firestore = FirebaseFirestore.instance;
      
      // Test with a simple read that should be allowed
      try {
        await firestore.collection('test').doc('connection').get();
        setState(() {
          _status += '\nStep 4: Firestore connection successful!';
        });
      } catch (e) {
        setState(() {
          _status += '\nStep 4: Firestore Error: $e';
        });
      }

      // Test Firebase Auth
      setState(() {
        _status += '\nStep 5: Testing Firebase Auth...';
      });

      final auth = FirebaseAuth.instance;
      final currentUser = auth.currentUser;
      
      setState(() {
        _status += '\nStep 6: Auth Status: ${currentUser != null ? 'User logged in: ${currentUser.email}' : 'No user logged in'}';
      });

      // Test creating a test user (if no user is logged in)
      if (currentUser == null) {
        setState(() {
          _status += '\nStep 7: Testing user creation...';
        });

        try {
          final testEmail = 'test_${DateTime.now().millisecondsSinceEpoch}@test.com';
          final credential = await auth.createUserWithEmailAndPassword(
            email: testEmail,
            password: 'testpassword123',
          );

          setState(() {
            _status += '\nStep 8: Test user created successfully!';
          });

          // Now test Firestore write with authenticated user
          await firestore.collection('users').doc(credential.user!.uid).set({
            'name': 'Test User',
            'email': testEmail,
            'role': 'test',
            'createdAt': FieldValue.serverTimestamp(),
          });

          setState(() {
            _status += '\nStep 9: Firestore write test successful!';
          });

          // Clean up - delete test user
          await credential.user!.delete();
          setState(() {
            _status += '\nStep 10: Test user cleaned up.';
          });

        } catch (e) {
          setState(() {
            _status += '\nStep 8: Auth/Firestore Error: $e';
          });
        }
      } else {
        // Test Firestore read/write with existing user
        try {
          await firestore.collection('users').doc(currentUser.uid).get();
          setState(() {
            _status += '\nStep 7: Firestore read with existing user: SUCCESS';
          });
        } catch (e) {
          setState(() {
            _status += '\nStep 7: Firestore read error: $e';
          });
        }
      }

      setState(() {
        _status += '\n\n✅ Firebase Connection Test Complete!';
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _status = 'Firebase Connection FAILED: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Connection Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (_isLoading)
              const LinearProgressIndicator(),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _status,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _status = 'Retesting Firebase Connection...';
                });
                _testFirebaseConnection();
              },
              child: const Text('Retest Connection'),
            ),
          ],
        ),
      ),
    );
  }
}