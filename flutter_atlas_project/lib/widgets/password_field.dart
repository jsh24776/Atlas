import 'package:flutter/material.dart';

class AtlasPasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final String? Function(String?)? validator;
  final AutovalidateMode? autovalidateMode;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;
  final bool filled;
  final Color? fillColor;
  final InputBorder? border;

  const AtlasPasswordField({
    super.key,
    required this.controller,
    required this.labelText,
    this.hintText,
    this.prefixIcon,
    this.validator,
    this.autovalidateMode,
    this.onChanged,
    this.textInputAction,
    this.autofillHints,
    this.onFieldSubmitted,
    this.enabled = true,
    this.filled = false,
    this.fillColor,
    this.border,
  });

  @override
  State<AtlasPasswordField> createState() => _AtlasPasswordFieldState();
}

class _AtlasPasswordFieldState extends State<AtlasPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      enabled: widget.enabled,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode,
      onChanged: widget.onChanged,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onFieldSubmitted,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: widget.filled ? 14 : null,
      ),
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        prefixIcon: widget.prefixIcon != null
            ? Icon(widget.prefixIcon, size: 18)
            : null,
        filled: widget.filled,
        fillColor: widget.fillColor ??
            (widget.filled
                ? (isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7))
                : null),
        border: widget.border ??
            (widget.filled
                ? OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  )
                : InputBorder.none),
        suffixIcon: IconButton(
          tooltip: _obscured ? 'Show password' : 'Hide password',
          icon: Icon(
            _obscured ? Icons.visibility : Icons.visibility_off,
            size: 20,
          ),
          onPressed: () => setState(() => _obscured = !_obscured),
        ),
      ),
    );
  }
}

