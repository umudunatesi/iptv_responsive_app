enum DeviceType {
  mobile,
  desktop,
  tv,
}

class AppBreakpoints {
  static const double mobileMax = 899;
  static const double desktopMax = 1399;

  static DeviceType resolve(double width) {
    if (width <= mobileMax) return DeviceType.mobile;
    if (width <= desktopMax) return DeviceType.desktop;
    return DeviceType.tv;
  }
}