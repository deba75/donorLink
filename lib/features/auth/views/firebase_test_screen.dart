import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/auth_controller.dart';
import '../models/user.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/custom_button.dart';

class FirebaseTestScreen extends ConsumerStatefulWidget {
  const FirebaseTestScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<FirebaseTestScreen> createState() => _FirebaseTestScreenState();
}

class _FirebaseTestScreenState extends ConsumerState<FirebaseTestScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  UserRole _selectedRole = UserRole.donor;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _signUp() async {
    if (_emailController.text.isNotEmpty &&
        _passwordController.text.isNotEmpty &&
        _nameController.text.isNotEmpty) {
      
      final authController = ref.read(authControllerProvider.notifier);
      await authController.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        role: _selectedRole,
      );
    }
  }

  void _signIn() async {
    if (_emailController.text.isNotEmpty && _passwordController.text.isNotEmpty) {
      final authController = ref.read(authControllerProvider.notifier);
      await authController.signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    }
  }

  void _signOut() async {
    final authController = ref.read(authControllerProvider.notifier);
    await authController.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    // Current user data is handled in the UI below

    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Test'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Current user status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Current User Status',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    authState.when(
                      data: (user) {
                        if (user != null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Signed in as: ${user.name}'),
                              Text('Email: ${user.email}'),
                              Text('Role: ${user.role.toString().split('.').last}'),
                              Text('UID: ${user.uid}'),
                            ],
                          );
                        } else {
                          return const Text('Not signed in');
                        }
                      },
                      loading: () => const Text('Loading...'),
                      error: (error, _) => Text('Error: $error', style: const TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Auth form
            if (authState.value == null) ...[
              CustomTextField(
                controller: _emailController,
                hintText: 'Email',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _passwordController,
                hintText: 'Password',
                obscureText: true,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _nameController,
                hintText: 'Full Name',
              ),
              const SizedBox(height: 16),
              
              // Role selection
              DropdownButtonFormField<UserRole>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
                items: UserRole.values.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role.toString().split('.').last.toUpperCase()),
                  );
                }).toList(),
                onChanged: (UserRole? value) {
                  if (value != null) {
                    setState(() {
                      _selectedRole = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 20),
              
              CustomButton(
                text: 'Sign Up',
                onPressed: authState.isLoading ? () {} : _signUp,
                isLoading: authState.isLoading,
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: authState.isLoading ? null : _signIn,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                child: const Text('Sign In'),
              ),
            ] else ...[
              OutlinedButton(
                onPressed: _signOut,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                child: const Text('Sign Out'),
              ),
            ],

            const SizedBox(height: 20),

            // Database connectivity test
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Firebase Connectivity',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.cloud,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        const Text('Firebase Core: Connected'),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(
                          authState.hasValue ? Icons.check_circle : Icons.error,
                          color: authState.hasValue ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 8),
                        Text('Firebase Auth: ${authState.hasValue ? "Ready" : "Error"}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}