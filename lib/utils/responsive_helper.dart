import 'package:flutter/material.dart';

class ResponsiveHelper {
  // Check if screen is mobile-sized (width < 768) - works for both web and native
  static bool isMobile(BuildContext context) {
    try {
      final mediaQuery = MediaQuery.maybeOf(context);
      if (mediaQuery == null) return false;
      return mediaQuery.size.width < 768;
    } catch (e) {
      // Fallback if MediaQuery is not available
      return false;
    }
  }

  // Check if screen is tablet-sized (width >= 768 and < 1024)
  static bool isTablet(BuildContext context) {
    try {
      final mediaQuery = MediaQuery.maybeOf(context);
      if (mediaQuery == null) return false;
      final width = mediaQuery.size.width;
      return width >= 768 && width < 1024;
    } catch (e) {
      return false;
    }
  }

  // Check if screen is desktop-sized (width >= 1024)
  static bool isDesktop(BuildContext context) {
    try {
      final mediaQuery = MediaQuery.maybeOf(context);
      if (mediaQuery == null) return true; // Default to desktop
      return mediaQuery.size.width >= 1024;
    } catch (e) {
      return true; // Default to desktop
    }
  }

  // Get responsive padding
  static EdgeInsets getResponsivePadding(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.all(16.0);
    } else if (isTablet(context)) {
      return const EdgeInsets.all(24.0);
    } else {
      return const EdgeInsets.all(32.0);
    }
  }

  // Get responsive font size
  static double getResponsiveFontSize(BuildContext context, {
    required double mobile,
    required double desktop,
  }) {
    if (isMobile(context)) {
      return mobile;
    } else {
      return desktop;
    }
  }
}


