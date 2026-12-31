import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

/// Label kolom formulir dengan tanda wajib merah.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false, this.trailing});
  final String text;
  final bool required;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final label = Text.rich(TextSpan(style: AppText.labelLg, children: [
      TextSpan(text: text),
      if (required) TextSpan(text: ' *', style: AppText.labelLg.c(AppColors.error)),
    ]));
    if (trailing == null) return label;
    return Row(children: [Expanded(child: label), trailing!]);
  }
}

/// Kotak isian (`min-h-[48px] px-3.5 rounded-xl bg-surface-container-lowest border`).
class DesignInput extends StatelessWidget {
  const DesignInput({
    super.key,
    this.value,
    this.hint,
    this.radius = Rad.xl,
    this.minHeight = 48,
    this.prefix,
    this.suffix,
    this.maxLines = 1,
    this.keyboardType,
    this.fill = AppColors.surfaceContainerLowest,
    this.border = AppColors.fieldBorder,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.readOnly = false,
    this.onChanged,
    this.controller,
    this.obscure = false,
  });
  final TextEditingController? controller;

  /// Sembunyikan isi (kata sandi).
  final bool obscure;
  final String? value;
  final String? hint;
  final double radius;
  final double minHeight;
  final Widget? prefix;
  final Widget? suffix;
  final int maxLines;
  final TextInputType? keyboardType;
  final Color fill;
  final Color border;
  final TextStyle? style;
  final EdgeInsets padding;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => _FocusFrame(
        radius: radius,
        border: border,
        child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(radius)),
        child: Row(crossAxisAlignment: maxLines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
          if (prefix != null) ...[prefix!, const SizedBox(width: 8)],
          Expanded(
            child: TextFormField(
              controller: controller,
              initialValue: controller == null ? value : null,
              maxLines: maxLines,
              minLines: maxLines > 1 ? maxLines : null,
              keyboardType: keyboardType,
              readOnly: readOnly,
              obscureText: obscure,
              onChanged: onChanged,
              style: style ?? AppText.bodyMd,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: (style ?? AppText.bodyMd).c(AppColors.onSurfaceVariant),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (suffix != null) ...[const SizedBox(width: 8), suffix!],
        ]),
      ),
      );
}

/// Bingkai garis kolom isian: garis lembut, berubah ungu saat kolom aktif.
class _FocusFrame extends StatefulWidget {
  const _FocusFrame({required this.child, required this.radius, required this.border});
  final Widget child;
  final double radius;
  final Color border;
  @override
  State<_FocusFrame> createState() => _FocusFrameState();
}

class _FocusFrameState extends State<_FocusFrame> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) => setState(() => _focused = f),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: _focused ? AppColors.primary : widget.border, width: _focused ? 1.5 : 1),
          ),
          child: widget.child,
        ),
      );
}

/// Label + isian, jarak 6px (`flex flex-col gap-1.5`).
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.required = false, this.gap = 6, this.trailing, this.helper});
  final String label;
  final Widget child;
  final bool required;
  final double gap;
  final Widget? trailing;
  final String? helper;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FieldLabel(label, required: required, trailing: trailing),
        SizedBox(height: gap),
        child,
        if (helper != null) ...[const SizedBox(height: 4), Text(helper!, style: AppText.labelSm.c(AppColors.onSurfaceVariant))],
      ]);
}

/// Kotak centang persegi bergaya desain (`w-5 h-5 rounded-sm`).
class DesignCheckbox extends StatelessWidget {
  const DesignCheckbox({super.key, required this.value, this.radius = Rad.sm / 2});
  final bool value;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: value ? AppColors.primary : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(radius),
          border: value ? null : Border.all(color: AppColors.outline),
        ),
        child: value ? const Ic(Symbols.check, size: 16, color: AppColors.onPrimary, weight: 700) : null,
      );
}

/// Baris centang dengan teks panjang.
class CheckLine extends StatelessWidget {
  const CheckLine({super.key, required this.value, required this.onChanged, required this.child, this.gap = 10});
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;
  final double gap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 2), child: DesignCheckbox(value: value)),
            SizedBox(width: gap),
            Expanded(child: child),
          ]),
        ),
      );
}

/// Tombol radio bulat bergaya desain.
class DesignRadio extends StatelessWidget {
  const DesignRadio({super.key, required this.selected, this.size = 20});
  final bool selected;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? AppColors.primary : AppColors.outline, width: selected ? 6 : 1.5), color: AppColors.surfaceContainerLowest),
      );
}

/// Kotak pilihan (`<select>`) bergaya desain: rounded-md, border outline-variant.
class DesignSelect extends StatelessWidget {
  const DesignSelect({super.key, required this.options, required this.value, required this.onChanged, this.radius = Rad.md, this.minHeight = 48, this.fill = AppColors.surfaceContainerLowest, this.style});
  final List<String> options;
  final int value;
  final ValueChanged<int> onChanged;
  final double radius;
  final double minHeight;
  final Color fill;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.only(left: 14, right: 10),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(radius), border: Border.all(color: AppColors.fieldBorder)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            isExpanded: true,
            style: style ?? AppText.bodyMd,
            icon: const Ic(Symbols.expand_more, size: 20, color: AppColors.onSurface),
            dropdownColor: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(Rad.md),
            items: [for (var i = 0; i < options.length; i++) DropdownMenuItem(value: i, child: Text(options[i], overflow: TextOverflow.ellipsis))],
            onChanged: (v) => onChanged(v ?? value),
          ),
        ),
      );
}

/// Kotak centang 20px (`w-5 h-5 rounded text-primary`).
class DesignCheck extends StatelessWidget {
  const DesignCheck(this.value, {super.key});
  final bool value;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: value ? AppColors.primary : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(6),
          border: value ? null : Border.all(color: AppColors.outline),
        ),
        child: value ? const Ic(Symbols.check, size: 16, color: AppColors.onPrimary, weight: 700) : null,
      );
}
