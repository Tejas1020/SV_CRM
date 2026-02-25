import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/design_tokens.dart';
import '../utils/app_gradients.dart';

enum ModernButtonSize { small, medium, large }

enum ModernButtonStyle { primary, secondary, outline, ghost }

class ModernButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final ModernButtonSize size;
  final ModernButtonStyle style;
  final IconData? icon;
  final bool isLoading;
  final bool fullWidth;
  final Gradient? customGradient;

  const ModernButton({
    super.key,
    required this.text,
    this.onPressed,
    this.size = ModernButtonSize.medium,
    this.style = ModernButtonStyle.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
    this.customGradient,
  });

  @override
  State<ModernButton> createState() => _ModernButtonState();
}

class _ModernButtonState extends State<ModernButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DesignTokens.durationFast,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _height {
    switch (widget.size) {
      case ModernButtonSize.small:
        return 40;
      case ModernButtonSize.medium:
        return 50;
      case ModernButtonSize.large:
        return 60;
    }
  }

  double get _fontSize {
    switch (widget.size) {
      case ModernButtonSize.small:
        return 13;
      case ModernButtonSize.medium:
        return 15;
      case ModernButtonSize.large:
        return 16;
    }
  }

  double get _iconSize {
    switch (widget.size) {
      case ModernButtonSize.small:
        return 16;
      case ModernButtonSize.medium:
        return 18;
      case ModernButtonSize.large:
        return 20;
    }
  }

  double get _borderRadius {
    switch (widget.size) {
      case ModernButtonSize.small:
        return DesignTokens.radiusMd;
      case ModernButtonSize.medium:
        return DesignTokens.radiusLg;
      case ModernButtonSize.large:
        return DesignTokens.radiusXl;
    }
  }

  EdgeInsets get _padding {
    switch (widget.size) {
      case ModernButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 8);
      case ModernButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 12);
      case ModernButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 16);
    }
  }

  Gradient get _gradient {
    if (widget.customGradient != null) return widget.customGradient!;

    switch (widget.style) {
      case ModernButtonStyle.primary:
        return AppGradients.modernPrimary;
      case ModernButtonStyle.secondary:
        return AppGradients.modernAccent;
      case ModernButtonStyle.outline:
      case ModernButtonStyle.ghost:
        return AppGradients.modernPrimary;
    }
  }

  Color get _textColor {
    switch (widget.style) {
      case ModernButtonStyle.primary:
      case ModernButtonStyle.secondary:
        return Colors.white;
      case ModernButtonStyle.outline:
      case ModernButtonStyle.ghost:
        return DesignTokens.primaryMain;
    }
  }

  List<BoxShadow> get _shadows {
    if (widget.style == ModernButtonStyle.ghost) return [];
    if (widget.style == ModernButtonStyle.outline) return DesignTokens.shadowSm;

    return [
      BoxShadow(
        color: DesignTokens.primaryMain.withOpacity(0.4),
        blurRadius: 20,
        offset: const Offset(0, 8),
        spreadRadius: 2,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null || widget.isLoading;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        height: _height,
        width: widget.fullWidth ? double.infinity : null,
        decoration: BoxDecoration(
          gradient:
              widget.style == ModernButtonStyle.outline ||
                  widget.style == ModernButtonStyle.ghost
              ? null
              : _gradient,
          borderRadius: BorderRadius.circular(_borderRadius),
          border: widget.style == ModernButtonStyle.outline
              ? Border.all(width: 2, color: DesignTokens.primaryMain)
              : null,
          boxShadow: isDisabled ? [] : _shadows,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isDisabled
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    widget.onPressed?.call();
                  },
            onTapDown: isDisabled ? null : (_) => _controller.forward(),
            onTapUp: isDisabled ? null : (_) => _controller.reverse(),
            onTapCancel: isDisabled ? null : () => _controller.reverse(),
            borderRadius: BorderRadius.circular(_borderRadius),
            child: Padding(
              padding: _padding,
              child: Center(
                child: widget.isLoading
                    ? SizedBox(
                        width: _iconSize,
                        height: _iconSize,
                        child: CircularProgressIndicator(
                          color: _textColor,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(
                              widget.icon,
                              size: _iconSize,
                              color: _textColor,
                            ),
                            SizedBox(width: DesignTokens.space8),
                          ],
                          Text(
                            widget.text,
                            style: DesignTokens.labelLarge.copyWith(
                              fontSize: _fontSize,
                              color: _textColor,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
