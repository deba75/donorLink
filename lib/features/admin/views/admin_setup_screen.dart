import 'package:flutter/material.dart';
import '../setup_admin.dart';

/// Admin Setup Screen
/// Used to create the admin account in Firebase
class AdminSetupScreen extends StatefulWidget {
  const AdminSetupScreen({Key? key}) : super(key: key);

  @override
  State<AdminSetupScreen> createState() => _AdminSetupScreenState();
}

class _AdminSetupScreenState extends State<AdminSetupScreen> {
  bool _isLoading = false;
  String _message = '';
  bool _isSuccess = false;

  Future<void> _setupAdmin() async {
    setState(() {
      _isLoading = true;
      _message = 'Setting up admin account...';
    });

    try {
      await setupAdminAccount();
      setState(() {
        _isSuccess = true;
        _message =
            'Admin account setup completed!\n\nEmail: $ADMIN_EMAIL\nPassword: $ADMIN_PASSWORD';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _message = 'Setup failed: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _verifyAdmin() async {
    setState(() {
      _isLoading = true;
      _message = 'Verifying admin account...';
    });

    try {
      final exists = await verifyAdminAccount();
      setState(() {
        _isSuccess = exists;
        _message = exists
            ? 'Admin account verified successfully!\n\nEmail: $ADMIN_EMAIL\nPassword: $ADMIN_PASSWORD'
            : 'Admin account not found or not properly configured.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _message = 'Verification failed: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Account Setup'),
        backgroundColor: Colors.red[700],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.admin_panel_settings,
                size: 80,
                color: Colors.red[700],
              ),
              const SizedBox(height: 24),
              const Text(
                'Admin Account Setup',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'This screen helps you set up the admin account for DonorLink.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 32),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Admin Credentials',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Email', ADMIN_EMAIL),
                      const SizedBox(height: 8),
                      _buildInfoRow('Password', ADMIN_PASSWORD),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _setupAdmin,
                icon: const Icon(Icons.add_circle),
                label: const Text('Create Admin Account'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.red[700],
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _verifyAdmin,
                icon: const Icon(Icons.verified_user),
                label: const Text('Verify Admin Account'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 32),
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_message.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isSuccess ? Colors.green[50] : Colors.red[50],
                    border: Border.all(
                      color: _isSuccess ? Colors.green : Colors.red,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _isSuccess ? Icons.check_circle : Icons.error,
                        color: _isSuccess ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _message,
                          style: TextStyle(
                            color: _isSuccess
                                ? Colors.green[900]
                                : Colors.red[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              const Text(
                'Manual Setup via Firebase Console:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                '1. Go to Firebase Console\n'
                '2. Navigate to Authentication > Users\n'
                '3. Click "Add user"\n'
                '4. Enter email: admin@gmail.com\n'
                '5. Enter password: admin123\n'
                '6. Click "Add user"',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
