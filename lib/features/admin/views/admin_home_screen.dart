import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../models/admin_models.dart';
import 'admin_blood_request_screen.dart';
import 'admin_donor_screen.dart';
import 'admin_hospital_screen.dart';
import 'admin_campaign_screen.dart';
import 'admin_settings_screen.dart';
import 'activity_details_screen.dart';
import 'monthly_donations_report_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({Key? key}) : super(key: key);

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  String? _bloodTypeFilter;

  final List<Widget> _screens = [
    const AdminDashboardContent(),
    const AdminDonorScreen(),
    const AdminHospitalScreen(),
    const AdminBloodRequestScreen(),
    const AdminCampaignScreen(),
  ];

  void _navigateToDonorsWithFilter(String bloodType) {
    setState(() {
      _selectedIndex = 1; // Navigate to Donors tab
      _bloodTypeFilter = bloodType;
    });
  }
  
  void _handleStatCardTap(int index) {
    setState(() {
      // 0: Total Donors -> Donors tab
      // 1: Total Hospitals -> Hospitals tab
      // 2: Active Requests -> Requests tab
      // 3: Monthly Donations -> Show monthly report
      // 4: Active Campaigns -> Campaigns tab
      switch (index) {
        case 0:
          _selectedIndex = 1; // Donors
          break;
        case 1:
          _selectedIndex = 2; // Hospitals
          break;
        case 2:
          _selectedIndex = 3; // Requests
          break;
        case 3:
          // Show monthly donations report
          _showMonthlyDonationsReport();
          break;
        case 4:
          _selectedIndex = 4; // Campaigns
          break;
      }
    });
  }
  
  void _showMonthlyDonationsReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MonthlyDonationsReportScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget currentScreen = _screens[_selectedIndex];
    
    // Pass callback and filter to dashboard
    if (_selectedIndex == 0) {
      currentScreen = AdminDashboardContent(
        onBloodTypeCardTap: _navigateToDonorsWithFilter,
        onStatCardTap: _handleStatCardTap,
      );
    } else if (_selectedIndex == 1 && _bloodTypeFilter != null) {
      currentScreen = AdminDonorScreen(
        initialBloodTypeFilter: _bloodTypeFilter,
      );
      // Reset filter after passing it
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _bloodTypeFilter = null;
          });
        }
      });
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              // Navigate to notifications
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminSettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: AppConstants.primaryColor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person,
                      color: AppConstants.primaryColor,
                      size: 30,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Admin User',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  Text(
                    'admin@donorlink.com',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            _buildDrawerItem(
              icon: Icons.dashboard,
              title: 'Dashboard',
              index: 0,
            ),
            _buildDrawerItem(icon: Icons.people, title: 'Donors', index: 1),
            _buildDrawerItem(
              icon: Icons.local_hospital,
              title: 'Hospitals',
              index: 2,
            ),
            _buildDrawerItem(
              icon: Icons.bloodtype,
              title: 'Blood Requests',
              index: 3,
            ),
            _buildDrawerItem(
              icon: Icons.campaign,
              title: 'Campaigns',
              index: 4,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context); // Close drawer first
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminSettingsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                // Logout logic
                Navigator.of(context).pushReplacementNamed('/login');
              },
            ),
          ],
        ),
      ),
      body: currentScreen,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: AppConstants.primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Donors'),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_hospital),
            label: 'Hospitals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bloodtype),
            label: 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.campaign),
            label: 'Campaigns',
          ),
        ],
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required int index,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: _selectedIndex == index
            ? AppConstants.primaryColor
            : Colors.grey,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: _selectedIndex == index
              ? AppConstants.primaryColor
              : Colors.black,
        ),
      ),
      selected: _selectedIndex == index,
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        Navigator.pop(context);
      },
    );
  }
}

class AdminDashboardContent extends StatelessWidget {
  final Function(String)? onBloodTypeCardTap;
  final Function(int)? onStatCardTap;
  
