import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../core/constants.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../core/utils.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({Key? key}) : super(key: key);

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedRole = AppConstants.roleDonor;
  String _selectedBloodType = AppConstants.bloodTypes[0];
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _signUp() async {
    if (_formKey.currentState!.validate()) {
      // Check if passwords match
      if (_passwordController.text != _confirmPasswordController.text) {
        Utils.showSnackBar(context, 'Passwords do not match', isError: true);
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        UserCredential? credential;
        User? user;
        bool isExistingUser = false;

        // Check if user already exists with this email
        try {
          final signInMethods = await FirebaseAuth.instance
              .fetchSignInMethodsForEmail(_emailController.text.trim());

          if (signInMethods.isNotEmpty) {
            // Email exists, try to sign in with provided password
            try {
              credential = await FirebaseAuth.instance
                  .signInWithEmailAndPassword(
                    email: _emailController.text.trim(),
                    password: _passwordController.text,
                  );
              user = credential.user;
              isExistingUser = true;
            } catch (e) {
              // Wrong password for existing email
              Utils.showSnackBar(
                context,
                'This email is already registered. Please use the correct password or try logging in.',
                isError: true,
              );
              setState(() {
                _isLoading = false;
              });
              return;
            }
          } else {
            // Email doesn't exist, create new account
            credential = await FirebaseAuth.instance
                .createUserWithEmailAndPassword(
                  email: _emailController.text.trim(),
                  password: _passwordController.text,
                );
            user = credential.user;
            // Update display name for new users
            await user?.updateDisplayName(_nameController.text.trim());
          }
        } catch (e) {
          // Create new account if fetch methods fails
          credential = await FirebaseAuth.instance
              .createUserWithEmailAndPassword(
                email: _emailController.text.trim(),
                password: _passwordController.text,
              );
          user = credential.user;
          await user?.updateDisplayName(_nameController.text.trim());
        }

        // Save user data to Firestore
        if (user != null) {
          print('DEBUG: Starting Firestore operations for UID: ${user.uid}');

          // Delay to ensure auth propagates to Firestore (increased from 1s to 3s for slower networks)
          await Future.delayed(const Duration(seconds: 3));

          try {
            // Get existing user document if it exists
            print('DEBUG: Attempting to fetch user document...');
            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get()
                .timeout(
                  const Duration(seconds: 30),
                  onTimeout: () {
                    print('ERROR: Firestore get() operation timed out after 30s!');
                    throw Exception('Firestore operation timed out. Please check your internet connection.');
                  },
                );
            print(
              'DEBUG: User document fetch successful. Exists: ${userDoc.exists}',
            );

            List<String> existingRoles = [];
            Map<String, dynamic> userData = {};

            if (userDoc.exists && isExistingUser) {
              // User document exists, get existing roles
              userData = userDoc.data() as Map<String, dynamic>;
              existingRoles = List<String>.from(userData['roles'] ?? []);

              // Check if user already has this role
              if (existingRoles.contains(_selectedRole)) {
                Utils.showSnackBar(
                  context,
                  'You already have a $_selectedRole account with this email. Please login instead.',
                  isError: true,
                );
                await FirebaseAuth.instance.signOut();
                setState(() {
                  _isLoading = false;
                });
                return;
              }
            }

            // Add new role to existing roles
            existingRoles.add(_selectedRole);

            // Update or create user document with multiple roles support
            print('DEBUG: Attempting to create/update user document for UID: ${user.uid}');
            print('DEBUG: Data to write: {name, email, phone, roles: $existingRoles, primaryRole: $_selectedRole}');
            
            try {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .set({
                    'name': _nameController.text.trim(),
                    'email': _emailController.text.trim(),
                    'phone': _phoneController.text.trim(),
                    'roles':
                        existingRoles, // Changed from 'role' to 'roles' array
                    'primaryRole': _selectedRole, // Current selected role
                    'bloodType': _selectedRole == AppConstants.roleDonor
                        ? _selectedBloodType
                        : userData['bloodType'],
                    'createdAt':
                        userData['createdAt'] ?? FieldValue.serverTimestamp(),
                    'updatedAt': FieldValue.serverTimestamp(),
                    'isActive': true,
                  }, SetOptions(merge: true));
              print('DEBUG: User document created/updated successfully');
            } on FirebaseException catch (fbError) {
              print('ERROR: Firebase Exception during user document write');
              print('ERROR: Code: ${fbError.code}');
              print('ERROR: Message: ${fbError.message}');
              print('ERROR: Plugin: ${fbError.plugin}');
              print('ERROR: Full error: $fbError');
              rethrow;
            }

            // Create role-specific profile (only if not exists)
            if (_selectedRole == AppConstants.roleDonor) {
              print('DEBUG: Checking donor profile');
              try {
                final donorDoc = await FirebaseFirestore.instance
                    .collection('donor_profiles')
                    .doc(user.uid)
                    .get();
                print('DEBUG: Donor profile exists: ${donorDoc.exists}');

                if (!donorDoc.exists) {
                  print('DEBUG: Creating donor profile with data: {bloodType: $_selectedBloodType, isAvailable: true}');
                  await FirebaseFirestore.instance
                      .collection('donor_profiles')
                      .doc(user.uid)
                      .set({
                        'bloodType': _selectedBloodType,
                        'isAvailable': true,
                        'location': null,
                        'phone': _phoneController.text.trim(),
                        'age': null,
                        'lastDonation': null,
                        'medicalConditions': [],
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                  print('DEBUG: Donor profile created successfully');
                }
              } on FirebaseException catch (fbError) {
                print('ERROR: Firebase Exception on donor profile creation');
                print('ERROR: Code: ${fbError.code}, Message: ${fbError.message}');
                rethrow;
              }
            } else if (_selectedRole == AppConstants.roleHospital) {
              print('DEBUG: Checking hospital profile');
              try {
                final hospitalDoc = await FirebaseFirestore.instance
                    .collection('hospital_profiles')
                    .doc(user.uid)
                    .get();
                print('DEBUG: Hospital profile exists: ${hospitalDoc.exists}');

                if (!hospitalDoc.exists) {
                  print('DEBUG: Creating hospital profile with data: {hospitalName: ${_nameController.text.trim()}}');
                  await FirebaseFirestore.instance
                      .collection('hospital_profiles')
                      .doc(user.uid)
                      .set({
                        'hospitalName': _nameController.text.trim(),
                        'licenseNumber': null,
                        'address': null,
                        'phone': null,
                        'location': null,
                        'isVerified': false,
                        'servicesOffered': [],
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                  print('DEBUG: Hospital profile created successfully');
                }
              } on FirebaseException catch (fbError) {
                print('ERROR: Firebase Exception on hospital profile creation');
                print('ERROR: Code: ${fbError.code}, Message: ${fbError.message}');
                rethrow;
              }
            } else if (_selectedRole == AppConstants.roleAdmin) {
              print('DEBUG: Checking admin profile');
              try {
                final adminDoc = await FirebaseFirestore.instance
                    .collection('admin_profiles')
                    .doc(user.uid)
                    .get();
                print('DEBUG: Admin profile exists: ${adminDoc.exists}');

                if (!adminDoc.exists) {
                  print('DEBUG: Creating admin profile');
                  await FirebaseFirestore.instance
                      .collection('admin_profiles')
                      .doc(user.uid)
                      .set({
                        'department': 'General',
                        'permissions': ['read', 'write'],
                        'isSuperAdmin': false,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                  print('DEBUG: Admin profile created successfully');
                }
              } on FirebaseException catch (fbError) {
                print('ERROR: Firebase Exception on admin profile creation');
                print('ERROR: Code: ${fbError.code}, Message: ${fbError.message}');
                rethrow;
              }
            }
          } catch (firestoreError) {
            print('ERROR: Firestore operation failed: $firestoreError');
            print('ERROR: Error type: ${firestoreError.runtimeType}');
            print('ERROR: Full error details: ${firestoreError.toString()}');
            
            // Check if it's a permission error
            if (firestoreError.toString().contains('permission')) {
              print('ERROR: Firestore permission denied - Check security rules');
            } else if (firestoreError.toString().contains('timed out')) {
              print('ERROR: Firestore operation timed out - Network issue');
            }
            
            rethrow;
          }
        }

        // Keep user signed in after successful registration
        // They will be navigated to appropriate home screen by AuthWrapper
        if (mounted) {
          Utils.showSnackBar(
            context,
            isExistingUser
                ? 'New $_selectedRole role added successfully! Redirecting to your account...'
                : 'Account created successfully! Redirecting to your account...',
          );
          // Don't sign out - let AuthWrapper handle navigation
          // Just pop the signup screen to trigger AuthWrapper
          Navigator.pop(context);
        }
      } on FirebaseAuthException catch (e) {
        print('ERROR: Firebase Auth Exception during signup');
        print('ERROR: Code: ${e.code}');
        print('ERROR: Message: ${e.message}');
        print('ERROR: Full error: $e');
        
        if (mounted) {
          String errorMessage;
          switch (e.code) {
            case 'weak-password':
              errorMessage = 'The password provided is too weak.';
              break;
            case 'email-already-in-use':
              errorMessage = 'An account already exists for that email.';
              break;
            case 'invalid-email':
              errorMessage = 'The email address is not valid.';
              break;
            default:
              errorMessage = 'Sign up failed: ${e.message}';
          }

          Utils.showSnackBar(context, errorMessage, isError: true);
        }
      } catch (e) {
        print('=' * 80);
        print('ERROR: Catch-all error in signup');
        print('ERROR: Exception type: ${e.runtimeType}');
        print('ERROR: Exception message: $e');
        if (e is Exception) {
          print('ERROR: Exception string: ${e.toString()}');
        }
        print('=' * 80);
        
        if (mounted) {
          // Provide user-friendly error message
          String errorMessage = 'An unexpected error occurred during sign up.';
          
          final errorStr = e.toString().toLowerCase();
          
          if (errorStr.contains('timed out')) {
            errorMessage = 'Connection timed out. Check your internet and try again.';
          } else if (errorStr.contains('permission')) {
            errorMessage = 'Permission denied. Your account may have been created. Try logging in.';
          } else if (errorStr.contains('firestore')) {
            errorMessage = 'Database error. Please check your internet connection.';
          } else if (errorStr.contains('network')) {
            errorMessage = 'Network error. Please check your internet connection.';
          } else if (e is PlatformException) {
            errorMessage = 'Error: ${(e as dynamic).message}';
          }
          
          Utils.showSnackBar(
            context,
            errorMessage,
            isError: true,
          );
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Sign Up'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Logo
                Icon(
                  Icons.favorite,
                  size: 60,
                  color: Theme.of(context).primaryColor,
                ),

                const SizedBox(height: 20),

                Text(
                  'Create Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.primaryColor,
                  ),
                ),

                const SizedBox(height: 30),

                // Name Field
                CustomTextField(
                  controller: _nameController,
                  hintText: 'Enter your full name',
                  labelText: 'Full Name',
                  prefixIcon: const Icon(Icons.person),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your full name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Email Field
                CustomTextField(
                  controller: _emailController,
                  hintText: 'Enter your email',
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Phone Number Field
                CustomTextField(
                  controller: _phoneController,
                  hintText: 'Enter your mobile number',
                  labelText: 'Mobile Number *',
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

                const SizedBox(height: 16),

                // Role Selection
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    prefixIcon: Icon(Icons.work),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'donor', child: Text('Donor')),
                    DropdownMenuItem(
                      value: 'hospital',
                      child: Text('Hospital'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedRole = value!;
                    });
                  },
                ),

                const SizedBox(height: 16),

                // Blood Type (only for donors)
                if (_selectedRole == AppConstants.roleDonor)
                  DropdownButtonFormField<String>(
                    value: _selectedBloodType,
                    decoration: const InputDecoration(
                      labelText: 'Blood Type',
                      prefixIcon: Icon(Icons.bloodtype),
                      border: OutlineInputBorder(),
                    ),
                    items: AppConstants.bloodTypes.map((bloodType) {
                      return DropdownMenuItem(
                        value: bloodType,
                        child: Text(bloodType),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedBloodType = value!;
                      });
                    },
                  ),

                if (_selectedRole == AppConstants.roleDonor)
                  const SizedBox(height: 16),

                // Password Field
                CustomTextField(
                  controller: _passwordController,
                  hintText: 'Enter your password',
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Confirm Password Field
                CustomTextField(
                  controller: _confirmPasswordController,
                  hintText: 'Confirm your password',
                  labelText: 'Confirm Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // Sign Up Button
                CustomButton(
                  text: 'Sign Up',
                  onPressed: _isLoading ? () {} : _signUp,
                  isLoading: _isLoading,
                ),

                const SizedBox(height: 20),

                // Login Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account?"),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(context, '/login');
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
