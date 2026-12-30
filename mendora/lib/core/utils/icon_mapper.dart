import 'package:flutter/material.dart';

class IconMapper {
  IconMapper._();

  static IconData fromName(String name) {
    switch (name) {
      case 'plumbing':
        return Icons.plumbing_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'chair':
        return Icons.chair_rounded;
      case 'kitchen':
        return Icons.kitchen_rounded;
      case 'format_paint':
        return Icons.format_paint_rounded;
      case 'door_front_door':
        return Icons.door_front_door_rounded;
      case 'pedal_bike':
        return Icons.pedal_bike_rounded;
      case 'devices':
        return Icons.devices_rounded;
      case 'smartphone':
        return Icons.smartphone_rounded;
      case 'laptop':
        return Icons.laptop_mac_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      default:
        return Icons.handyman_rounded;
    }
  }
}
