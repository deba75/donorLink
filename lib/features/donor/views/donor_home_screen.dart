import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../features/donor/views/donation_history_screen.dart';
import '../../../features/donor/views/book_donation_screen.dart';
import '../../../features/donor/views/donate_now_screen.dart';
import '../../../features/donor/views/donor_list_screen.dart';
import '../../../features/donor/views/donor_profile_screen.dart';
import '../../../features/donor/views/blood_requests_screen.dart';
import '../../../features/donor/views/donor_settings_screen.dart';
import '../../../features/campaigns/views/campaign_list_screen.dart';
import '../../auth/services/user_profile_service.dart';
import '../../auth/models/user.dart';
import '../../auth/models/blood_models.dart';
import '../controllers/donor_controller.dart';

class DonorHomeScreen extends ConsumerStatefulWidget {
  const DonorHomeScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DonorHomeScreen> createState() => _DonorHomeScreenState();
}

class _DonorHomeScreenState extends ConsumerState<DonorHomeScreen> {
  int _selectedIndex = 0;

  List<Widget> get _pages => [
    DonorDashboard(
      onTabChanged: (index) {
        setState(() {
          _selectedIndex = index;
        });
      },
    ),
    const DonationHistoryScreen(),
    const BookDonationScreen(),
    const DonorListScreen(),
    const DonorProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DonorLink'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DonorSettingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // Simple logout - navigate to login
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppConstants.primaryColor,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            label: 'Donate',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Donors',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class DonorDashboard extends ConsumerStatefulWidget {
  final Function(int) onTabChanged;

  const DonorDashboard({Key? key, required this.onTabChanged})
    : super(key: key);

  @override
  ConsumerState<DonorDashboard> createState() => _DonorDashboardState();
}

class _DonorDashboardState extends ConsumerState<DonorDashboard> {
  AppUser? _currentUser;
  DonorProfile? _donorProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = await UserProfileService.getCurrentUser();
      DonorProfile? donorProfile;

      if (user != null) {
        donorProfile = await UserProfileService.getDonorProfile(user.uid);
      }

      setState(() {
        _currentUser = user;
        _donorProfile = donorProfile;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Use real user data or fallback to defaults
    final userName = _currentUser?.name ?? "User";
    final bloodType = _donorProfile?.bloodType.displayName ?? "Unknown";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting and profile info
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMedium,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person,
                    size: 36,
                    color: AppConstants.primaryColor,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $userName',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Blood Type: $bloodType',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.white),
                  onPressed: () {
                    Navigator.pushNamed(context, '/donor/profile');
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Quick actions
          Text('Quick Actions', style: AppConstants.subheadingStyle),

          const SizedBox(height: 16),

          // Donate now button
          CustomButton(
            text: 'Donate Blood Now',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DonateNowScreen(),
                ),
              );
            },
            height: 60,
          ),

          const SizedBox(height: 12),

