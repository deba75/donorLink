import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'firebase_options.dart';
import 'core/theme_provider.dart';
import 'features/auth/views/auth_wrapper.dart';
import 'features/auth/views/login_screen.dart';
import 'features/auth/views/sign_up_screen.dart';
import 'features/auth/views/role_selection_screen.dart';
import 'features/auth/views/forgot_password_screen.dart';
import 'features/auth/views/simple_firebase_test_screen.dart';
import 'features/donor/views/donor_home_screen.dart';
import 'features/hospital/views/hospital_home_screen_fixed.dart';
import 'features/admin/views/admin_home_screen.dart';
import 'features/admin/views/admin_setup_screen.dart';
import 'features/debug/firebase_debug_screen.dart';
import 'widgets/error_boundary.dart';
import 'core/theme.dart';
import 'firebase_connection_test.dart';

// ═══════════════════════════════════════════════════════════════════
// THEME SWITCHER:
// To change app theme, go to: lib/core/app_theme.dart
// Set useBloodTheme = true for blood-themed design
// Set useBloodTheme = false to revert to original colors
// ═══════════════════════════════════════════════════════════════════

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Initialize Firebase Analytics
    FirebaseAnalytics.instance;
    debugPrint('Firebase initialized successfully');
  } catch (e) {
    firebaseError = e.toString();
    debugPrint('Firebase initialization error: $e');
  }

  runApp(ProviderScope(child: DonorLinkApp(firebaseError: firebaseError)));
}

class DonorLinkApp extends ConsumerWidget {
  final String? firebaseError;
  
  const DonorLinkApp({Key? key, this.firebaseError}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    // If Firebase failed to initialize, show error screen
    if (firebaseError != null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Firebase Initialization Failed',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    firebaseError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Please check your internet connection and restart the app.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    
    return ErrorBoundary(
      errorMessage: 'App initialization failed. Please restart the app.',
      child: MaterialApp(
        title: 'DonorLink',
        theme: AppTheme.lightTheme.copyWith(
          // Ensure system fonts are used
          textTheme: AppTheme.lightTheme.textTheme.apply(
            fontFamily: null, // Use system default font
          ),
        ),
        darkTheme: AppTheme.darkTheme.copyWith(
          // Ensure system fonts are used
          textTheme: AppTheme.darkTheme.textTheme.apply(
            fontFamily: null, // Use system default font
          ),
        ),
        themeMode: themeMode,
        debugShowCheckedModeBanner: false,
        home: const ErrorBoundary(
          errorMessage: 'Auth wrapper failed to load',
          child: AuthWrapper(),
        ),
        routes: {
          '/login': (context) => const ErrorBoundary(
            errorMessage: 'Login screen failed to load',
            child: LoginScreen(),
          ),
          '/signup': (context) => const ErrorBoundary(
            errorMessage: 'Sign up screen failed to load',
            child: SignUpScreen(),
          ),
          '/forgot-password': (context) => const ErrorBoundary(
            errorMessage: 'Forgot password screen failed to load',
            child: ForgotPasswordScreen(),
          ),
          '/role-selection': (context) => const ErrorBoundary(
            errorMessage: 'Role selection screen failed to load',
            child: RoleSelectionScreen(),
          ),
          '/donor-home': (context) => const ErrorBoundary(
            errorMessage: 'Donor home screen failed to load',
            child: DonorHomeScreen(),
          ), 
          '/hospital-home': (context) => const ErrorBoundary(
            errorMessage: 'Hospital home screen failed to load',
            child: HospitalHomeScreenFixed(),
          ),
          '/admin-home': (context) => const ErrorBoundary(
            errorMessage: 'Admin home screen failed to load',
            child: AdminHomeScreen(),
          ),
          '/admin-setup': (context) => const ErrorBoundary(
            errorMessage: 'Admin setup screen failed to load',
            child: AdminSetupScreen(),
          ),
          '/firebase-test': (context) => const ErrorBoundary(
            errorMessage: 'Firebase test screen failed to load',
            child: SimpleFirebaseTestScreen(),
          ),
          '/firebase-connection-test': (context) => const ErrorBoundary(
            errorMessage: 'Firebase connection test failed to load',
            child: FirebaseConnectionTest(),
          ),
          '/firebase-debug': (context) => const ErrorBoundary(
            errorMessage: 'Firebase debug screen failed to load',
            child: FirebaseDebugScreen(),
          ),
        },
      ),
    );
  }
}
