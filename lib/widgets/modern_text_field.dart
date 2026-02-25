import 'package:flutter/material.dart';
import 'dart:ui';
import '../utils/design_tokens.dart';

class ModernTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixIconTap;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int? maxLines;
  final bool enabled;
  final bool useGlassmorphism;

  const ModernTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconTap,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
    this.enabled = true,
    this.useGlassmorphism = false,
  });

  @override
  State<ModernTextField> createState() => _ModernTextFieldState();
}

class _ModernTextFieldState extends State<ModernTextField>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _borderAnimation;
  late Animation<double> _glowAnimation;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DesignTokens.durationNormal,
    );
    _borderAnimation = Tween<double>(
      begin: 2.0,
      end: 2.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _glowAnimation = Tween<double>(
      begin: 0.0,
      end: 15.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        setState(() => _isFocused = focused);
        if (focused) {
          _controller.forward();
        } else {
          _controller.reverse();
        }
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              borderRadius: DesignTokens.borderRadiusLg,
              color: widget.useGlassmorphism
                  ? Colors.white.withOpacity(0.1)
                  : DesignTokens.gray50,
              border: Border.all(
                color: _isFocused
                    ? DesignTokens.primaryMain
                    : DesignTokens.gray300,
                width: _borderAnimation.value,
              ),
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: DesignTokens.primaryMain.withOpacity(0.2),
                        blurRadius: _glowAnimation.value,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : DesignTokens.shadowSm,
            ),
            child: widget.useGlassmorphism
                ? ClipRRect(
                    borderRadius: DesignTokens.borderRadiusLg,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: _buildTextField(),
                    ),
                  )
                : _buildTextField(),
          );
        },
      ),
    );
  }

  Widget _buildTextField() {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      enabled: widget.enabled,
      style: DesignTokens.bodyMedium.copyWith(
        color: widget.useGlassmorphism ? Colors.white : DesignTokens.gray800,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        labelStyle: DesignTokens.labelMedium.copyWith(
          color: _isFocused
              ? DesignTokens.primaryMain
              : (widget.useGlassmorphism
                    ? Colors.white.withOpacity(0.7)
                    : DesignTokens.gray600),
          fontWeight: FontWeight.w500,
        ),
        hintStyle: DesignTokens.bodySmall.copyWith(
          color: widget.useGlassmorphism
              ? Colors.white.withOpacity(0.5)
              : DesignTokens.gray400,
        ),
        prefixIcon: widget.prefixIcon != null
            ? Icon(
                widget.prefixIcon,
                color: _isFocused
                    ? DesignTokens.primaryMain
                    : (widget.useGlassmorphism
                          ? Colors.white.withOpacity(0.7)
                          : DesignTokens.gray600),
                size: 22,
              )
            : null,
        suffixIcon: widget.suffixIcon != null
            ? IconButton(
                icon: Icon(
                  widget.suffixIcon,
                  color: widget.useGlassmorphism
                      ? Colors.white.withOpacity(0.7)
                      : DesignTokens.gray600,
                  size: 22,
                ),
                onPressed: widget.onSuffixIconTap,
              )
            : null,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        errorStyle: DesignTokens.labelSmall.copyWith(
          color: DesignTokens.error,
          fontWeight: FontWeight.w500,
        ),
      ),
      validator: widget.validator,
    );
  }
}
