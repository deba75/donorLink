import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/custom_dropdown.dart';
import '../../../widgets/blood_group_selector.dart';

class HospitalRequestManagementScreen extends ConsumerStatefulWidget {
  const HospitalRequestManagementScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HospitalRequestManagementScreen> createState() =>
      _HospitalRequestManagementScreenState();
}

class _HospitalRequestManagementScreenState
    extends ConsumerState<HospitalRequestManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DatabaseService _databaseService = DatabaseService();
  String? _hospitalId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _hospitalId = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hospitalId == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to access this feature')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Blood Requests',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppConstants.primaryColor,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
            Tab(text: 'All'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showCreateRequestDialog(),
            icon: const Icon(Icons.add),
            tooltip: 'Create New Request',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRequestsList('active'),
          _buildRequestsList('fulfilled'),
          _buildRequestsList('all'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateRequestDialog(),
        backgroundColor: AppConstants.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildRequestsList(String status) {
    print(
      'DEBUG: Building requests list for status: $status, hospitalId: $_hospitalId',
    );

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: status == 'all'
          ? _databaseService.getHospitalBloodRequests(_hospitalId!)
          : _databaseService.getBloodRequestsByStatus(_hospitalId!, status),
      builder: (context, snapshot) {
        print(
          'DEBUG: StreamBuilder - ConnectionState: ${snapshot.connectionState}',
        );
        print('DEBUG: StreamBuilder - HasError: ${snapshot.hasError}');
        if (snapshot.hasError) {
          print('DEBUG: StreamBuilder Error: ${snapshot.error}');
          print('DEBUG: StreamBuilder StackTrace: ${snapshot.stackTrace}');
        }
        if (snapshot.hasData) {
          print('DEBUG: StreamBuilder - Data length: ${snapshot.data?.length}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          String errorMessage = 'Error loading requests';
          String errorDetails = '${snapshot.error}';

          // Check for specific Firestore errors
          if (errorDetails.contains('index')) {
            errorMessage = 'Database index error';
            errorDetails =
                'The query requires a database index. This has been fixed in the latest update.';
          } else if (errorDetails.contains('permission')) {
            errorMessage = 'Permission error';
            errorDetails =
                'You don\'t have permission to access blood requests. Please check your account role.';
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorDetails,
                    style: TextStyle(color: Colors.red[400], fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final requests = snapshot.data ?? [];

        if (requests.isEmpty) {
          return _buildEmptyState(status);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            return _buildRequestCard(requests[index]);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(String status) {
    String message = 'No requests found';
    String buttonText = 'Create Request';
    IconData icon = Icons.assignment_outlined;

    switch (status) {
      case 'active':
        message = 'No active requests';
        break;
      case 'fulfilled':
        message = 'No completed requests';
        icon = Icons.check_circle_outline;
        break;
      default:
        message = 'No blood requests created yet';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            status == 'active'
                ? 'Create a new blood request to get started'
                : 'Requests will appear here once created',
            style: TextStyle(color: Colors.grey[500], fontSize: 14),
          ),
          const SizedBox(height: 24),
          if (status != 'fulfilled')
            ElevatedButton.icon(
              onPressed: () => _showCreateRequestDialog(),
              icon: const Icon(Icons.add),
              label: Text(buttonText),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final urgencyLevel = request['urgencyLevel'] as String? ?? 'medium';
    final status = request['status'] as String? ?? 'active';
    final bloodType = request['bloodType'] as String? ?? '';
    final unitsNeeded = request['unitsNeeded'] as int? ?? 1;
    final title = request['title'] as String? ?? 'Blood Request';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showRequestDetails(request),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Blood Type: $bloodType • $unitsNeeded units needed',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildUrgencyBadge(urgencyLevel),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildStatusChip(status)),
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleRequestAction(value, request),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Row(
                          children: [
                            Icon(Icons.visibility, size: 18),
                            SizedBox(width: 8),
                            Text('View Details'),
                          ],
                        ),
                      ),
                      if (status == 'active') ...[
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 18),
                              SizedBox(width: 8),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'complete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 18,
                                color: Colors.green,
                              ),
                              SizedBox(width: 8),
                              Text('Mark Complete'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Row(
                            children: [
                              Icon(
                                Icons.cancel,
                                size: 18,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 8),
                              Text('Cancel Request'),
                            ],
                          ),
                        ),
                      ],
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUrgencyBadge(String urgency) {
    Color color;
    String text;

    switch (urgency.toLowerCase()) {
      case 'high':
        color = Colors.red;
        text = 'URGENT';
        break;
      case 'medium':
        color = Colors.orange;
        text = 'MEDIUM';
        break;
      case 'low':
        color = Colors.green;
        text = 'LOW';
        break;
      default:
        color = Colors.grey;
        text = urgency.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'active':
        color = Colors.blue;
        icon = Icons.schedule;
        break;
      case 'fulfilled':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'cancelled':
        color = Colors.orange;
        icon = Icons.cancel;
        break;
      case 'expired':
        color = Colors.red;
        icon = Icons.access_time;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _handleRequestAction(String action, Map<String, dynamic> request) {
    switch (action) {
      case 'view':
        _showRequestDetails(request);
        break;
      case 'edit':
        _showEditRequestDialog(request);
        break;
      case 'complete':
        _completeRequest(request['id']);
        break;
      case 'cancel':
        _cancelRequest(request['id']);
        break;
      case 'delete':
        _showDeleteConfirmation(request['id']);
        break;
    }
  }

  void _showCreateRequestDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateRequestDialog(
        onRequestCreated: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Blood request created successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showEditRequestDialog(Map<String, dynamic> request) {
    showDialog(
      context: context,
      builder: (context) => _CreateRequestDialog(
        request: request,
        onRequestCreated: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Blood request updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showRequestDetails(Map<String, dynamic> request) {
    showDialog(
      context: context,
      builder: (context) => _RequestDetailsDialog(request: request),
    );
  }

  void _completeRequest(String requestId) async {
    try {
      await _databaseService.updateBloodRequest(requestId, {
        'status': 'fulfilled',
        'completedAt': DateTime.now().toIso8601String(),
        'completedBy': _hospitalId,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request marked as completed'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _cancelRequest(String requestId) async {
    try {
      await _databaseService.updateBloodRequest(requestId, {
        'status': 'cancelled',
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request cancelled'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cancelling request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(String requestId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Request'),
        content: const Text(
          'Are you sure you want to delete this blood request? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _databaseService.deleteBloodRequest(requestId);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Request deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error deleting request: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// Create/Edit Request Dialog
class _CreateRequestDialog extends StatefulWidget {
  final Map<String, dynamic>? request;
  final VoidCallback onRequestCreated;

  const _CreateRequestDialog({this.request, required this.onRequestCreated});

  @override
  State<_CreateRequestDialog> createState() => _CreateRequestDialogState();
}

class _CreateRequestDialogState extends State<_CreateRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _contactEmailController = TextEditingController();
  final _unitsNeededController = TextEditingController(text: '1');

  String _selectedBloodType = 'A+';
  String _selectedUrgency = 'medium';
  DateTime? _requiredByDate;
  bool _isLoading = false;

  final DatabaseService _databaseService = DatabaseService();

  @override
  void initState() {
    super.initState();
    if (widget.request != null) {
      _loadRequestData();
    }
  }

  void _loadRequestData() {
    final request = widget.request!;
    _titleController.text = request['title'] ?? '';
    _descriptionController.text = request['description'] ?? '';
    _contactPhoneController.text = request['contactPhone'] ?? '';
    _contactEmailController.text = request['contactEmail'] ?? '';
    _unitsNeededController.text = (request['unitsNeeded'] ?? 1).toString();
    _selectedBloodType = request['bloodType'] ?? 'A+';
    _selectedUrgency = request['urgencyLevel'] ?? 'medium';

    if (request['requiredBy'] != null) {
      _requiredByDate = DateTime.parse(request['requiredBy']);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.request != null;

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  isEditing ? Icons.edit : Icons.add_circle,
                  color: AppConstants.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEditing ? 'Edit Blood Request' : 'Create Blood Request',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    CustomTextField(
                      controller: _titleController,
                      labelText: 'Request Title',
                      hintText: 'e.g., Emergency Blood Needed for Surgery',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Title is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    BloodGroupSelector(
                      selectedBloodGroup: _selectedBloodType,
                      onChanged: (bloodType) {
                        setState(() {
                          _selectedBloodType = bloodType ?? 'A+';
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _unitsNeededController,
                      labelText: 'Units Needed',
                      hintText: '1',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Units needed is required';
                        }
                        final units = int.tryParse(value);
                        if (units == null || units <= 0) {
                          return 'Please enter a valid number of units';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    CustomDropdown<String>(
                      value: _selectedUrgency,
                      hintText: 'Select Urgency Level',
                      items: const [
                        DropdownMenuItem(
                          value: 'low',
                          child: Text('Low Priority'),
                        ),
                        DropdownMenuItem(
                          value: 'medium',
                          child: Text('Medium Priority'),
                        ),
                        DropdownMenuItem(
                          value: 'high',
                          child: Text('High Priority (URGENT)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedUrgency = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _descriptionController,
                      labelText: 'Description',
                      hintText:
                          'Describe the medical situation requiring blood...',
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Description is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _contactPhoneController,
                      labelText: 'Contact Phone',
                      hintText: '+1234567890',
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Contact phone is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _contactEmailController,
                      labelText: 'Contact Email',
                      hintText: 'contact@hospital.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),

                    InkWell(
                      onTap: _selectRequiredByDate,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _requiredByDate == null
                                    ? 'Required by (optional)'
                                    : 'Required by: ${_formatDate(_requiredByDate!)}',
                                style: TextStyle(
                                  color: _requiredByDate == null
                                      ? Colors.grey.shade600
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            if (_requiredByDate != null)
                              IconButton(
                                onPressed: () =>
                                    setState(() => _requiredByDate = null),
                                icon: const Icon(Icons.clear, size: 18),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomButton(
                    text: isEditing ? 'Update Request' : 'Create Request',
                    onPressed: _submitRequest,
                    isLoading: _isLoading,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _selectRequiredByDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          _requiredByDate ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _requiredByDate = date;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final hospitalId = FirebaseAuth.instance.currentUser?.uid;
      print('DEBUG: Submit Request - Hospital ID: $hospitalId');

      if (hospitalId == null) throw 'Not logged in';

      final requestData = {
        'hospitalId': hospitalId,
        'hospitalName': 'City Hospital', // TODO: Get from hospital profile
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'bloodType': _selectedBloodType,
        'unitsNeeded': int.parse(_unitsNeededController.text.trim()),
        'urgencyLevel': _selectedUrgency,
        'contactPhone': _contactPhoneController.text.trim(),
        'contactEmail': _contactEmailController.text.trim(),
        'requiredBy': _requiredByDate?.toIso8601String(),
      };

      print('DEBUG: Submit Request - Request Data: $requestData');

      if (widget.request != null) {
        // Update existing request
        print(
          'DEBUG: Updating existing request with ID: ${widget.request!['id']}',
        );
        await _databaseService.updateBloodRequest(
          widget.request!['id'],
          requestData,
        );
        print('DEBUG: Request updated successfully');
      } else {
        // Create new request
        print('DEBUG: Creating new request');
        final requestId = await _databaseService.createHospitalBloodRequest(
          requestData,
        );
        print('DEBUG: Request created successfully with ID: $requestId');
      }

      Navigator.pop(context);
      widget.onRequestCreated();
    } catch (e) {
      print('DEBUG: Error in _submitRequest: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

// Request Details Dialog
class _RequestDetailsDialog extends StatelessWidget {
  final Map<String, dynamic> request;

  const _RequestDetailsDialog({required this.request});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.assignment, color: AppConstants.primaryColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Request Details',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildDetailRow('Title', request['title'] ?? 'N/A'),
                  _buildDetailRow('Blood Type', request['bloodType'] ?? 'N/A'),
                  _buildDetailRow(
                    'Units Needed',
                    '${request['unitsNeeded'] ?? 1}',
                  ),
                  _buildDetailRow('Urgency', request['urgencyLevel'] ?? 'N/A'),
                  _buildDetailRow('Status', request['status'] ?? 'N/A'),
                  _buildDetailRow(
                    'Description',
                    request['description'] ?? 'N/A',
                  ),
                  _buildDetailRow(
                    'Contact Phone',
                    request['contactPhone'] ?? 'N/A',
                  ),
                  if (request['contactEmail'] != null &&
                      request['contactEmail'].isNotEmpty)
                    _buildDetailRow('Contact Email', request['contactEmail']),
                  if (request['requiredBy'] != null)
                    _buildDetailRow(
                      'Required By',
                      _formatDate(request['requiredBy']),
                    ),
                  _buildDetailRow(
                    'Created',
                    _formatDate(request['requestedAt']),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 14)),
          const Divider(),
        ],
      ),
    );
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';
    try {
      DateTime date;
      if (dateValue is String) {
        date = DateTime.parse(dateValue);
      } else if (dateValue is Timestamp) {
        date = dateValue.toDate();
      } else {
        return 'N/A';
      }
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateValue.toString();
    }
  }
}
