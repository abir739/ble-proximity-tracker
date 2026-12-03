import 'package:flutter/material.dart';

import '../../domain/entities/device_type.dart';

IconData iconForDeviceType(DeviceType type) => switch (type) {
  DeviceType.phone => Icons.smartphone,
  DeviceType.computer => Icons.laptop,
  DeviceType.watch => Icons.watch,
  DeviceType.audio => Icons.headphones,
  DeviceType.tv => Icons.tv,
  DeviceType.input => Icons.keyboard,
  DeviceType.tag => Icons.sell,
  DeviceType.health => Icons.monitor_heart,
  DeviceType.unknown => Icons.bluetooth,
};

String labelForDeviceType(DeviceType type) => switch (type) {
  DeviceType.phone => 'Phone',
  DeviceType.computer => 'Computer',
  DeviceType.watch => 'Watch',
  DeviceType.audio => 'Audio device',
  DeviceType.tv => 'TV / display',
  DeviceType.input => 'Keyboard / mouse',
  DeviceType.tag => 'Tag',
  DeviceType.health => 'Health sensor',
  DeviceType.unknown => 'Unknown type',
};
