import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:donorlink/core/constants.dart';
import 'package:donorlink/widgets/custom_button.dart';

class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check if this is for existing user role selection
    final Map<String, dynamic>? args = 
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    
    final List<String>? userRoles = args?['userRoles']?.cast<String>();
    final bool isExistingUser = userRoles != null;
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: isExistingUser ? AppBar(
        title: const Text('Select Role'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
      ) : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isExistingUser) ...[
                // Logo for new users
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
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                
                const SizedBox(height: 60),
              ] else ...[
                // Header for existing users
                Icon(
                  Icons.person_pin,
                  size: 80,
                  color: AppConstants.primaryColor,
                ),
                
                const SizedBox(height: 20),
                
                Text(
                  'Choose Your Role',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.primaryColor,
                  ),
                ),
                
                const SizedBox(height: 10),
                
                const Text(
                  'You have multiple roles. Select the one you want to use.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 40),
              ],
              
              if (!isExistingUser) 
                Text(
                  'Select Your Role',
                  style: AppConstants.headingStyle,
                ),
              
              const SizedBox(height: 40),
              
              // Show role cards based on user type
              ...(isExistingUser
                  ? _buildUserRoleCards(context, userRoles)
                  : _buildAllRoleCards(context)),
              
              const Spacer(),
              
              // Back to login button
              CustomButton(
                text: 'Back to Login',
                onPressed: () {
                  Navigator.pop(context);
                },
                backgroundColor: Colors.grey.shade200,
                textColor: Colors.black87,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String description,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusLarge),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppConstants.subheadingStyle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAllRoleCards(BuildContext context) {
    return [
      _buildRoleCard(
        context,
        title: 'Donor',
        icon: Icons.volunteer_activism,
        description: 'Donate blood and save lives',
        onTap: () {
          Navigator.pushReplacementNamed(context, '/signup');
        },
      ),
      const SizedBox(height: 20),
      _buildRoleCard(
        context,
        title: 'Hospital',
        icon: Icons.local_hospital,
        description: 'Manage blood bank and requests',
        onTap: () {
          Navigator.pushReplacementNamed(context, '/signup');
        },
      ),
      const SizedBox(height: 20),
      _buildRoleCard(
        context,
        title: 'Admin',
        icon: Icons.admin_panel_settings,
        description: 'Manage system and users',
        onTap: () {
          Navigator.pushReplacementNamed(context, '/signup');
        },
      ),
    ];
  }

  List<Widget> _buildUserRoleCards(BuildContext context, List<String> userRoles) {
    List<Widget> widgets = [];
    
    for (int i = 0; i < userRoles.length; i++) {
      final role = userRoles[i];
      
      if (i > 0) {
        widgets.add(const SizedBox(height: 20));
      }
      
      switch (role) {
        case 'donor':
          widgets.add(_buildRoleCard(
            context,
            title: 'Donor',
            icon: Icons.volunteer_activism,
            description: 'Donate blood and save lives',
            onTap: () {
              Navigator.pushReplacementNamed(context, '/donor-home');
            },
          ));
          break;
        case 'hospital':
          widgets.add(_buildRoleCard(
            context,
            title: 'Hospital',
            icon: Icons.local_hospital,
            description: 'Manage blood bank and requests',
            onTap: () {
              Navigator.pushReplacementNamed(context, '/hospital-home');
            },
          ));
          break;
        case 'admin':
          widgets.add(_buildRoleCard(
            context,
            title: 'Admin',
            icon: Icons.admin_panel_settings,
            description: 'Manage system and users',
            onTap: () {
              Navigator.pushReplacementNamed(context, '/admin-home');
            },
          ));
          break;
      }
    }
    
    return widgets;
  }
}