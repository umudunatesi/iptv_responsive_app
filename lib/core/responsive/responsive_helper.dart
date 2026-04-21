import 'package:flutter/material.dart';
import 'app_breakpoints.dart';

class ResponsiveHelper {
  static DeviceType deviceType(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return AppBreakpoints.resolve(width);
  }

  static bool isMobile(BuildContext context) {
    return deviceType(context) == DeviceType.mobile;
  }

  static bool isDesktop(BuildContext context) {
    return deviceType(context) == DeviceType.desktop;
  }

  static bool isTv(BuildContext context) {
    return deviceType(context) == DeviceType.tv;
  }

  static bool isLandscape(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.width > size.height;
  }
}