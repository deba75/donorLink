import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class SimpleFirebaseTestScreen extends ConsumerStatefulWidget {
  const SimpleFirebaseTestScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<SimpleFirebaseTestScreen> createState() => _SimpleFirebaseTestScreenState();
}

class _SimpleFirebaseTestScreenState extends ConsumerState<SimpleFirebaseTestScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;
  String _message = '';
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _checkFirebaseConnection();
    // Listen to auth state changes
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      setState(() {
        _currentUser = user;
      });
    });
  }

  Future<void> _checkFirebaseConnection() async {
    try {
      final app = Firebase.app();
      setState(() {
        _message = 'Firebase connected successfully!\n'
                  'App name: ${app.name}\n'
                  'Project ID: ${app.options.projectId}\n'
                  'App ID: ${app.options.appId}';
      });
      
      // Test Firebase Auth connection
      FirebaseAuth.instance; // Just to verify it's accessible
      setState(() {
        _message += '\n\nFirebase Auth: Ready ✅';
      });
      
    } catch (e) {
      setState(() {
        _message = 'Firebase connection error: $e\n'
                  'Please check your Firebase configuration.';
      });
      print('Detailed Firebase error: $e');
    }
  }

  Future<void> _signUp() async {
    if (_emailController.text.isEmpty || 
        _passwordController.text.isEmpty || 
        _nameController.text.isEmpty) {
      setState(() {
        _message = 'Please fill all fields';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = 'Creating account...';
    });

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // Update display name
      await credential.user?.updateDisplayName(_nameController.text.trim());

      setState(() {
        _message = 'Account created successfully!';
        _isLoading = false;
      });

      // Clear fields
      _emailController.clear();
      _passwordController.clear();
      _nameController.clear();

    } on FirebaseAuthException catch (e) {
      setState(() {
        _isLoading = false;
        _message = 'Auth Error [${e.code}]: ${e.message}';
      });
      print('Firebase Auth Error: ${e.code} - ${e.message}');
    } catch (e) {
      setState(() {
        _isLoading = false;
        _message = 'Unexpected error: $e';
      });
      print('Unexpected signup error: $e');
    }
  }

  Future<void> _signIn() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      setState(() {
        _message = 'Please enter email and password';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _message = 'Signing in...';
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      setState(() {
        _message = 'Signed in successfully!';
        _isLoading = false;
      });

      // Clear fields
      _emailController.clear();
      _passwordController.clear();

    } on FirebaseAuthException catch (e) {
      setState(() {
        _isLoading = false;
        _message = 'Error: ${e.message}';
      });
    }
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      setState(() {
        _message = 'Signed out successfully!';
      });
    } catch (e) {
      setState(() {
        _message = 'Sign out error: $e';
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simple Firebase Test'),
        backgroundColor: Colors.red[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Firebase Status
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Firebase Status',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(_message),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),

            // Current User Info
            Card(
              color: _currentUser != null ? Colors.green[50] : Colors.grey[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current User',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (_currentUser != null) ...[
                      Text('✅ Signed in as: ${_currentUser!.displayName ?? 'No name'}'),
                      Text('📧 Email: ${_currentUser!.email}'),
                      Text('🆔 UID: ${_currentUser!.uid}'),
                      Text('📅 Created: ${_currentUser!.metadata.creationTime}'),
                    ] else ...[
                      const Text('❌ Not signed in'),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Auth Form
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Authentication Test',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    
                    if (_currentUser == null) ...[
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                        obscureText: true,
                      ),
                      const SizedBox(height: 16),
                      
                      ElevatedButton(
                        onPressed: _isLoading ? null : _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Sign Up'),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      OutlinedButton(
                        onPressed: _isLoading ? null : _signIn,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Sign In'),
                      ),
                    ] else ...[
                      ElevatedButton(
                        onPressed: _signOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Sign Out'),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Navigation
            if (_currentUser != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Navigation',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text('Go to Login Screen'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}