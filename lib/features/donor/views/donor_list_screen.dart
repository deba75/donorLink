import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../../auth/models/blood_models.dart';
import '../../auth/models/user.dart';
import '../../auth/services/user_profile_service.dart';

class DonorListScreen extends StatefulWidget {
  const DonorListScreen({Key? key}) : super(key: key);

  @override
  State<DonorListScreen> createState() => _DonorListScreenState();
}

class _DonorListScreenState extends State<DonorListScreen> {
  final DatabaseService _databaseService = DatabaseService();
  String _searchQuery = '';
  String _filterBloodType = 'All';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text('Donor Community', style: AppConstants.headingStyle),
              const SizedBox(height: 8),
              const Text(
                'Connect with other donors in your area',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 16),

              // Search and filter bar
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search donors',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: _filterBloodType,
                      decoration: InputDecoration(
                        labelText: 'Blood Type',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMedium,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 16,
                        ),
                      ),
                      items: ['All', ...AppConstants.bloodTypes].map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _filterBloodType = value;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Donor list
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _databaseService.getAllDonors(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Error loading donors: ${snapshot.error}'),
                      );
                    }

                    final donors = snapshot.data ?? [];
                    
                    // Apply filters
                    final filteredDonors = donors.where((donor) {
                      final nameMatches = _searchQuery.isEmpty ||
                          (donor['name'] ?? '')
                              .toLowerCase()
                              .contains(_searchQuery.toLowerCase());
                      
                      final bloodTypeMatches = _filterBloodType == 'All' ||
                          donor['bloodType'] == _filterBloodType;
                      
                      return nameMatches && bloodTypeMatches;
                    }).toList();

                    if (filteredDonors.isEmpty) {
                      return const Center(
                        child: Text(
                          'No donors found',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredDonors.length,
                      itemBuilder: (context, index) {
                        final donor = filteredDonors[index];
                        final location = donor['location'] as Map<String, dynamic>?;
                        String locationStr = 'Location not available';
                        
                        if (location != null && location['address'] != null) {
                          locationStr = location['address'];
                        } else if (location != null && 
                                   location['latitude'] != null && 
                                   location['longitude'] != null) {
                          locationStr = '${location['latitude']}, ${location['longitude']}';
                        }

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 2,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppConstants.primaryColor
                                  .withOpacity(0.2),
                              child: Text(
                                donor['bloodType'] ?? '?',
                                style: TextStyle(
                                  color: AppConstants.primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Text(donor['name'] ?? 'Unknown'),
                                if (donor['isVerified'] == true)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.verified,
                                      color: Colors.green,
                                      size: 16,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.email, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        donor['email'] ?? 'N/A',
                                        style: const TextStyle(fontSize: 12),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.phone, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(
                                      donor['phone'] ?? 'N/A',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        locationStr,
                                        style: const TextStyle(fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            onTap: () {
                              _showDonorDetailsDialog(donor);
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDonorDetailsDialog(Map<String, dynamic> donor) {
    final location = donor['location'] as Map<String, dynamic>?;
    String locationStr = 'Location not available';
    
    if (location != null && location['address'] != null) {
      locationStr = location['address'];
    } else if (location != null && 
               location['latitude'] != null && 
               location['longitude'] != null) {
      locationStr = '${location['latitude']}, ${location['longitude']}';
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Text(donor['name'] ?? 'Unknown'),
              if (donor['isVerified'] == true)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(Icons.verified, color: Colors.green, size: 20),
                ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.bloodtype),
                  title: const Text('Blood Type'),
                  subtitle: Text(donor['bloodType'] ?? 'Unknown'),
                ),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: const Text('Email'),
                  subtitle: Text(donor['email'] ?? 'N/A'),
                ),
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Phone'),
                  subtitle: Text(donor['phone'] ?? 'N/A'),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on),
                  title: const Text('Location'),
                  subtitle: Text(locationStr),
                ),
                if (donor['isAvailable'] != null)
                  ListTile(
                    leading: Icon(
                      donor['isAvailable'] == true 
                          ? Icons.check_circle 
                          : Icons.cancel,
                      color: donor['isAvailable'] == true 
                          ? Colors.green 
                          : Colors.red,
                    ),
                    title: const Text('Availability'),
                    subtitle: Text(
                      donor['isAvailable'] == true 
                          ? 'Available' 
                          : 'Not Available',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            ElevatedButton.icon(
              onPressed: () => _sendBloodRequest(context, donor),
              icon: const Icon(Icons.bloodtype, color: Colors.white),
              label: const Text('Request Blood'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendBloodRequest(BuildContext context, Map<String, dynamic> donor) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to send blood requests'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Close the donor details dialog first
    Navigator.of(context).pop();

    // Capture navigator and messenger before async gap
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => WillPopScope(
        onWillPop: () async => false,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );

    try {
      // Get current user profile
      final userProfile = await UserProfileService.getCurrentUser();
      final donorProfile = await UserProfileService.getDonorProfile(currentUser.uid);
      
      if (userProfile == null || donorProfile == null) {
        navigator.pop(); // Close loading
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Unable to load your profile'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      // Parse donor blood type
      final donorBloodTypeStr = donor['bloodType'] ?? 'Unknown';
      BloodType requestedBloodType;
      try {
        requestedBloodType = BloodType.values.firstWhere(
          (type) => type.toString().split('.').last == donorBloodTypeStr.replaceAll('+', 'Positive').replaceAll('-', 'Negative').toLowerCase(),
          orElse: () => BloodType.oPositive,
        );
      } catch (e) {
        requestedBloodType = BloodType.oPositive;
      }

      // Parse donor location
      final donorLocation = donor['location'] as Map<String, dynamic>?;
      UserGeoPoint locationPoint;
      String addressStr = 'Not specified';
      
      if (donorLocation != null) {
        if (donorLocation['address'] != null) {
          addressStr = donorLocation['address'];
        }
        locationPoint = UserGeoPoint.fromMap(donorLocation);
      } else {
        locationPoint = donorProfile.location;
      }

      // Create blood request with target donor info
      final bloodRequest = BloodRequest(
        id: '',
        hospitalUid: currentUser.uid, // Requester UID
        hospitalName: userProfile.name, // Requester name
        bloodType: requestedBloodType,
        unitsRequired: 1,
        urgencyLevel: 3,
        patientName: userProfile.name,
        contactNumber: donorProfile.phone,
        address: addressStr,
        location: locationPoint,
        requestedAt: DateTime.now(),
        requiredBy: DateTime.now().add(const Duration(days: 7)),
        status: BloodRequestStatus.active,
        notes: 'Blood request to ${donor['name']} (${donor['id']}) - Contact: ${donor['phone'] ?? 'N/A'}',
        targetDonorUid: donor['id'], // Add target donor UID
      );

      // Save to Firebase
      await _databaseService.createBloodRequest(bloodRequest);

      // Close loading
      navigator.pop();

      // Show success message
      messenger.showSnackBar(
        SnackBar(
          content: Text('Blood request sent to ${donor['name']} successfully!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // Close loading
      navigator.pop();

      // Show error message
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
