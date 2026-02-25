import 'package:flutter/material.dart';
import '../utils/design_tokens.dart';
import '../utils/app_gradients.dart';

enum StatusBadgeSize { small, medium, large }

class StatusBadge extends StatefulWidget {
  final String text;
  final StatusBadgeSize size;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;
  final bool animated;

  const StatusBadge({
    super.key,
    required this.text,
    this.size = StatusBadgeSize.medium,
    this.gradient,
    this.backgroundColor,
    this.textColor,
    this.icon,
    this.animated = false,
  });

  // Convenience constructors for common statuses
  factory StatusBadge.success({
    required String text,
    StatusBadgeSize size = StatusBadgeSize.medium,
    IconData? icon,
    bool animated = false,
  }) {
    return StatusBadge(
      text: text,
      size: size,
      gradient: AppGradients.statusCompleted,
      textColor: Colors.white,
      icon: icon ?? Icons.check_circle,
      animated: animated,
    );
  }

  factory StatusBadge.warning({
    required String text,
    StatusBadgeSize size = StatusBadgeSize.medium,
    IconData? icon,
    bool animated = false,
  }) {
    return StatusBadge(
      text: text,
      size: size,
      gradient: AppGradients.statusInProgress,
      textColor: Colors.white,
      icon: icon ?? Icons.warning_amber,
      animated: animated,
    );
  }

  factory StatusBadge.error({
    required String text,
    StatusBadgeSize size = StatusBadgeSize.medium,
    IconData? icon,
    bool animated = false,
  }) {
    return StatusBadge(
      text: text,
      size: size,
      backgroundColor: DesignTokens.error,
      textColor: Colors.white,
      icon: icon ?? Icons.error,
      animated: animated,
    );
  }

  factory StatusBadge.info({
    required String text,
    StatusBadgeSize size = StatusBadgeSize.medium,
    IconData? icon,
    bool animated = false,
  }) {
    return StatusBadge(
      text: text,
      size: size,
      gradient: AppGradients.statusNew,
      textColor: Colors.white,
      icon: icon ?? Icons.info,
      animated: animated,
    );
  }

  @override
  State<StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<StatusBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    if (widget.animated) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _fontSize {
    switch (widget.size) {
      case StatusBadgeSize.small:
        return 11;
      case StatusBadgeSize.medium:
        return 12;
      case StatusBadgeSize.large:
        return 14;
    }
  }

  double get _iconSize {
    switch (widget.size) {
      case StatusBadgeSize.small:
        return 14;
      case StatusBadgeSize.medium:
        return 16;
      case StatusBadgeSize.large:
        return 18;
    }
  }

  EdgeInsets get _padding {
    switch (widget.size) {
      case StatusBadgeSize.small:
        return const EdgeInsets.symmetric(horizontal: 8, vertical: 4);
      case StatusBadgeSize.medium:
        return const EdgeInsets.symmetric(horizontal: 12, vertical: 6);
      case StatusBadgeSize.large:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 8);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget badge = Container(
      padding: _padding,
      decoration: BoxDecoration(
        gradient: widget.gradient,
        color: widget.gradient == null ? widget.backgroundColor : null,
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        boxShadow: [
          BoxShadow(
            color: (widget.backgroundColor ?? DesignTokens.primaryMain)
                .withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(
              widget.icon,
              size: _iconSize,
              color: widget.textColor ?? Colors.white,
            ),
            SizedBox(width: DesignTokens.space4),
          ],
          Text(
            widget.text,
            style: DesignTokens.labelSmall.copyWith(
              fontSize: _fontSize,
              color: widget.textColor ?? Colors.white,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );

    if (widget.animated) {
      return ScaleTransition(scale: _pulseAnimation, child: badge);
    }

    return badge;
  }
}
