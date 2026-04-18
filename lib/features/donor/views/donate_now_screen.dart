import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../core/database_service.dart';
import '../../../widgets/custom_button.dart';
import '../../auth/models/blood_models.dart';
import '../../auth/models/user.dart';
import '../../auth/services/user_profile_service.dart';

class DonateNowScreen extends ConsumerStatefulWidget {
  const DonateNowScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DonateNowScreen> createState() => _DonateNowScreenState();
}

class _DonateNowScreenState extends ConsumerState<DonateNowScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  final _databaseService = DatabaseService();

  HospitalProfile? _selectedHospital;
  DateTime _donationDate = DateTime.now();
  bool _isSubmitting = false;

  List<HospitalProfile> _hospitals = [];
  bool _isLoadingHospitals = true;

  @override
  void initState() {
    super.initState();
    _loadHospitals();
  }

  Future<void> _loadHospitals() async {
    try {
      final hospitalsStream = _databaseService.getAllHospitals();
      final hospitals = await hospitalsStream.first;
      
      if (mounted) {
        setState(() {
          _hospitals = hospitals
              .where((h) => h['isVerified'] == true)
              .map((data) => HospitalProfile(
                    uid: data['id'],
                    hospitalName: data['hospitalName'] ?? '',
                    licenseNumber: data['licenseNumber'] ?? '',
                    phone: data['phone'] ?? '',
                    location: UserGeoPoint(
                      latitude: data['location']?['latitude'] ?? 0.0,
                      longitude: data['location']?['longitude'] ?? 0.0,
                    ),
                    address: data['address'] ?? '',
                    servicesOffered: List<String>.from(data['servicesOffered'] ?? []),
                    isVerified: data['isVerified'] ?? false,
                  ))
              .toList();
          _isLoadingHospitals = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingHospitals = false;
        });
        Utils.showSnackBar(context, 'Error loading hospitals: $e', isError: true);
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _donationDate,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != _donationDate) {
      setState(() {
        _donationDate = picked;
      });
    }
  }

  Future<void> _recordDonation() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedHospital == null) {
      Utils.showSnackBar(context, 'Please select a hospital', isError: true);
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      Utils.showSnackBar(context, 'Please log in to record donation', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Get user data
      final user = await UserProfileService.getCurrentUser();
      final donorProfile = await UserProfileService.getDonorProfile(currentUser.uid);

      if (user == null || donorProfile == null) {
        throw Exception('Unable to load user profile');
      }

      // Check if donor can donate (120 days since last donation)
      if (donorProfile.lastDonation != null) {
        final daysSinceLastDonation = DateTime.now().difference(donorProfile.lastDonation!).inDays;
        if (daysSinceLastDonation < 120) {
          final nextEligibleDate = donorProfile.lastDonation!.add(const Duration(days: 120));
          if (mounted) {
            Utils.showSnackBar(
              context,
              'You can donate again after ${nextEligibleDate.day}/${nextEligibleDate.month}/${nextEligibleDate.year}',
              isError: true,
            );
          }
          setState(() => _isSubmitting = false);
          return;
        }
      }

      // Create donation record
      final donationRecord = DonationRecord(
        id: '',
        donorUid: currentUser.uid,
        donorName: user.name,
        hospitalUid: _selectedHospital!.uid,
        hospitalName: _selectedHospital!.hospitalName,
        bloodType: donorProfile.bloodType,
        donatedAt: _donationDate,
        donationLocation: _selectedHospital!.location,
        status: DonationStatus.completed,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      await _databaseService.createDonationRecord(donationRecord);

      if (mounted) {
        Utils.showSnackBar(context, 'Donation recorded successfully! Thank you for saving lives! 🩸');
        Navigator.pop(context, true); // Return true to indicate success
      }
    } catch (e) {
      if (mounted) {
        Utils.showSnackBar(context, 'Error recording donation: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Donation')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Record Your Blood Donation',
                  style: AppConstants.headingStyle,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Complete this form after you have donated blood',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 32),

                // Hospital Selection
                Text(
                  'Select Hospital *',
                  style: AppConstants.subheadingStyle,
                ),
                const SizedBox(height: 16),
                _buildHospitalSelector(),
                const SizedBox(height: 24),

                // Donation Date
                Text(
                  'Donation Date *',
                  style: AppConstants.subheadingStyle,
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () => _selectDate(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, color: AppConstants.primaryColor),
                        const SizedBox(width: 12),
                        Text(
                          '${_donationDate.day}/${_donationDate.month}/${_donationDate.year}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Additional Notes
                Text(
                  'Additional Notes (Optional)',
                  style: AppConstants.subheadingStyle,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Any additional information about the donation',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 32),

                // Info card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: AppConstants.primaryColor),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You can donate blood once every 120 days (4 months)',
                          style: TextStyle(color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Submit button
                CustomButton(
                  text: 'Record Donation',
                  onPressed: _recordDonation,
                  isLoading: _isSubmitting,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHospitalSelector() {
    if (_isLoadingHospitals) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_hospitals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Text(
            'No verified hospitals available',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: _hospitals.map((hospital) {
          return RadioListTile<String>(
            title: Text(hospital.hospitalName),
            subtitle: Text(hospital.address),
            value: hospital.uid,
            groupValue: _selectedHospital?.uid,
            onChanged: (value) {
              setState(() {
                _selectedHospital = hospital;
              });
            },
            activeColor: AppConstants.primaryColor,
          );
        }).toList(),
      ),
    );
  }
}
