import 'package:flutter/material.dart';

/// A searchable campus facility returned by `GET /api/v1/locations`.
class CampusLocation {
  const CampusLocation({
    required this.id,
    required this.name,
    required this.category,
    required this.x,
    required this.y,
    required this.z,
    required this.floor,
    required this.description,
    this.approximate = true,
  });

  final String id;
  final String name;
  final String category;
  final double x;
  final double y;
  final double z;
  final int floor;
  final String description;
  final bool approximate;

  factory CampusLocation.fromJson(Map<String, dynamic> json) {
    return CampusLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'ACADEMIC',
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      z: (json['z'] as num?)?.toDouble() ?? 0,
      floor: (json['floor'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
      approximate: json['approximate'] as bool? ?? true,
    );
  }

  /// Payload shape expected by `window.setCampusLayout` / `window.renderRoute`.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'x': x,
        'y': y,
        'z': z,
        'floor': floor,
        'description': description,
      };

  /// Group label used by the directory screen.
  String get categoryLabel => categoryLabelFor(category);

  IconData get icon => iconForCategory(category);

  static String categoryLabelFor(String category) {
    switch (category) {
      case 'ACADEMIC':
        return 'Academic & Admin';
      case 'RESIDENTIAL':
        return 'Hostels';
      case 'FOOD':
        return 'Food & Hangouts';
      case 'SPORTS':
        return 'Sports';
      case 'OUTDOOR':
        return 'Outdoor & Open Spaces';
      case 'ENTRANCE':
        return 'Entrance';
      case 'PARKING':
        return 'Parking';
      default:
        return 'Campus';
    }
  }

  static IconData iconForCategory(String category) {
    switch (category) {
      case 'ACADEMIC':
        return Icons.school_outlined;
      case 'RESIDENTIAL':
        return Icons.hotel_outlined;
      case 'FOOD':
        return Icons.restaurant_outlined;
      case 'SPORTS':
        return Icons.sports_basketball_outlined;
      case 'OUTDOOR':
        return Icons.park_outlined;
      case 'ENTRANCE':
        return Icons.door_front_door_outlined;
      case 'PARKING':
        return Icons.local_parking_outlined;
      default:
        return Icons.place_outlined;
    }
  }

  /// Display order of the directory sections.
  static const List<String> categoryOrder = <String>[
    'ACADEMIC',
    'RESIDENTIAL',
    'FOOD',
    'SPORTS',
    'OUTDOOR',
    'ENTRANCE',
    'PARKING',
  ];
}
