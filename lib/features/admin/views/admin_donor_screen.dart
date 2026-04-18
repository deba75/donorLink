import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../models/admin_models.dart';

class AdminDonorScreen extends StatefulWidget {
  final String? initialBloodTypeFilter;
  
  const AdminDonorScreen({Key? key, this.initialBloodTypeFilter}) : super(key: key);

  @override
  State<AdminDonorScreen> createState() => _AdminDonorScreenState();
}

class _AdminDonorScreenState extends State<AdminDonorScreen> {
  final DatabaseService _databaseService = DatabaseService();
  String _searchQuery = '';
  String _sortBy = 'name';
  late String _filterBloodType;
  
  @override
  void initState() {
    super.initState();
    _filterBloodType = widget.initialBloodTypeFilter ?? 'All';
  }
  
  @override
  void didUpdateWidget(AdminDonorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialBloodTypeFilter != null && 
        widget.initialBloodTypeFilter != oldWidget.initialBloodTypeFilter) {
      setState(() {
        _filterBloodType = widget.initialBloodTypeFilter!;
      });
    }
  }

  List<DonorSummary> _filterAndSortDonors(List<Map<String, dynamic>> donors) {
    final donorSummaries =
        donors
            .map((donor) {
              final stats = donor['stats'] as Map<String, dynamic>? ?? {};
              final location = donor['location'] as Map<String, dynamic>?;
              String locationStr = 'N/A';
              if (location != null && location['address'] != null) {
                locationStr = location['address'];
              } else if (location != null && location['latitude'] != null && location['longitude'] != null) {
                locationStr = '${location['latitude']}, ${location['longitude']}';
              }
              
              return DonorSummary(
                id: donor['id'],
                name: donor['name'] ?? 'Unknown',
                bloodType: donor['bloodType'] ?? 'Unknown',
                donations: stats['totalDonations'] ?? 0,
                lastDonation: donor['lastDonation'] != null
                    ? _formatDate(donor['lastDonation'].toDate())
                    : 'Never',
                isVerified: donor['isVerified'] ?? false,
                phone: donor['phone'] ?? 'N/A',
                email: donor['email'] ?? 'N/A',
                location: locationStr,
              );
            })
            .where((donor) {
              // Apply search filter
              final nameMatches = donor.name.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              );

              // Apply blood type filter
              final bloodTypeMatches =
                  _filterBloodType == 'All' ||
                  donor.bloodType == _filterBloodType;

              return nameMatches && bloodTypeMatches;
            })
            .toList()
          ..sort((a, b) {
            // Apply sorting
            switch (_sortBy) {
              case 'name':
                return a.name.compareTo(b.name);
              case 'bloodType':
                return a.bloodType.compareTo(b.bloodType);
              case 'donations':
                return b.donations.compareTo(a.donations);
              case 'lastDonation':
                return b.lastDonation.compareTo(a.lastDonation);
              default:
                return a.name.compareTo(b.name);
            }
          });
    return donorSummaries;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Never';
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showPendingApprovalsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pending Donor Approvals'),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _databaseService.getAllDonors(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final pendingDonors = (snapshot.data ?? [])
                  .where((d) => !(d['isVerified'] ?? false))
                  .toList();
              
              if (pendingDonors.isEmpty) {
                return const Center(
                  child: Text('No pending approvals'),
                );
              }
              
              return ListView.builder(
                shrinkWrap: true,
                itemCount: pendingDonors.length,
                itemBuilder: (context, index) {
                  final donor = pendingDonors[index];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange.withOpacity(0.2),
                        child: Text(
                          donor['bloodType'] ?? '?',
                          style: const TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(donor['name'] ?? 'Unknown'),
                      subtitle: Text(donor['email'] ?? 'N/A'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green),
                            tooltip: 'Approve',
                            onPressed: () async {
                              try {
                                await _databaseService.updateUserVerification(
                                  donor['id'],
                                  'donor',
                                  true,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${donor['name']} approved'),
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
                                    'Reject ${donor['name']}? This will remove them from the system.',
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
                                  await _databaseService.deleteDonor(donor['id']);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('${donor['name']} rejected'),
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
      ),
    );
  }

  void _showDonorDetailsDialog(DonorSummary donor) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(donor.name),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: const Icon(Icons.bloodtype),
                  title: const Text('Blood Type'),
                  subtitle: Text(donor.bloodType),
                ),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: const Text('Email'),
                  subtitle: Text(donor.email),
                ),
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Phone'),
                  subtitle: Text(donor.phone),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on),
                  title: const Text('Location'),
                  subtitle: Text(donor.location),
                ),
                ListTile(
                  leading: const Icon(Icons.volunteer_activism),
                  title: const Text('Total Donations'),
                  subtitle: Text(donor.donations.toString()),
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Last Donation'),
                  subtitle: Text(donor.lastDonation),
                ),
                ListTile(
                  leading: Icon(
                    donor.isVerified ? Icons.verified : Icons.warning,
                    color: donor.isVerified ? Colors.green : Colors.orange,
                  ),
                  title: const Text('Approval Status'),
                  subtitle: Text(donor.isVerified ? 'Approved' : 'Pending Approval'),
                ),
              ],
            ),
          ),
          actions: [
            if (!donor.isVerified)
              TextButton.icon(
                onPressed: () async {
                  try {
                    await _databaseService.updateUserVerification(
                      donor.id,
                      'donor',
                      true,
                    );
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Donor approved successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error approving donor: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.check_circle, color: Colors.green),
                label: const Text('Approve', style: TextStyle(color: Colors.green)),
              ),
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Donor'),
                    content: Text('Are you sure you want to remove ${donor.name} from the system? This action cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                
                if (confirm == true && mounted) {
                  try {
                    await _databaseService.deleteDonor(donor.id);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Donor removed successfully'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error removing donor: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text('Remove', style: TextStyle(color: Colors.red)),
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
              Text('Donor Management', style: AppConstants.headingStyle),
              const SizedBox(height: 8),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _databaseService.getAllDonors(),
                builder: (context, snapshot) {
                  final donorCount = snapshot.data?.length ?? 0;
                  return Text(
                    'Total: $donorCount donors',
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  );
                },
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
                  _buildSortChip('Blood Type', 'bloodType'),
                  const SizedBox(width: 8),
                  _buildSortChip('Donations', 'donations'),
                  const SizedBox(width: 8),
                  _buildSortChip('Last Donation', 'lastDonation'),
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
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final donors = snapshot.data ?? [];
                    final filteredDonors = _filterAndSortDonors(donors);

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
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 2,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppConstants.primaryColor
                                  .withOpacity(0.2),
                              child: Text(
                                donor.bloodType,
                                style: TextStyle(
                                  color: AppConstants.primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Row(
                              children: [
                                Text(donor.name),
                                if (donor.isVerified)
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
                                Text(
                                  '📧 ${donor.email}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  '📱 ${donor.phone}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  '📍 ${donor.location}',
                                  style: const TextStyle(fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${donor.donations} donations | Last: ${donor.lastDonation}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(Icons.more_vert),
                              onPressed: () {
                                _showDonorDetailsDialog(donor);
                              },
                            ),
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
      floatingActionButton: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _databaseService.getAllDonors(),
        builder: (context, snapshot) {
          final donors = snapshot.data ?? [];
          final pendingCount = donors.where((d) => !(d['isVerified'] ?? false)).length;
          
          return FloatingActionButton.extended(
            onPressed: () {
              if (pendingCount > 0) {
                _showPendingApprovalsDialog();
              } else {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Row(
                      children: [
                        Icon(Icons.info_outline, color: AppConstants.primaryColor),
                        const SizedBox(width: 8),
                        const Text('No Pending Approvals'),
                      ],
                    ),
                    content: const Text(
                      'There are no donors waiting for approval. '
                      'New donors will appear here once they register through the app.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              }
            },
            backgroundColor: AppConstants.primaryColor,
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text(pendingCount.toString()),
              child: const Icon(Icons.pending_actions),
            ),
            label: Text(pendingCount > 0 ? 'Pending ($pendingCount)' : 'No Pending'),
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
}
