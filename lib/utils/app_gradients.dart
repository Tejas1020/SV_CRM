import 'package:flutter/material.dart';

/// Beautiful prism and fractal gradients for the app
class AppGradients {
  // Primary prism gradient - Main brand gradient (DARK VERSION)
  static const LinearGradient prismPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF2D1B69), // Deep dark purple
      Color(0xFF1E0342), // Very dark purple
      Color(0xFF1A0933), // Dark purple
      Color(0xFF0D0221), // Almost black purple
    ],
    stops: [0.0, 0.3, 0.6, 1.0],
  );

  // Aurora gradient - Like northern lights
  static const LinearGradient aurora = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4158D0), Color(0xFFC850C0), Color(0xFFFFCC70)],
    stops: [0.0, 0.5, 1.0],
  );

  // Cosmic gradient - Deep space feel
  static const LinearGradient cosmic = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E3192), Color(0xFF1BFFFF), Color(0xFF00D4FF)],
  );

  // Sunset gradient - Warm and inviting
  static const LinearGradient sunset = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFfa709a), Color(0xFFfee140), Color(0xFFff6a00)],
  );

  // Ocean gradient - Cool and calming
  static const LinearGradient ocean = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667eea), Color(0xFF06beb6), Color(0xFF48b1bf)],
  );

  // Neon gradient - Vibrant and modern
  static const LinearGradient neon = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFf093fb), Color(0xFFf5576c), Color(0xFFffd140)],
  );

  // Prism card gradient - For cards and containers (BRIGHT)
  static const LinearGradient prismCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667eea), Color(0xFF8B5CF6)],
  );

  // Fractal gradient - Purple fractal (DARK VERSION for login)
  static const LinearGradient fractal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A0B2E), // Deep dark purple
      Color(0xFF2D1B69), // Dark purple
      Color(0xFF3D2C8D), // Medium dark purple
      Color(0xFF1E0342), // Very dark purple
    ],
    stops: [0.0, 0.33, 0.66, 1.0],
  );

  // Rainbow gradient - Full spectrum
  static const LinearGradient rainbow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFF0080),
      Color(0xFFFF8C00),
      Color(0xFF40E0D0),
      Color(0xFF4169E1),
      Color(0xFF8A2BE2),
    ],
    stops: [0.0, 0.25, 0.5, 0.75, 1.0],
  );

  // Button gradient - For action buttons (BRIGHT for contrast on dark BG)
  static const LinearGradient button = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667eea), Color(0xFF8B5CF6), Color(0xFFf093fb)],
    stops: [0.0, 0.5, 1.0],
  );

  // Success gradient - Green tones
  static const LinearGradient success = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF11998e), Color(0xFF38ef7d), Color(0xFF06beb6)],
  );

  // Error gradient - Red tones
  static const LinearGradient error = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFeb3349), Color(0xFFf45c43), Color(0xFFff6b6b)],
  );

  // Warning gradient - Orange/Yellow tones
  static const LinearGradient warning = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFf093fb), Color(0xFFf5576c), Color(0xFFffd140)],
  );

  // Info gradient - Blue tones
  static const LinearGradient info = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4facfe), Color(0xFF00f2fe), Color(0xFF667eea)],
  );

  // Subtle background gradient - For backgrounds
  static const LinearGradient backgroundSubtle = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFfafafa), Color(0xFFf5f5f5), Color(0xFFeeeeee)],
  );

  // Glass morphism gradient - For glass effects
  static LinearGradient glassMorphism = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white.withOpacity(0.2), Colors.white.withOpacity(0.1)],
  );

  // Radial prism gradient - Circular prism effect
  static const RadialGradient radialPrism = RadialGradient(
    center: Alignment.topLeft,
    radius: 2.0,
    colors: [
      Color(0xFF667eea),
      Color(0xFF764ba2),
      Color(0xFFf093fb),
      Color(0xFF4facfe),
    ],
    stops: [0.0, 0.3, 0.6, 1.0],
  );

  // Sweep gradient - For circular animations
  static const SweepGradient sweepPrism = SweepGradient(
    center: Alignment.center,
    startAngle: 0.0,
    endAngle: 3.14 * 2,
    colors: [
      Color(0xFF667eea),
      Color(0xFF764ba2),
      Color(0xFFf093fb),
      Color(0xFF4facfe),
      Color(0xFF667eea),
    ],
    stops: [0.0, 0.25, 0.5, 0.75, 1.0],
  );

  // Animated gradient colors - For shimmer effects
  static const List<Color> shimmerColors = [
    Color(0xFF667eea),
    Color(0xFF764ba2),
    Color(0xFFf093fb),
    Color(0xFF4facfe),
    Color(0xFF00f2fe),
  ];

  // Dark mode gradients - Very dark purple
  static const LinearGradient darkPrism = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F0C29), Color(0xFF1A0B2E), Color(0xFF2D1B69)],
  );

  // Purple fractal for login - Beautiful purple prism effect
  static const LinearGradient purpleFractal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0F0C29), // Deep midnight purple
      Color(0xFF302B63), // Rich purple
      Color(0xFF24243E), // Dark blue-purple
      Color(0xFF1A0B2E), // Very dark purple
    ],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // Lighter header gradient for better contrast
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF667eea), // Bright purple
      Color(0xFF764ba2), // Medium purple
      Color(0xFF8B5CF6), // Vibrant purple
    ],
  );

  // Mesh gradient effect - Multi-directional
  static List<LinearGradient> meshGradients = [
    const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.center,
      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    ),
    const LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.center,
      colors: [Color(0xFFf093fb), Color(0xFF4facfe)],
    ),
    const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.center,
      colors: [Color(0xFF06beb6), Color(0xFF48b1bf)],
    ),
    const LinearGradient(
      begin: Alignment.bottomRight,
      end: Alignment.center,
      colors: [Color(0xFFf5576c), Color(0xFFffd140)],
    ),
  ];

  // ============================================================================
  // MODERN GRADIENT PRESETS (Design 2)
  // ============================================================================

  // Modern Primary - Vibrant purple to pink
  static const LinearGradient modernPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6), Color(0xFFFF6B9D)],
    stops: [0.0, 0.5, 1.0],
  );

  // Modern Accent - Cyan to teal
  static const LinearGradient modernAccent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF06B6D4), Color(0xFF14B8A6), Color(0xFF10B981)],
    stops: [0.0, 0.5, 1.0],
  );

  // Modern Warm - Orange to yellow
  static const LinearGradient modernWarm = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF97316), Color(0xFFF59E0B), Color(0xFFFBBF24)],
    stops: [0.0, 0.5, 1.0],
  );

  // Glassmorphism Light - For light mode glass effects
  static LinearGradient glassLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white.withOpacity(0.25), Colors.white.withOpacity(0.15)],
  );

  // Glassmorphism Dark - For dark mode glass effects
  static LinearGradient glassDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white.withOpacity(0.1), Colors.white.withOpacity(0.05)],
  );

  // Animated Mesh Background - For dynamic backgrounds
  static const LinearGradient animatedMesh1 = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667eea), Color(0xFF764ba2), Color(0xFFf093fb)],
  );

  static const LinearGradient animatedMesh2 = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF4facfe), Color(0xFF00f2fe), Color(0xFF06beb6)],
  );

  // Status Gradients - For status indicators
  static const LinearGradient statusNew = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
  );

  static const LinearGradient statusInProgress = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
  );

  static const LinearGradient statusCompleted = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF34D399)],
  );

  static const LinearGradient statusCancelled = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6B7280), Color(0xFF9CA3AF)],
  );

  // Card Gradients - For modern cards
  static const LinearGradient cardPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
  );

  static const LinearGradient cardSecondary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
  );

  static const LinearGradient cardAccent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
  );

  // Subtle Background Gradients
  static const LinearGradient subtleLight = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFAFAFA), Color(0xFFF5F5F5)],
  );

  static const LinearGradient subtleDark = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1A0B2E), Color(0xFF0F0C29)],
  );
}
