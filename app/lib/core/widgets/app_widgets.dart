import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ── Botão principal grande ─────────────────────────────────────
class AppButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final Color? foreground;
  final VoidCallback? onTap;
  final bool loading;
  final double? height;

  const AppButton({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.foreground,
    this.onTap,
    this.loading = false,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        width: double.infinity,
        height: height ?? 60,
        child: ElevatedButton(
          onPressed: loading ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? AppColors.primary,
            foregroundColor: foreground ?? Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          child: loading
              ? const SizedBox(
                  width: 24, height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 24), const SizedBox(width: 10)],
                    Text(label),
                  ],
                ),
        ),
      ),
    );
  }
}

// ── Card genérico ──────────────────────────────────────────────
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;
  final double borderRadius;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.backgroundColor,
    this.onTap,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor ?? theme.cardTheme.color,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: borderColor ?? AppColors.border,
            width: borderColor != null ? 1.5 : 0.8,
          ),
        ),
        child: child,
      ),
    );
  }
}

// ── Bolha da IA ────────────────────────────────────────────────
class AIBubble extends StatelessWidget {
  final String text;
  const AIBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38, height: 38,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16, color: AppColors.primaryDark, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Badge de status ────────────────────────────────────────────
class StatusBadge extends StatelessWidget {
  final String label;
  final Color bg, fg;
  final IconData? icon;

  const StatusBadge({super.key, required this.label, required this.bg, required this.fg, this.icon});

  factory StatusBadge.done({String label = 'Feito'}) => StatusBadge(
      label: label, bg: AppColors.successLight, fg: AppColors.success, icon: Icons.check_circle_outline);

  factory StatusBadge.pending({String label = 'Pendente'}) => StatusBadge(
      label: label, bg: AppColors.warningLight, fg: AppColors.warning, icon: Icons.schedule);

  factory StatusBadge.late({String label = 'Atrasado'}) => StatusBadge(
      label: label, bg: AppColors.errorLight, fg: AppColors.error, icon: Icons.warning_amber_outlined);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg)),
        ],
      ),
    );
  }
}

// ── Header azul ────────────────────────────────────────────────
class BlueHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? extra;
  final bool showBack;
  final List<Widget>? trailing;

  const BlueHeader({
    super.key, required this.title,
    this.subtitle, this.extra, this.showBack = false, this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 20, right: 20, bottom: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack)
            GestureDetector(
              onTap: () => context.pop(),
              child: const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.arrow_back_ios, color: Colors.white, size: 18),
                  Text('Voltar', style: TextStyle(color: Colors.white, fontSize: 15)),
                ]),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
              if (trailing != null) ...trailing!,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: const TextStyle(fontSize: 14, color: Colors.white70)),
          ],
          if (extra != null) ...[const SizedBox(height: 14), extra!],
        ],
      ),
    );
  }
}

// ── Campo de texto com label ───────────────────────────────────
class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final int? maxLines;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final void Function(String)? onSubmitted;

  const AppTextField({
    super.key, required this.label, required this.controller,
    this.hint, this.keyboardType = TextInputType.text,
    this.obscureText = false, this.suffixIcon, this.maxLines = 1,
    this.validator, this.textInputAction, this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          maxLines: maxLines,
          validator: validator,
          textInputAction: textInputAction,
          onFieldSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(hintText: hint, suffixIcon: suffixIcon),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Card de erro ────────────────────────────────────────────────
class ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const ErrorCard({super.key, required this.message, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 15, color: AppColors.error, height: 1.4)),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: const Icon(Icons.close, color: AppColors.error, size: 18),
            ),
        ],
      ),
    );
  }
}

// ── Avatar com iniciais ─────────────────────────────────────────
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final Color? color;

  const InitialsAvatar({super.key, required this.name, this.radius = 24, this.color});

  String get _initials {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return name.substring(0, name.length.clamp(0, 2)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: color ?? AppColors.primary,
      child: Text(_initials,
          style: TextStyle(color: Colors.white, fontSize: radius * 0.7, fontWeight: FontWeight.w500)),
    );
  }
}

// ── Label de seção ──────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String label;
  final EdgeInsets? padding;

  const SectionLabel(this.label, {super.key, this.padding});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(label.toUpperCase(),
          style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600,
              color: AppColors.textSecondary, letterSpacing: 0.8)),
    );
  }
}

// ── Shimmer de carregamento ────────────────────────────────────
class LoadingCard extends StatelessWidget {
  final double height;
  const LoadingCard({super.key, this.height = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}
