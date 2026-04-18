import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/custom_dropdown.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _selectedRole;
  List<String> _availableRoles = [];
  bool _showRoleSelection = false;
  String? _preLoginRole; // Role selected before login

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _checkUserRoles() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      // Note: Admin role is now verified by Firestore roles, not hardcoded credentials
      // The original hardcoded check has been removed for security
      print('DEBUG: Attempting login for email: $email with role: $_preLoginRole');

      // Directly try to sign in instead of checking signInMethods first
      // This is more reliable as it handles all authentication cases

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null && mounted) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .get();

        // Handle admin user - verify admin role from Firestore
        if (_preLoginRole == 'admin') {
          if (!userDoc.exists) {
            print('ERROR: User document not found for admin login attempt');
            Utils.showSnackBar(
              context,
              'User profile not found. Please contact administrator.',
              isError: true,
            );
            await FirebaseAuth.instance.signOut();
            setState(() {
              _isLoading = false;
            });
            return;
          }

          final userData = userDoc.data()!;
          List<String> userRoles = [];
          if (userData['roles'] != null) {
            userRoles = List<String>.from(userData['roles']);
          } else if (userData['role'] != null) {
            userRoles = [userData['role'] as String];
          }

          // Verify user has admin role
          if (!userRoles.contains('admin')) {
            print('ERROR: User attempted admin login without admin role');
            Utils.showSnackBar(
              context,
              'You do not have admin access. Please contact your administrator.',
              isError: true,
            );
            await FirebaseAuth.instance.signOut();
            setState(() {
              _isLoading = false;
            });
            return;
          }

          // Admin user verified - login directly
          _loginWithRole('admin', userData);
          return;
        }

        if (userDoc.exists) {
          final userData = userDoc.data()!;

          // Handle both old single role and new multiple roles structure
          List<String> userRoles = [];
          if (userData['roles'] != null) {
            userRoles = List<String>.from(userData['roles']);
          } else if (userData['role'] != null) {
            userRoles = [userData['role'] as String];
          }

          if (userRoles.isEmpty) {
            Utils.showSnackBar(
              context,
              'No roles found for this account. Please contact support.',
              isError: true,
            );
            await FirebaseAuth.instance.signOut();
            setState(() {
              _isLoading = false;
            });
            return;
          }

          // Check if user has the selected role
          if (_preLoginRole != null && !userRoles.contains(_preLoginRole)) {
            Utils.showSnackBar(
              context,
              'You do not have access to the ${_formatRoleName(_preLoginRole!)} role. Available roles: ${userRoles.map(_formatRoleName).join(', ')}',
              isError: true,
            );
            await FirebaseAuth.instance.signOut();
            setState(() {
              _isLoading = false;
            });
            return;
          }

          // If user has the selected role, login directly
          if (_preLoginRole != null && userRoles.contains(_preLoginRole)) {
            _loginWithRole(_preLoginRole!, userData);
            return;
          }

          // Fallback: Show role selection for multiple roles (shouldn't happen with pre-selection)
          setState(() {
            _availableRoles = userRoles;
            _showRoleSelection = userRoles.length > 1;
            _selectedRole = userRoles.length == 1 ? userRoles.first : null;
            _isLoading = false;
          });

          if (userRoles.length == 1) {
            // Single role - login directly
            _loginWithRole(userRoles.first, userData);
          }
        } else {
          Utils.showSnackBar(
            context,
            'User profile not found. Please contact support.',
            isError: true,
          );
          await FirebaseAuth.instance.signOut();
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      _handleLoginError(e);
    }
  }

  String _formatRoleName(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'hospital':
        return 'Hospital';
      case 'donor':
        return 'Donor';
      default:
        return role.substring(0, 1).toUpperCase() + role.substring(1);
    }
  }

  void _loginWithRole(String role, Map<String, dynamic> userData) async {
    // Validate role selection for multi-role users
    if (_availableRoles.length > 1 && _selectedRole == null) {
      Utils.showSnackBar(
        context,
        'Please select a role to continue.',
        isError: true,
      );
      return;
    }

    // Use selected role or the single available role
    final loginRole = _selectedRole ?? role;

    // Verify user actually has this role
    if (!_availableRoles.contains(loginRole)) {
      Utils.showSnackBar(
        context,
        'You do not have access to the $loginRole role.',
        isError: true,
      );
      return;
    }

    try {
      // Update primary role in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid)
          .update({
            'primaryRole': loginRole,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        Utils.showSnackBar(
          context,
          'Login successful! Welcome back, ${userData['name']}.',
        );

        // Navigate based on selected role
        switch (loginRole) {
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
    } catch (e) {
      Utils.showSnackBar(
        context,
        'Failed to update login role: $e',
        isError: true,
      );
    }
  }

  void _handleLoginError(dynamic error) async {
    print('ERROR: Login error encountered: $error');
    print('ERROR: Error type: ${error.runtimeType}');
    
    await FirebaseAuth.instance.signOut(); // Sign out on error

    if (mounted) {
      String errorMessage;
      if (error is FirebaseAuthException) {
        print('ERROR: Firebase Auth Exception Code: ${error.code}');
        switch (error.code) {
          case 'user-not-found':
            errorMessage = 'No user found with this email. Please sign up first.';
            break;
          case 'wrong-password':
            errorMessage = 'Wrong password provided. Please try again.';
            break;
          case 'invalid-email':
            errorMessage = 'The email address is not valid.';
            break;
          case 'user-disabled':
            errorMessage = 'This user account has been disabled.';
            break;
          case 'too-many-requests':
            errorMessage = 'Too many failed login attempts. Please try again later.';
            break;
          default:
            errorMessage = 'Login failed: ${error.message}';
        }
      } else {
        print('ERROR: Non-Firebase error in login: ${error.toString()}');
        errorMessage = 'An unexpected error occurred. Please try again.';
        if (error.toString().contains('timed out')) {
          errorMessage = 'Connection timed out. Please check your internet.';
        }
      }

      Utils.showSnackBar(context, errorMessage, isError: true);
    }

    setState(() {
      _isLoading = false;
      _showRoleSelection = false;
      _availableRoles = [];
      _selectedRole = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 60),

                // Logo
                Icon(
                  Icons.favorite,
                  size: 80,
                  color: Theme.of(context).primaryColor,
                ),

                const SizedBox(height: 20),

                // App Name
                Text(
                  'DonorLink',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.primaryColor,
                  ),
                ),

                const SizedBox(height: 10),

                // Tagline
                const Text(
                  'Connect Donors with Those in Need',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),

                const SizedBox(height: 60),

                // Email field
                CustomTextField(
                  hintText: 'Email',
                  labelText: 'Email',
                  controller: _emailController,
                  prefixIcon: const Icon(Icons.email),
                  validator: (value) => Utils.validateEmail(value),
                ),

                const SizedBox(height: 20),

                // Password field
                CustomTextField(
                  hintText: 'Password',
                  labelText: 'Password',
                  controller: _passwordController,
                  obscureText: true,
                  prefixIcon: const Icon(Icons.lock),
                  validator: (value) => Utils.validatePassword(value),
                ),

                const SizedBox(height: 20),

                // Pre-login role selection (always shown)
                CustomDropdown(
                  hintText: 'Select your role (Donor/Hospital)',
                  value: _preLoginRole,
                  items: [
                    DropdownMenuItem<String>(
                      value: 'donor',
                      child: Row(
                        children: [
                          Icon(
                            Icons.volunteer_activism,
                            color: AppConstants.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text('Donor'),
                        ],
                      ),
                    ),
                    DropdownMenuItem<String>(
                      value: 'hospital',
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_hospital,
                            color: AppConstants.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text('Hospital'),
                        ],
                      ),
                    ),
                    DropdownMenuItem<String>(
                      value: 'admin',
                      child: Row(
                        children: [
                          Icon(
                            Icons.admin_panel_settings,
                            color: AppConstants.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text('Admin'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _preLoginRole = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select your role';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // Post-login role selection dropdown (shown only when user has multiple roles)
                if (_showRoleSelection) ...[
                  CustomDropdown(
                    hintText: 'Select Role to Login As',
                    value: _selectedRole,
                    items: _availableRoles.map((role) {
                      return DropdownMenuItem<String>(
                        value: role,
                        child: Row(
                          children: [
                            Icon(
                              _getRoleIcon(role),
                              color: AppConstants.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(_formatRoleName(role)),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedRole = value;
                      });
                    },
                    validator: (value) {
                      if (_showRoleSelection && value == null) {
                        return 'Please select a role';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                ],

                // Forgot Password link
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pushNamed(context, '/forgot-password');
                    },
                    child: Text(
                      'Forgot Password?',
                      style: TextStyle(color: AppConstants.primaryColor),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Login button
                CustomButton(
                  text: _showRoleSelection
                      ? 'Login as ${_formatRoleName(_selectedRole ?? 'Role')}'
                      : 'Login',
                  onPressed: () {
                    if (_showRoleSelection) {
                      // Multi-role login
                      if (_selectedRole != null) {
                        // We need to get userData again, but we can get it from current user
                        FirebaseFirestore.instance
                            .collection('users')
                            .doc(FirebaseAuth.instance.currentUser!.uid)
                            .get()
                            .then((doc) {
                              if (doc.exists) {
                                _loginWithRole(_selectedRole!, doc.data()!);
                              }
                            });
                      } else {
                        Utils.showSnackBar(
                          context,
                          'Please select a role to continue.',
                          isError: true,
                        );
                      }
                    } else {
                      // Initial login to check roles
                      _checkUserRoles();
                    }
                  },
                  isLoading: _isLoading,
                ),

                const SizedBox(height: 20),

                // Sign up option
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Don\'t have an account?'),
                    TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/signup');
                      },
                      child: Text(
                        'Sign Up',
                        style: TextStyle(
                          color: AppConstants.primaryColor,
                          fontWeight: FontWeight.bold,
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

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'donor':
        return Icons.volunteer_activism;
      case 'hospital':
        return Icons.local_hospital;
      case 'admin':
        return Icons.admin_panel_settings;
      default:
        return Icons.person;
    }
  }
}
