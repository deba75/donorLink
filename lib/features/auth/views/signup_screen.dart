import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_dropdown.dart';
import '../../../widgets/custom_text_field.dart';
import '../controllers/auth_controller.dart';
import '../models/user.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedRole = AppConstants.roleDonor;
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _signup() async {
    if (_formKey.currentState!.validate()) {
      if (_passwordController.text != _confirmPasswordController.text) {
        Utils.showSnackBar(
          context,
          'Passwords do not match',
          isError: true,
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final username = _usernameController.text.trim();
        final password = _passwordController.text.trim();
        final phone = _phoneController.text.trim();

        // Register the user - using Firebase Auth now
        await ref.read(authControllerProvider.notifier).signUpWithEmail(
          email: username, // Using username as email for now
          password: password,
          name: username,
          role: _selectedRole == 'donor' ? UserRole.donor :
                _selectedRole == 'hospital' ? UserRole.hospital : UserRole.admin,
          phone: phone,
        );

        Utils.showSnackBar(
          context,
          'Account created successfully! Please login.',
        );
        Navigator.pop(context); // Go back to login screen
      } catch (e) {
        Utils.showSnackBar(
          context,
          'Failed to create account: ${e.toString()}',
          isError: true,
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Account'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Join DonorLink',
                  style: AppConstants.headingStyle,
                ),
                
                const SizedBox(height: 10),
                
                const Text(
                  'Create an account to start donating or managing blood supplies',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                
                const SizedBox(height: 40),
                
                // Username field
                CustomTextField(
                  hintText: 'Choose a username',
                  labelText: 'Username',
                  controller: _usernameController,
                  prefixIcon: const Icon(Icons.person),
                  validator: (value) => Utils.validateNotEmpty(value, 'Username'),
                ),
                
                const SizedBox(height: 20),
                
                // Phone number field
                CustomTextField(
                  hintText: 'Enter your mobile number',
                  labelText: 'Mobile Number *',
                  controller: _phoneController,
                  prefixIcon: const Icon(Icons.phone),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Mobile number is required';
                    }
                    if (value.length < 10) {
                      return 'Please enter a valid mobile number';
                    }
                    return null;
                  },
                ),
                
                const SizedBox(height: 20),
                
                // Password field
                CustomTextField(
                  hintText: 'Choose a password',
                  labelText: 'Password',
                  controller: _passwordController,
                  obscureText: true,
                  prefixIcon: const Icon(Icons.lock),
                  validator: (value) => Utils.validatePassword(value),
                ),
                
                const SizedBox(height: 20),
                
                // Confirm password field
                CustomTextField(
                  hintText: 'Confirm your password',
                  labelText: 'Confirm Password',
                  controller: _confirmPasswordController,
                  obscureText: true,
                  prefixIcon: const Icon(Icons.lock_outline),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Confirm password is required';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                
                const SizedBox(height: 20),
                
                // Role selection dropdown
                CustomDropdown<String>(
                  hintText: 'Select your role',
                  value: _selectedRole,
                  items: [
                    DropdownMenuItem(
                      value: AppConstants.roleDonor,
                      child: const Text('Donor'),
                    ),
                    DropdownMenuItem(
                      value: AppConstants.roleHospital,
                      child: const Text('Hospital'),
                    ),
                    DropdownMenuItem(
                      value: AppConstants.roleAdmin,
                      child: const Text('Admin'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRole = value;
                      });
                    }
                  },
                ),
                
                const SizedBox(height: 40),
                
                // Sign Up button
                CustomButton(
                  text: 'Create Account',
                  onPressed: _signup,
                  isLoading: _isLoading,
                ),
                
                const SizedBox(height: 20),
                
                // Login Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Go back to login screen
                      },
                      child: Text(
                        'Login',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppConstants.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}