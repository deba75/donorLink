import 'package:flutter/material.dart';

class BloodGroupSelector extends StatelessWidget {
  final String? selectedBloodGroup;
  final Function(String?) onChanged;

  const BloodGroupSelector({
    Key? key,
    required this.selectedBloodGroup,
    required this.onChanged,
  }) : super(key: key);

  static const List<String> bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: selectedBloodGroup,
      items: bloodGroups
          .map((group) => DropdownMenuItem<String>(
                value: group,
                child: Text(group),
              ))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: 'Blood Group',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 16.0,
        ),
      ),
    );
  }
}