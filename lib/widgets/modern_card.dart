import 'package:flutter/material.dart';
import 'dart:ui';
import '../utils/design_tokens.dart';

enum ModernCardStyle { elevated, glass, gradient, flat }

class ModernCard extends StatefulWidget {
  final Widget child;
  final ModernCardStyle style;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? backgroundColor;
  final bool showBorder;
  final Color? borderColor;
  final double? borderWidth;

  const ModernCard({
    super.key,
    required this.child,
    this.style = ModernCardStyle.elevated,
    this.padding,
    this.onTap,
    this.gradient,
    this.backgroundColor,
    this.showBorder = false,
    this.borderColor,
    this.borderWidth,
  });

  @override
  State<ModernCard> createState() => _ModernCardState();
}

class _ModernCardState extends State<ModernCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DesignTokens.durationNormal,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.02,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<BoxShadow> get _shadows {
    switch (widget.style) {
      case ModernCardStyle.elevated:
        return _isHovered ? DesignTokens.shadowLg : DesignTokens.shadowMd;
      case ModernCardStyle.glass:
        return DesignTokens.shadowSm;
      case ModernCardStyle.gradient:
        return DesignTokens.shadowPrimary;
      case ModernCardStyle.flat:
        return [];
    }
  }

  Color get _backgroundColor {
    if (widget.backgroundColor != null) return widget.backgroundColor!;

    switch (widget.style) {
      case ModernCardStyle.elevated:
      case ModernCardStyle.flat:
        return Colors.white;
      case ModernCardStyle.glass:
        return Colors.white.withOpacity(0.1);
      case ModernCardStyle.gradient:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget cardContent = Container(
      padding: widget.padding ?? EdgeInsets.all(DesignTokens.space16),
      decoration: BoxDecoration(
        color: widget.gradient == null ? _backgroundColor : null,
        gradient: widget.gradient,
        borderRadius: DesignTokens.borderRadiusLg,
        border: widget.showBorder
            ? Border.all(
                color: widget.borderColor ?? DesignTokens.gray200,
                width: widget.borderWidth ?? 1,
              )
            : (widget.style == ModernCardStyle.glass
                  ? Border.all(color: Colors.white.withOpacity(0.2), width: 1)
                  : null),
        boxShadow: _shadows,
      ),
      child: widget.child,
    );

    // Apply glassmorphism blur effect
    if (widget.style == ModernCardStyle.glass) {
      cardContent = ClipRRect(
        borderRadius: DesignTokens.borderRadiusLg,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: cardContent,
        ),
      );
    }

    // Add hover and tap animations
    if (widget.onTap != null) {
      return MouseRegion(
        onEnter: (_) {
          setState(() => _isHovered = true);
          _controller.forward();
        },
        onExit: (_) {
          setState(() => _isHovered = false);
          _controller.reverse();
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: ScaleTransition(scale: _scaleAnimation, child: cardContent),
        ),
      );
    }

    return cardContent;
  }
}
