import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../models/admin_models.dart';

class AdminHospitalScreen extends StatefulWidget {
  const AdminHospitalScreen({Key? key}) : super(key: key);

  @override
  State<AdminHospitalScreen> createState() => _AdminHospitalScreenState();
}

class _AdminHospitalScreenState extends State<AdminHospitalScreen> {
  final DatabaseService _databaseService = DatabaseService();
  String _searchQuery = '';
  String _sortBy = 'name';

  List<HospitalSummary> _filterAndSortHospitals(
    List<Map<String, dynamic>> hospitals,
  ) {
    return hospitals
        .map((hospital) {
          return HospitalSummary(
            id: hospital['id'],
            name: hospital['hospitalName'] ?? 'Unknown',
            location: hospital['address'] ?? 'Unknown',
            totalRequests: hospital['stats']?['totalRequests'] ?? 0,
            totalDonations: hospital['stats']?['totalDonations'] ?? 0,
            isVerified: hospital['isVerified'] ?? false,
          );
        })
        .where((hospital) {
          // Apply search filter
          return hospital.name.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              hospital.location.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              );
        })
        .toList()
      ..sort((a, b) {
        // Apply sorting
        switch (_sortBy) {
          case 'name':
            return a.name.compareTo(b.name);
          case 'location':
            return a.location.compareTo(b.location);
          case 'requests':
            return b.totalRequests.compareTo(a.totalRequests);
          case 'donations':
            return b.totalDonations.compareTo(a.totalDonations);
          default:
            return a.name.compareTo(b.name);
        }
      });
  }

  void _showHospitalDetailsDialog(HospitalSummary hospital) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(hospital.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: const Icon(Icons.location_on),
                title: const Text('Location'),
                subtitle: Text(hospital.location),
              ),
              ListTile(
                leading: const Icon(Icons.request_page),
                title: const Text('Total Blood Requests'),
                subtitle: Text(hospital.totalRequests.toString()),
              ),
              ListTile(
                leading: const Icon(Icons.volunteer_activism),
                title: const Text('Total Donations Received'),
                subtitle: Text(hospital.totalDonations.toString()),
              ),
              ListTile(
                leading: Icon(
                  hospital.isVerified ? Icons.verified : Icons.warning,
                  color: hospital.isVerified ? Colors.green : Colors.orange,
                ),
                title: const Text('Approval Status'),
                subtitle: Text(
                  hospital.isVerified ? 'Approved' : 'Pending Approval',
                ),
              ),
            ],
          ),
          actions: [
            if (!hospital.isVerified)
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle, color: Colors.white),
                label: const Text('Approve'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  try {
                    await _databaseService.updateUserVerification(
                      hospital.id,
                      'hospital',
                      true,
                    );
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Hospital approved successfully'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error approving hospital: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
            ElevatedButton.icon(
              icon: const Icon(Icons.delete, color: Colors.white),
              label: const Text('Remove'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                // Show confirmation dialog
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Removal'),
                    content: Text(
                      'Are you sure you want to remove ${hospital.name}? This action cannot be undone.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true) {
                  try {
                    await _databaseService.deleteHospital(hospital.id);
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Hospital removed successfully'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error removing hospital: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showPendingApprovalsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.pending_actions, color: AppConstants.primaryColor),
              const SizedBox(width: 8),
              const Text('Pending Approvals'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _databaseService.getAllHospitals(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final hospitals = snapshot.data ?? [];
                final pendingHospitals = hospitals
                    .where((h) => h['isVerified'] == false)
                    .toList();

                if (pendingHospitals.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'No pending approvals',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: pendingHospitals.length,
                  itemBuilder: (context, index) {
                    final hospital = pendingHospitals[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppConstants.primaryColor,
                          child: const Icon(Icons.local_hospital, color: Colors.white),
                        ),
                        title: Text(hospital['hospitalName'] ?? 'Unknown'),
                        subtitle: Text(hospital['address'] ?? 'Unknown'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle, color: Colors.green),
                              tooltip: 'Approve',
                              onPressed: () async {
                                try {
                                  await _databaseService.updateUserVerification(
                                    hospital['id'],
                                    'hospital',
                                    true,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('${hospital['hospitalName']} approved'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Error: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              tooltip: 'Reject',
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Confirm Rejection'),
                                    content: Text(
                                      'Reject ${hospital['hospitalName']}? This will remove them from the system.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                        onPressed: () => Navigator.pop(context, true),
                                        child: const Text('Reject'),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirmed == true) {
                                  try {
                                    await _databaseService.deleteHospital(hospital['id']);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('${hospital['hospitalName']} rejected'),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Error: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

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
              Text(
                'Hospital Management',
                style: AppConstants.headingStyle,
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _databaseService.getAllHospitals(),
                builder: (context, snapshot) {
                  final hospitalCount = snapshot.data?.length ?? 0;
                  return Text(
                    'Total: $hospitalCount hospitals',
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Search bar
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search by name or location',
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

              const SizedBox(height: 16),

              // Sort options
              Row(
                children: [
                  const Text(
                    'Sort by:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  _buildSortChip('Name', 'name'),
                  const SizedBox(width: 8),
                  _buildSortChip('Location', 'location'),
                  const SizedBox(width: 8),
                  _buildSortChip('Requests', 'requests'),
                  const SizedBox(width: 8),
                  _buildSortChip('Donations', 'donations'),
                ],
              ),

              const SizedBox(height: 16),

              // Hospital list
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _databaseService.getAllHospitals(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final hospitals = snapshot.data ?? [];
                    final filteredHospitals = _filterAndSortHospitals(
                      hospitals,
                    );

                    if (filteredHospitals.isEmpty) {
                      return const Center(
                        child: Text(
                          'No hospitals found',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredHospitals.length,
                      itemBuilder: (context, index) {
                        final hospital = filteredHospitals[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 2,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.local_hospital,
                                            color: AppConstants.primaryColor,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              hospital.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          if (hospital.isVerified)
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
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.more_vert),
                                      onPressed: () {
                                        _showHospitalDetailsDialog(hospital);
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      size: 16,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      hospital.location,
                                      style: const TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _buildInfoChip(
                                      label: 'Requests',
                                      value: hospital.totalRequests.toString(),
                                      icon: Icons.request_page,
                                      color: Colors.blue,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildInfoChip(
                                      label: 'Donations',
                                      value: hospital.totalDonations.toString(),
                                      icon: Icons.volunteer_activism,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildInfoChip(
                                      label: 'Success Rate',
                                      value: hospital.totalRequests > 0
                                          ? '${(hospital.totalDonations * 100 ~/ hospital.totalRequests)}%'
                                          : 'N/A',
                                      icon: Icons.check_circle,
                                      color: Colors.orange,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      icon: const Icon(Icons.visibility),
                                      label: const Text('View Details'),
                                      onPressed: () {
                                        _showHospitalDetailsDialog(hospital);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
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
      floatingActionButton: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _databaseService.getAllHospitals(),
        builder: (context, snapshot) {
          final hospitals = snapshot.data ?? [];
          final pendingCount = hospitals
              .where((h) => h['isVerified'] == false)
              .length;

          return FloatingActionButton.extended(
            onPressed: () {
              _showPendingApprovalsDialog();
            },
            backgroundColor: AppConstants.primaryColor,
            icon: Badge(
              label: Text('$pendingCount'),
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.person_add),
            ),
            label: Text('Pending ($pendingCount)'),
          );
        },
      ),
    );
  }

  Widget _buildSortChip(String label, String value) {
    final isSelected = _sortBy == value;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppConstants.primaryColor.withOpacity(0.2),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _sortBy = value;
          });
        }
      },
    );
  }

  Widget _buildInfoChip({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '$label: $value',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
