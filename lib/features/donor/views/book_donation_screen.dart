import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants.dart';
import '../../../core/utils.dart';
import '../../../widgets/custom_button.dart';
import '../../auth/models/user.dart';
import '../../auth/services/user_profile_service.dart';
import '../controllers/donor_controller.dart';

class BookDonationScreen extends ConsumerStatefulWidget {
  const BookDonationScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<BookDonationScreen> createState() => _BookDonationScreenState();
}

class _BookDonationScreenState extends ConsumerState<BookDonationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Selected hospital
  HospitalProfile? _selectedHospital;
  // Selected date and time
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  // Any notes or health information
  final _notesController = TextEditingController();
  // Loading state
  bool _isBooking = false;
  
  // Cache hospitals list to prevent unnecessary rebuilds
  List<HospitalProfile>? _cachedHospitals;
  bool _isLoadingHospitals = true;
  String? _hospitalsError;

  @override
  void initState() {
    super.initState();
    // Load hospitals once on init
    Future.microtask(() {
      ref.read(allHospitalsProvider).whenData((hospitals) {
        if (mounted) {
          setState(() {
            _cachedHospitals = hospitals;
            _isLoadingHospitals = false;
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _bookDonation() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedHospital == null) {
        Utils.showSnackBar(context, 'Please select a hospital', isError: true);
        return;
      }

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        Utils.showSnackBar(
          context,
          'Please log in to book a donation',
          isError: true,
        );
        return;
      }

      // Set loading state
      setState(() {
        _isBooking = true;
      });

      // Get user data
      final user = await UserProfileService.getCurrentUser();
      final donorProfile = await UserProfileService.getDonorProfile(
        currentUser.uid,
      );

      if (user == null || donorProfile == null) {
        if (mounted) {
          setState(() {
            _isBooking = false;
          });
          Utils.showSnackBar(
            context,
            'Unable to load user profile',
            isError: true,
          );
        }
        return;
      }

      // Combine date and time
      final scheduledDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      // Schedule the donation
      final controller = ref.read(donorControllerProvider.notifier);
      final donationId = await controller.scheduleDonation(
        donorUid: currentUser.uid,
        donorName: user.name,
        bloodType: donorProfile.bloodType,
        hospitalUid: _selectedHospital!.uid,
        hospitalName: _selectedHospital!.hospitalName,
        scheduledDate: scheduledDateTime,
        location: _selectedHospital!.location,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      if (mounted) {
        setState(() {
          _isBooking = false;
        });

        if (donationId != null) {
          Utils.showSnackBar(
            context,
            'Donation appointment booked successfully!',
          );
          Navigator.pop(context);
        } else {
          Utils.showSnackBar(
            context,
            'Failed to book appointment. Please try again.',
            isError: true,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Donation')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppConstants.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Schedule a Blood Donation',
                  style: AppConstants.headingStyle,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Select your preferred hospital, date and time for donation',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),

                const SizedBox(height: 32),

                // Hospital Selection
                Text(
                  'Select Hospital',
                  style: AppConstants.subheadingStyle,
                ),

                const SizedBox(height: 16),

                _buildHospitalSelector(),

                const SizedBox(height: 24),

                // Date and Time Selection
                Text(
                  'Select Date & Time',
                  style: AppConstants.subheadingStyle,
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(child: _buildDatePicker(context)),
                    const SizedBox(width: 16),
                    Expanded(child: _buildTimePicker(context)),
                  ],
                ),

                const SizedBox(height: 24),

                // Additional Notes
                Text(
                  'Additional Notes',
                  style: AppConstants.subheadingStyle,
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Any health conditions or information you want to share with the hospital',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 40),

                // Book button
                CustomButton(
                  text: 'Book Donation Appointment',
                  onPressed: _bookDonation,
                  isLoading: _isBooking,
                ),

                const SizedBox(height: 16),

                // Cancellation policy
                const Text(
                  'Cancellation Policy: You can cancel or reschedule your appointment up to 24 hours before the scheduled time without any penalty.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHospitalSelector() {
    // Use cached data instead of watching the stream on every build
    if (_isLoadingHospitals) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hospitalsError != null) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.red.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Error loading hospitals: $_hospitalsError',
          style: const TextStyle(color: Colors.red),
        ),
      );
    }

    final hospitals = _cachedHospitals ?? [];

    if (hospitals.isEmpty) {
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
        children: hospitals.map((hospital) {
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

  Widget _buildDatePicker(BuildContext context) {
    return InkWell(
      onTap: () => _selectDate(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            Text(
              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePicker(BuildContext context) {
    return InkWell(
      onTap: () => _selectTime(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, size: 16, color: Colors.grey),
            const SizedBox(width: 8),
            Text(
              '${_selectedTime.hour}:${_selectedTime.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