          // Row of quick action buttons
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  icon: Icons.calendar_today,
                  label: 'Book Appointment',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BookDonationScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  icon: Icons.search,
                  label: 'Find Donors',
                  onTap: () {
                    widget.onTabChanged(3); // Switch to donors tab
                  },
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 12),
          
          Row(
            children: [
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  icon: Icons.history,
                  label: 'View History',
                  onTap: () {
                    widget.onTabChanged(1); // Switch to history tab
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildQuickActionButton(
                  context,
                  icon: Icons.campaign,
                  label: 'Campaigns',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CampaignListScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Upcoming Appointment Section
          Text(
            'Upcoming Appointment',
            style: AppConstants.subheadingStyle,
          ),

          const SizedBox(height: 16),

          // Upcoming appointments - show real data or empty state
          _buildUpcomingAppointments(),

          const SizedBox(height: 24),

          // Incoming Blood Requests Section
          Text(
            'Incoming Requests',
            style: AppConstants.subheadingStyle,
          ),

          const SizedBox(height: 16),

          // Incoming blood requests
          _buildIncomingRequestsSection(),

          const SizedBox(height: 24),

          // Blood Requests Section
          Text(
            'Your Blood Requests',
            style: AppConstants.subheadingStyle,
          ),

          const SizedBox(height: 16),

          // Blood requests - show real data or empty state
          _buildBloodRequestsSection(),

          const SizedBox(height: 24),

          // Latest News/Tips Section
          Text(
            'Blood Donation Tips',
            style: AppConstants.subheadingStyle,
          ),

          const SizedBox(height: 16),

          // List of tips
          _buildTipCard(
            icon: Icons.restaurant,
            title: 'Eat a healthy meal',
            description:
                'Eat a nutritious meal before donating blood to avoid dizziness.',
          ),

          const SizedBox(height: 12),

          _buildTipCard(
            icon: Icons.water_drop,
            title: 'Stay hydrated',
            description: 'Drink plenty of water before and after donation.',
          ),

          const SizedBox(height: 12),

          _buildTipCard(
            icon: Icons.fitness_center,
            title: 'Avoid heavy exercise',
            description:
                'Avoid strenuous physical activity for 24 hours after donating.',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppConstants.primaryColor, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppConstants.primaryColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingAppointments() {
    // Fetch upcoming donations for the current user
    final currentUser = _currentUser;
    if (currentUser == null) {
      return _buildEmptyAppointments();
    }

    // Use the provider to watch the stream properly
    final upcomingDonationsAsync = ref.watch(upcomingDonationsProvider(currentUser.uid));

    return upcomingDonationsAsync.when(
      data: (appointments) {
        if (appointments.isEmpty) {
          return _buildEmptyAppointments();
        }

        // Show the next upcoming appointment
        final nextAppointment = appointments.first;
        final hospitalName = nextAppointment.hospitalName ?? 'Unknown Hospital';
        final date = nextAppointment.donatedAt;
        final dateStr = '${date.day}/${date.month}/${date.year}';
        final timeStr =
            '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

        return Container(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(
              AppConstants.borderRadiusMedium,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.bloodtype,
                      color: AppConstants.primaryColor,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hospitalName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$dateStr at $timeStr',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (appointments.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  '+${appointments.length - 1} more appointment${appointments.length > 2 ? 's' : ''}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        widget.onTabChanged(1); // Switch to history tab
                      },
                      child: const Text('View All'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BookDonationScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Book New'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.paddingLarge),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => Container(
        padding: const EdgeInsets.all(AppConstants.paddingLarge),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(
            AppConstants.borderRadiusMedium,
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
            const SizedBox(height: 12),
            Text(
              'Error loading appointments',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyAppointments() {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Column(
        children: [
          Icon(
            Icons.calendar_month_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No Upcoming Appointments',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Schedule your next donation appointment',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Navigate to booking screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BookDonationScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Schedule Appointment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBloodRequestsSection() {
    final currentUser = _currentUser;
    if (currentUser == null) {
      return _buildEmptyBloodRequests();
    }

    return StreamBuilder<List<BloodRequest>>(
      stream: DatabaseService().getSentBloodRequests(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.paddingLarge),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(AppConstants.paddingLarge),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMedium,
              ),
            ),
            child: Center(
              child: Text(
                'Error loading requests: ${snapshot.error}',
                style: TextStyle(color: Colors.red.shade700),
              ),
            ),
          );
        }

        final requests = snapshot.data ?? [];

        if (requests.isEmpty) {
          return _buildEmptyBloodRequests();
        }

        // Show only the most recent request
        final recentRequest = requests.first;
        
        return Container(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(
              AppConstants.borderRadiusMedium,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRequestCard(recentRequest),
              if (requests.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  '+${requests.length - 1} more request${requests.length > 2 ? 's' : ''}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BloodRequestsScreen(),
                      ),
                    );
                  },
                  child: const Text('View All Requests'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestCard(BloodRequest request) {
    // Extract target donor name from notes
    String targetDonor = 'Unknown';
    if (request.notes != null && request.notes!.contains('Blood request to')) {
      final match = RegExp(r'Blood request to ([^\(]+)').firstMatch(request.notes!);
      if (match != null) {
        targetDonor = match.group(1)?.trim() ?? 'Unknown';
      }
    }

    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (request.responseStatus) {
      case 'accepted':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        statusText = 'Accepted';
        break;
      case 'declined':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        statusText = 'Declined';
        break;
      default:
        statusColor = Colors.orange;
        statusIcon = Icons.schedule;
        statusText = 'Pending';
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(statusIcon, color: statusColor, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Request to $targetDonor',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    request.bloodType.displayName,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              if (request.responseMessage != null) ...[
                const SizedBox(height: 4),
                Text(
                  request.responseMessage!,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        Text(
          _formatDate(request.requestedAt),
          style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return '${date.day}/${date.month}';
    }
  }

  Widget _buildEmptyBloodRequests() {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLarge),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: Column(
        children: [
          Icon(
            Icons.bloodtype_outlined,
            size: 48,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No Blood Requests',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You haven\'t sent any blood requests yet',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onTabChanged(3); // Switch to donors tab
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Find Donors'),
            ),
          ),
        ],
      ),
    );
  }

  // Incoming blood requests section
  Widget _buildIncomingRequestsSection() {
    final currentUser = _currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    final requestsAsync = ref.watch(receivedBloodRequestsProvider(currentUser.uid));

    return requestsAsync.when(
      data: (requests) {
        // Filter only pending requests
        final pendingRequests = requests.where((r) => r.responseStatus == 'pending').toList();

        if (pendingRequests.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(AppConstants.paddingMedium),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMedium,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline,
                  color: Colors.grey.shade400,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No pending requests',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Show only the most recent pending request
        final recentRequest = pendingRequests.first;
        
        return Container(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(
              AppConstants.borderRadiusMedium,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIncomingRequestCard(recentRequest),
              if (pendingRequests.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  '+${pendingRequests.length - 1} more pending request${pendingRequests.length > 2 ? 's' : ''}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ],
          ),
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppConstants.paddingLarge),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }

  Widget _buildIncomingRequestCard(BloodRequest request) {
    // Extract requester name from hospitalName
    String requesterName = request.hospitalName.isNotEmpty 
        ? request.hospitalName 
        : 'Unknown Donor';

    return Card(
      elevation: 2,
      color: Colors.orange.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        side: BorderSide(color: Colors.orange.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.bloodtype,
                    color: Colors.orange.shade700,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        requesterName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppConstants.primaryColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Needs ${request.bloodType.displayName}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.phone,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          request.contactNumber.isNotEmpty 
                              ? request.contactNumber 
                              : 'No contact provided',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Requested ${_formatDate(request.requestedAt)}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleRequestResponse(
                      request,
                      'declined',
                    ),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Decline'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleRequestResponse(
                      request,
                      'accepted',
                    ),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleRequestResponse(
    BloodRequest request,
    String responseStatus,
  ) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          responseStatus == 'accepted' 
              ? 'Accept Blood Request' 
              : 'Decline Blood Request',
        ),
        content: Text(
          responseStatus == 'accepted'
              ? 'Are you sure you want to accept this blood request? The requester will be notified.'
              : 'Are you sure you want to decline this request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: responseStatus == 'accepted' 
                  ? Colors.green 
                  : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(responseStatus == 'accepted' ? 'Accept' : 'Decline'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );

    try {
      // Update the blood request response
      await DatabaseService().updateBloodRequestResponse(
        requestId: request.id,
        responseStatus: responseStatus,
        responseMessage: responseStatus == 'accepted'
            ? 'I\'m available to donate blood. Please contact me.'
            : 'Sorry, I\'m unable to donate at this time.',
      );

      // If accepted, create a scheduled donation record
      if (responseStatus == 'accepted' && _currentUser != null && _donorProfile != null) {
        final donationRecord = DonationRecord(
          id: '',
          donorUid: _currentUser!.uid,
          donorName: _currentUser!.name,
          hospitalUid: request.hospitalUid,
          hospitalName: request.hospitalName,
          requestId: request.id,
          bloodType: _donorProfile!.bloodType,
          donatedAt: request.requiredBy ?? DateTime.now().add(const Duration(days: 3)),
          donationLocation: request.location,
          status: DonationStatus.scheduled,
          notes: 'Scheduled donation for ${request.hospitalName}',
        );

        await DatabaseService().createDonationRecord(donationRecord);
      }

      // Close loading
      navigator.pop();

      // Show success message
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(
            responseStatus == 'accepted'
                ? 'Request accepted! Donation scheduled successfully.'
                : 'Request declined.',
          ),
          backgroundColor: responseStatus == 'accepted' 
              ? Colors.green 
              : Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      // Close loading
      navigator.pop();

      // Show error message
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}
