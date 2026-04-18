import 'package:flutter/material.dart';

class DashboardStat {
  final String title;
  final int value;
  final IconData icon;
  final Color color;

  DashboardStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class BloodInventorySummary {
  final String bloodType;
  final int units;

  BloodInventorySummary({
    required this.bloodType,
    required this.units,
  });
}

enum ActivityType {
  newDonor,
  bloodRequest,
  donation,
  campaign,
  other,
}

class RecentActivity {
  final ActivityType type;
  final String message;
  final String time;

  RecentActivity({
    required this.type,
    required this.message,
    required this.time,
  });
}

class HospitalSummary {
  final String id;
  final String name;
  final String location;
  final int totalRequests;
  final int totalDonations;
  final bool isVerified;

  HospitalSummary({
    required this.id,
    required this.name,
    required this.location,
    required this.totalRequests,
    required this.totalDonations,
    required this.isVerified,
  });
}

class DonorSummary {
  final String id;
  final String name;
  final String bloodType;
  final int donations;
  final String lastDonation;
  final bool isVerified;
  final String phone;
  final String email;
  final String location;

  DonorSummary({
    required this.id,
    required this.name,
    required this.bloodType,
    required this.donations,
    required this.lastDonation,
    required this.isVerified,
    required this.phone,
    required this.email,
    required this.location,
  });
}

class CampaignSummary {
  final String id;
  final String title;
  final String organizer;
  final DateTime startDate;
  final DateTime endDate;
  final int donorTarget;
  final int currentDonors;

  CampaignSummary({
    required this.id,
    required this.title,
    required this.organizer,
    required this.startDate,
    required this.endDate,
    required this.donorTarget,
    required this.currentDonors,
  });
}

class RequestSummary {
  final String id;
  final String hospital;
  final String bloodType;
  final String urgency;
  final DateTime requestDate;
  final String status;

  RequestSummary({
    required this.id,
    required this.hospital,
    required this.bloodType,
    required this.urgency,
    required this.requestDate,
    required this.status,
  });
}