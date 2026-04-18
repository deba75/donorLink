import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../models/admin_models.dart';

class AdminBloodRequestScreen extends StatefulWidget {
  const AdminBloodRequestScreen({Key? key}) : super(key: key);

  @override
  State<AdminBloodRequestScreen> createState() =>
      _AdminBloodRequestScreenState();
}

class _AdminBloodRequestScreenState extends State<AdminBloodRequestScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  late TabController _tabController;
  String _searchQuery = '';
  String _filterBloodType = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<RequestSummary> _getFilteredRequests(
    List<Map<String, dynamic>> allRequests,
    String status,
  ) {
    return allRequests
        .map((request) {
          final requestDate =
              (request['requestedAt'] as Timestamp?)?.toDate() ??
              DateTime.now();
          
          // Handle urgencyLevel which is stored as int (1-5)
          int urgencyLevelInt;
          if (request['urgencyLevel'] is int) {
            urgencyLevelInt = request['urgencyLevel'] as int;
          } else if (request['urgencyLevel'] is String) {
            // Handle if it's stored as string
            try {
              urgencyLevelInt = int.parse(request['urgencyLevel'] as String);
            } catch (e) {
              urgencyLevelInt = 3; // Default
            }
          } else {
            urgencyLevelInt = 3; // Default
          }
          
          String urgencyLevel;
          if (urgencyLevelInt >= 4) {
            urgencyLevel = 'High';
          } else if (urgencyLevelInt >= 2) {
            urgencyLevel = 'Medium';
          } else {
            urgencyLevel = 'Low';
          }

          // Handle bloodType - ensure it's a string
          String bloodTypeStr;
          if (request['bloodType'] != null) {
            bloodTypeStr = request['bloodType'].toString();
          } else {
            bloodTypeStr = 'Unknown';
          }

          String requestStatus = request['status'] ?? 'active';
          // Map status values
          if (requestStatus == 'active') {
            requestStatus = 'Open';
          } else if (requestStatus == 'fulfilled') {
            requestStatus = 'Fulfilled';
          } else if (requestStatus == 'closed' || requestStatus == 'expired') {
            requestStatus = 'Closed';
          }

          return RequestSummary(
            id: request['id'],
            hospital: request['hospitalName'] ?? 'Unknown Hospital',
            bloodType: bloodTypeStr,
            urgency: urgencyLevel,
            requestDate: requestDate,
            status: requestStatus,
          );
        })
        .where((request) {
          // Filter by status
          final statusMatches = request.status == status;

          // Filter by search
          final hospitalMatches = request.hospital.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
          final idMatches = request.id.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );

          // Filter by blood type
          final bloodTypeMatches =
              _filterBloodType == 'All' ||
              request.bloodType == _filterBloodType;

          return statusMatches &&
              (hospitalMatches || idMatches) &&
              bloodTypeMatches;
        })
        .toList();
  }

  void _showRequestDetailsDialog(RequestSummary request) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Request #${request.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                leading: const Icon(Icons.local_hospital),
                title: const Text('Hospital'),
                subtitle: Text(request.hospital),
              ),
              ListTile(
                leading: const Icon(Icons.bloodtype),
                title: const Text('Blood Type'),
                subtitle: Text(request.bloodType),
              ),
              ListTile(
                leading: Icon(
                  _getUrgencyIcon(request.urgency),
                  color: _getUrgencyColor(request.urgency),
                ),
                title: const Text('Urgency Level'),
                subtitle: Text(request.urgency),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Request Date'),
                subtitle: Text(
                  '${request.requestDate.day}/${request.requestDate.month}/${request.requestDate.year}',
                ),
              ),
              ListTile(
                leading: Icon(
                  _getStatusIcon(request.status),
                  color: _getStatusColor(request.status),
                ),
                title: const Text('Status'),
                subtitle: Text(request.status),
              ),
            ],
          ),
          actions: [
            if (request.status == 'Open')
              TextButton(
                onPressed: () async {
                  try {
                    await _databaseService.updateBloodRequest(request.id, {
                      'status': 'fulfilled',
                    });
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Request marked as fulfilled'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Mark as Fulfilled'),
              ),
            if (request.status != 'Closed')
              TextButton(
                onPressed: () async {
                  try {
                    await _databaseService.updateBloodRequest(request.id, {
                      'status': 'closed',
                    });
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Request closed')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Close Request'),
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

  IconData _getUrgencyIcon(String urgency) {
    switch (urgency) {
      case 'High':
        return Icons.priority_high;
      case 'Medium':
        return Icons.warning;
      case 'Low':
        return Icons.info;
      default:
        return Icons.info;
    }
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency) {
      case 'High':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'Open':
        return Icons.pending;
      case 'Fulfilled':
        return Icons.check_circle;
      case 'Closed':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Open':
        return Colors.blue;
      case 'Fulfilled':
        return Colors.green;
      case 'Closed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Text(
                    'Blood Requests',
                    style: AppConstants.headingStyle,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _databaseService.getAllBloodRequests(),
                    builder: (context, snapshot) {
                      final requestCount = snapshot.data?.length ?? 0;
                      return Text(
                        'Total: $requestCount requests',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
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
                            hintText: 'Search requests',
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
                          items: ['All', ...AppConstants.bloodTypes].map((
                            type,
                          ) {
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
                ],
              ),
            ),

            // Tab bar for filtering by status
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Open'),
                Tab(text: 'Fulfilled'),
                Tab(text: 'Closed'),
              ],
              labelColor: AppConstants.primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppConstants.primaryColor,
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildRequestsList('Open'),
                  _buildRequestsList('Fulfilled'),
                  _buildRequestsList('Closed'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsList(String status) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _databaseService.getAllBloodRequests(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final allRequests = snapshot.data ?? [];
        final filteredRequests = _getFilteredRequests(allRequests, status);

        return filteredRequests.isEmpty
            ? const Center(
                child: Text(
                  'No requests found',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.paddingLarge),
                itemCount: filteredRequests.length,
                itemBuilder: (context, index) {
                  final request = filteredRequests[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    child: InkWell(
                      onTap: () {
                        _showRequestDetailsDialog(request);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: _getUrgencyColor(
                                          request.urgency,
                                        ).withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        request.bloodType,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: _getUrgencyColor(
                                            request.urgency,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Request #${request.id}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _getUrgencyColor(
                                              request.urgency,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            request.urgency.toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(
                                      request.status,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: _getStatusColor(request.status),
                                    ),
                                  ),
                                  child: Text(
                                    request.status.toUpperCase(),
                                    style: TextStyle(
                                      color: _getStatusColor(request.status),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.local_hospital,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  request.hospital,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${request.requestDate.day}/${request.requestDate.month}/${request.requestDate.year}',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                            if (request.status == 'Open')
                              Padding(
                                padding: const EdgeInsets.only(top: 12.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () {
                                        _showRequestDetailsDialog(request);
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            AppConstants.primaryColor,
                                        side: BorderSide(
                                          color: AppConstants.primaryColor,
                                        ),
                                      ),
                                      child: const Text('View Details'),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () async {
                                        try {
                                          await _databaseService
                                              .updateBloodRequest(request.id, {
                                                'status': 'fulfilled',
                                              });
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Request marked as fulfilled',
                                                ),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            AppConstants.primaryColor,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Mark Fulfilled'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
      },
    );
  }
}
