import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/blood_group_selector.dart';
import '../../auth/models/user.dart';
import '../../auth/services/user_profile_service.dart';
import '../controllers/donor_controller.dart';

class DonorProfileScreen extends ConsumerStatefulWidget {
  const DonorProfileScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DonorProfileScreen> createState() => _DonorProfileScreenState();
}

class _DonorProfileScreenState extends ConsumerState<DonorProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for form fields
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _contactController = TextEditingController();
  String _selectedBloodGroup = 'A+';
  final _addressController = TextEditingController();
  bool _isEditing = false;
  bool _isLoading = true;

  AppUser? _currentUser;
  DonorProfile? _donorProfile;
  Map<String, dynamic> _statistics = {};

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final user = await UserProfileService.getCurrentUser();
      final donorProfile = await UserProfileService.getDonorProfile(
        currentUser.uid,
      );
      final statistics = await ref.read(
        donorStatisticsProvider(currentUser.uid).future,
      );

      if (mounted) {
        setState(() {
          _currentUser = user;
          _donorProfile = donorProfile;
          _statistics = statistics;

          if (user != null) {
            _nameController.text = user.name;
          }
          if (donorProfile != null) {
            _ageController.text = donorProfile.age.toString();
            _contactController.text = donorProfile.phone;
            _selectedBloodGroup = donorProfile.bloodType.displayName;
            _addressController.text = donorProfile.address ?? '';
          }

          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  int _calculateDaysUntilEligible() {
    if (_donorProfile?.lastDonation == null) return 0;
    
    final lastDonation = _donorProfile!.lastDonation!;
    final eligibleDate = lastDonation.add(const Duration(days: 120)); // 120 days = 4 months wait period
    final today = DateTime.now();
    
    if (today.isAfter(eligibleDate)) {
      return 0; // Already eligible
    }
    
    return eligibleDate.difference(today).inDays;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _toggleEdit() {
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      if (_currentUser == null) return;

      try {
        // Convert blood group string to BloodType enum
        final bloodType = _bloodGroupStringToEnum(_selectedBloodGroup);

        // Update donor profile
        await DatabaseService().updateDonorProfile(_currentUser!.uid, {
          'age': int.parse(_ageController.text),
          'phone': _contactController.text,
          'bloodType': bloodType.toString().split('.').last,
          'address': _addressController.text,
        });

        setState(() {
          _isEditing = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Profile updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }

        // Reload user data
        await _loadUserData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update profile: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  BloodType _bloodGroupStringToEnum(String bloodGroup) {
    switch (bloodGroup) {
      case 'A+':
        return BloodType.aPositive;
      case 'A-':
        return BloodType.aNegative;
      case 'B+':
        return BloodType.bPositive;
      case 'B-':
        return BloodType.bNegative;
      case 'AB+':
        return BloodType.abPositive;
      case 'AB-':
        return BloodType.abNegative;
      case 'O+':
        return BloodType.oPositive;
      case 'O-':
        return BloodType.oNegative;
      default:
        return BloodType.oPositive;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _toggleEdit,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Profile Image with name
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: AppConstants.primaryColor,
                      child: Text(
                        _currentUser?.name.substring(0, 1).toUpperCase() ?? 'D',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (_isEditing)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 24),

                // User Name and Email
                Text(
                  _currentUser?.name ?? 'Donor',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currentUser?.email ?? '',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _selectedBloodGroup,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.primaryColor,
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Contact Information Card
                if (!_isEditing) ...[
                  _buildInfoCard(
                    title: 'Contact Information',
                    children: [
                      _buildInfoRow(
                        icon: Icons.phone,
                        label: 'Mobile Number',
                        value: _contactController.text.isNotEmpty 
                            ? _contactController.text 
                            : 'Not provided',
                      ),
                      const Divider(),
                      _buildInfoRow(
                        icon: Icons.email,
                        label: 'Email',
                        value: _currentUser?.email ?? 'N/A',
                      ),
                      const Divider(),
                      _buildInfoRow(
                        icon: Icons.location_on,
                        label: 'Location',
                        value: _addressController.text.isNotEmpty 
                            ? _addressController.text 
                            : 'Not provided',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Donation Status Card
                  _buildInfoCard(
                    title: 'Donation Status',
                    children: [
                      _buildInfoRow(
                        icon: Icons.calendar_month,
                        label: 'Last Donation',
                        value: _donorProfile?.lastDonation != null
                            ? '${_donorProfile!.lastDonation!.day}/${_donorProfile!.lastDonation!.month}/${_donorProfile!.lastDonation!.year}'
                            : 'No donations yet',
                      ),
                      const Divider(),
                      _buildInfoRow(
                        icon: Icons.volunteer_activism,
                        label: 'Total Donations',
                        value: (_statistics['totalDonations'] ?? 0).toString(),
                      ),
                      const Divider(),
                      _buildInfoRow(
                        icon: Icons.access_time,
                        label: 'Days Until Next Donation',
                        value: _calculateDaysUntilEligible() > 0
                            ? '${_calculateDaysUntilEligible()} days'
                            : 'Eligible now!',
                        valueColor: _calculateDaysUntilEligible() == 0 
                            ? Colors.green 
                            : Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Statistics Card
                  _buildInfoCard(
                    title: 'Donation Statistics',
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatistic(
                            value: (_statistics['totalDonations'] ?? 0).toString(),
                            label: 'Donations',
                            icon: Icons.volunteer_activism,
                          ),
                          _buildStatistic(
                            value: (_statistics['livesSaved'] ?? 0).toString(),
                            label: 'Lives Saved',
                            icon: Icons.favorite,
                          ),
                          _buildStatistic(
                            value: '${((_statistics['totalDonations'] ?? 0) * 0.45).toStringAsFixed(1)}L',
                            label: 'Blood Donated',
                            icon: Icons.opacity,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Eligibility Status
                  _buildEligibilityCard(),
                ],

                // Edit Form (only shown when editing)
                if (_isEditing) ...[
                _buildProfileField(
                  label: 'Full Name',
                  controller: _nameController,
                  icon: Icons.person,
                  enabled: _isEditing,
                ),

                const SizedBox(height: 16),

                _buildProfileField(
                  label: 'Age',
                  controller: _ageController,
                  icon: Icons.calendar_today,
                  enabled: _isEditing,
                  keyboardType: TextInputType.number,
                ),

                const SizedBox(height: 16),

                _buildProfileField(
                  label: 'Contact Number',
                  controller: _contactController,
                  icon: Icons.phone,
                  enabled: _isEditing,
                  keyboardType: TextInputType.phone,
                ),

                const SizedBox(height: 16),

                // Blood Group Selector
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Blood Group',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _isEditing
                        ? BloodGroupSelector(
                            selectedBloodGroup: _selectedBloodGroup,
                            onChanged: (value) {
                              setState(() {
                                _selectedBloodGroup = value!;
                              });
                            },
                          )
                        : ListTile(
                            leading: const Icon(Icons.bloodtype),
                            title: Text(_selectedBloodGroup),
                            contentPadding: EdgeInsets.zero,
                          ),
                  ],
                ),

                const SizedBox(height: 16),

                _buildProfileField(
                  label: 'Address',
                  controller: _addressController,
                  icon: Icons.location_on,
                  enabled: _isEditing,
                  maxLines: 3,
                ),

                const SizedBox(height: 32),

                // Save Button (only shown when editing)
                if (_isEditing)
                  CustomButton(text: 'Save Profile', onPressed: _saveProfile),
                ],

                const SizedBox(height: 24),

                // Donation Statistics
                if (!_isEditing) ...[
                  const Divider(),
                  const SizedBox(height: 16),

                  Text(
                    'Donation Statistics',
                    style: AppConstants.subheadingStyle,
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatistic(
                        value: _statistics['totalDonations']?.toString() ?? '0',
                        label: 'Total Donations',
                        icon: Icons.volunteer_activism,
                      ),
                      _buildStatistic(
                        value:
                            _statistics['bloodDonated']?.toString() ??
                            '0 Liter',
                        label: 'Blood Donated',
                        icon: Icons.opacity,
                      ),
                      _buildStatistic(
                        value: _statistics['livesSaved']?.toString() ?? '0',
                        label: 'Lives Saved',
                        icon: Icons.favorite,
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                // Eligibility Status
                if (!_isEditing) ...[
                  const Divider(),
                  const SizedBox(height: 16),

                  _buildEligibilityStatus(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool enabled = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        enabled
            ? CustomTextField(
                hintText: label,
                controller: controller,
                keyboardType: keyboardType,
                prefixIcon: Icon(icon),
              )
            : ListTile(
                leading: Icon(icon),
                title: Text(controller.text),
                contentPadding: EdgeInsets.zero,
              ),
      ],
    );
  }

  Widget _buildStatistic({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppConstants.primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppConstants.primaryColor, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppConstants.primaryColor, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEligibilityCard() {
    final daysRemaining = _calculateDaysUntilEligible();
    final canDonate = daysRemaining == 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      color: canDonate ? Colors.green.shade50 : Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: canDonate ? Colors.green : Colors.orange,
                shape: BoxShape.circle,
              ),
              child: Icon(
                canDonate ? Icons.check_circle : Icons.schedule,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    canDonate ? 'Eligible to Donate!' : 'Not Yet Eligible',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: canDonate ? Colors.green.shade900 : Colors.orange.shade900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    canDonate
                        ? 'You can donate blood now!'
                        : 'Wait $daysRemaining more days before your next donation',
                    style: TextStyle(
                      fontSize: 14,
                      color: canDonate ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEligibilityStatus() {
    final canDonate = _statistics['canDonateAgain'] ?? true;
    final nextEligibleDate = _statistics['nextEligibleDate'] as DateTime?;

    if (canDonate) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          border: Border.all(color: Colors.green),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Eligible to Donate',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'You are eligible to donate blood now!',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final dateStr = nextEligibleDate != null
          ? '${nextEligibleDate.day}/${nextEligibleDate.month}/${nextEligibleDate.year}'
          : 'soon';

      return Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
          border: Border.all(color: Colors.orange),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.schedule, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Not Yet Eligible',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You can donate blood again after $dateStr',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }
}
