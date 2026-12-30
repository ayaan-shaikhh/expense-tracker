// Shared building blocks used across every screen.

import 'package:flutter/material.dart';

/// Title row at the top of each bottom-nav tab.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const ScreenHeader({super.key, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.displayMedium),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Sentence-case label above a field or group.
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface.withOpacity(0.6),
      ),
    );
  }
}

/// Tinted rounded square holding an icon, or a person's initial.
class IconBadge extends StatelessWidget {
  final IconData? icon;
  final String? text;
  final Color color;
  final double size;

  const IconBadge({super.key, this.icon, this.text, required this.color, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: icon != null
          ? Icon(icon, color: color, size: size * 0.5)
          : Text(text ?? '', style: TextStyle(color: color, fontSize: size * 0.4, fontWeight: FontWeight.w700)),
    );
  }
}

/// Large centred amount field.
class AmountInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final Color? symbolColor;
  final FormFieldValidator<String>? validator;

  const AmountInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.autofocus = false,
    this.symbolColor,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('₹', style: theme.textTheme.displayLarge?.copyWith(color: symbolColor ?? theme.colorScheme.onSurface)),
              const SizedBox(width: 8),
              Flexible(
                child: IntrinsicWidth(
                  child: TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: theme.textTheme.displayLarge?.copyWith(color: theme.colorScheme.onSurface),
                    decoration: const InputDecoration(
                      hintText: '0',
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    validator: validator,
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
        ],
      ),
    );
  }
}

/// Full-width main action of a form.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  const PrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(label),
      ),
    );
  }
}
