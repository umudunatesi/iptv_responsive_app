import 'package:flutter/material.dart';
import 'app_breakpoints.dart';
import 'responsive_helper.dart';

class ScaleManager {
  final DeviceType type;
  final Size size;

  ScaleManager._({
    required this.type,
    required this.size,
  });

  factory ScaleManager.of(BuildContext context) {
    final media = MediaQuery.of(context);
    return ScaleManager._(
      type: AppBreakpoints.resolve(media.size.width),
      size: media.size,
    );
  }

  double get horizontalPadding {
    switch (type) {
      case DeviceType.mobile:
        return 10;
      case DeviceType.desktop:
        return 24;
      case DeviceType.tv:
        return 36;
    }
  }

  double get verticalPadding {
    switch (type) {
      case DeviceType.mobile:
        return 10;
      case DeviceType.desktop:
        return 24;
      case DeviceType.tv:
        return 28;
    }
  }

  double get topBarHeight {
    switch (type) {
      case DeviceType.mobile:
        return 48;
      case DeviceType.desktop:
        return 72;
      case DeviceType.tv:
        return 86;
    }
  }

  double get sidebarWidth {
    switch (type) {
      case DeviceType.mobile:
        return 0;
      case DeviceType.desktop:
        return 260;
      case DeviceType.tv:
        return 320;
    }
  }

  double get cardRadius {
    switch (type) {
      case DeviceType.mobile:
        return 10;
      case DeviceType.desktop:
        return 18;
      case DeviceType.tv:
        return 22;
    }
  }

  double get titleSize {
    switch (type) {
      case DeviceType.mobile:
        return 12;
      case DeviceType.desktop:
        return 22;
      case DeviceType.tv:
        return 28;
    }
  }

  double get bodySize {
    switch (type) {
      case DeviceType.mobile:
        return 11;
      case DeviceType.desktop:
        return 15;
      case DeviceType.tv:
        return 20;
    }
  }

  double get captionSize {
    switch (type) {
      case DeviceType.mobile:
        return 9;
      case DeviceType.desktop:
        return 12;
      case DeviceType.tv:
        return 16;
    }
  }

  double get iconSize {
    switch (type) {
      case DeviceType.mobile:
        return 16;
      case DeviceType.desktop:
        return 22;
      case DeviceType.tv:
        return 28;
    }
  }

  double get focusScale {
    return type == DeviceType.tv ? 1.06 : 1.0;
  }

  int contentGridCount(BuildContext context) {
  final width = size.width;

  if (ResponsiveHelper.isMobile(context)) {
    if (width < 700) return 3;
    return 4;
  }

  if (ResponsiveHelper.isDesktop(context)) {
    if (width < 1100) return 5;
    return 6;
  }

  if (width < 1600) return 7;
  return 8;
}

  double get contentAspectRatio {
    switch (type) {
      case DeviceType.mobile:
        return 0.82;
      case DeviceType.desktop:
        return 0.74;
      case DeviceType.tv:
        return 0.78;
    }
  }

  double get heroCardHeight {
    switch (type) {
      case DeviceType.mobile:
        return 88;
      case DeviceType.desktop:
        return 180;
      case DeviceType.tv:
        return 220;
    }
  }

  double get spacing {
    switch (type) {
      case DeviceType.mobile:
        return 8;
      case DeviceType.desktop:
        return 16;
      case DeviceType.tv:
        return 22;
    }
  }

  bool get showSidebar => type != DeviceType.mobile;
}