  const AdminDashboardContent({
    Key? key, 
    this.onBloodTypeCardTap,
    this.onStatCardTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final databaseService = DatabaseService();

    return StreamBuilder<Map<String, dynamic>>(
      stream: databaseService.getAdminDashboardStatsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading dashboard: ${snapshot.error}'),
          );
        }

        final stats = snapshot.data ?? {};
        final totalDonors = stats['totalDonors'] ?? 0;
        final totalHospitals = stats['totalHospitals'] ?? 0;
        final activeRequests = stats['activeRequests'] ?? 0;
        final monthlyDonations = stats['monthlyDonations'] ?? 0;
        final activeCampaigns = stats['activeCampaigns'] ?? 0;
        final bloodInventory =
            stats['bloodInventory'] as Map<String, dynamic>? ?? {};

        final dashboardStats = [
          DashboardStat(
            title: 'Total Donors',
            value: totalDonors,
            icon: Icons.people,
            color: Colors.blue,
          ),
          DashboardStat(
            title: 'Total Hospitals',
            value: totalHospitals,
            icon: Icons.local_hospital,
            color: Colors.green,
          ),
          DashboardStat(
            title: 'Active Requests',
            value: activeRequests,
            icon: Icons.bloodtype,
            color: Colors.red,
          ),
          DashboardStat(
            title: 'Monthly Donations',
            value: monthlyDonations,
            icon: Icons.volunteer_activism,
            color: Colors.orange,
          ),
          DashboardStat(
            title: 'Active Campaigns',
            value: activeCampaigns,
            icon: Icons.campaign,
            color: Colors.purple,
          ),
        ];

        final bloodInventorySummary = AppConstants.bloodTypes.map((type) {
          return BloodInventorySummary(
            bloodType: type,
            units: bloodInventory[type] ?? 0,
          );
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stats grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.5,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: dashboardStats.length,
                itemBuilder: (context, index) {
                  final stat = dashboardStats[index];
                  return _buildStatCard(
                    stat,
                    onTap: onStatCardTap != null ? () => onStatCardTap!(index) : null,
                  );
                },
              ),

              const SizedBox(height: 24),

              // Blood inventory section
              Text(
                'Blood Inventory Overview',
                style: AppConstants.sectionHeadingStyle,
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1.0,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: bloodInventorySummary.length,
                itemBuilder: (context, index) {
                  final inventory = bloodInventorySummary[index];
                  return _buildBloodTypeCard(
                    inventory,
                    onTap: onBloodTypeCardTap,
                  );
                },
              ),

              const SizedBox(height: 24),

              // Recent activities section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Activities',
                    style: AppConstants.sectionHeadingStyle,
                  ),
                  TextButton(
                    onPressed: () {
                      // View all activities
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: databaseService.getRecentActivities(limit: 5),
                builder: (context, activitySnapshot) {
                  if (activitySnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!activitySnapshot.hasData ||
                      activitySnapshot.data!.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'No recent activities',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    );
                  }

                  final activities = activitySnapshot.data!;
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activities.length,
                    itemBuilder: (context, index) {
                      final activity = activities[index];
                      final donatedAt =
                          (activity['donatedAt'] as Timestamp?)?.toDate() ??
                          DateTime.now();
                      final timeAgo = _getTimeAgo(donatedAt);

                      final recentActivity = RecentActivity(
                        type: ActivityType.donation,
                        message: 'Blood donation completed',
                        time: timeAgo,
                      );
                      return _buildActivityItem(context, recentActivity, activity);
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildStatCard(DashboardStat stat, {VoidCallback? onTap}) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: stat.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(stat.icon, color: stat.color, size: 24),
                ),
                const Spacer(),
                const Icon(Icons.arrow_upward, color: Colors.green, size: 16),
                const Text(
                  '8%',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              stat.value.toString(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(stat.title, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildBloodTypeCard(
    BloodInventorySummary inventory, {
    Function(String)? onTap,
  }) {
    final double percentage = inventory.units / 100;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
      ),
      child: InkWell(
        onTap: onTap != null ? () => onTap(inventory.bloodType) : null,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMedium),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                inventory.bloodType,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppConstants.primaryColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${inventory.units} units',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 4,
                child: LinearProgressIndicator(
                  value: percentage,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    inventory.units < 10
                        ? Colors.red
                        : inventory.units < 30
                        ? Colors.orange
                        : Colors.green,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(BuildContext context, RecentActivity activity, [Map<String, dynamic>? activityData]) {
    IconData activityIcon;
    Color iconColor;

    switch (activity.type) {
      case ActivityType.newDonor:
        activityIcon = Icons.person_add;
        iconColor = Colors.blue;
        break;
      case ActivityType.bloodRequest:
        activityIcon = Icons.local_hospital;
        iconColor = Colors.red;
        break;
      case ActivityType.donation:
        activityIcon = Icons.volunteer_activism;
        iconColor = Colors.green;
        break;
      case ActivityType.campaign:
        activityIcon = Icons.campaign;
        iconColor = Colors.orange;
        break;
      default:
        activityIcon = Icons.info;
        iconColor = Colors.grey;
    }

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(activityIcon, color: iconColor),
      ),
      title: Text(activity.message),
      subtitle: Text(activity.time),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        if (activityData != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ActivityDetailsScreen(activity: activityData),
            ),
          );
        }
      },
    );
  }
}
