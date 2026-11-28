import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/primary_button.dart';

/// Feuille de saisie d'un nombre (durée, nombre de questions) : l'enseignant
/// tape la valeur qu'il veut, ajuste avec − / +, ou touche un raccourci.
/// Renvoie la valeur validée, ou null si la feuille est fermée.
Future<int?> showNumberPicker(
  BuildContext context, {
  required String title,
  required int value,
  required int min,
  required int max,
  required String Function(int) unit,
  List<int> presets = const [],
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    builder: (_) => _NumberPicker(title: title, value: value, min: min, max: max, unit: unit, presets: presets),
  );
}

class _NumberPicker extends StatefulWidget {
  const _NumberPicker({
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.presets,
  });

  final String title;
  final int value;
  final int min;
  final int max;
  final String Function(int) unit;
  final List<int> presets;

  @override
  State<_NumberPicker> createState() => _NumberPickerState();
}

class _NumberPickerState extends State<_NumberPicker> {
  late final _controller = TextEditingController(text: '${widget.value}');

  int? get _value => int.tryParse(_controller.text);
  bool get _valid => _value != null && _value! >= widget.min && _value! <= widget.max;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _set(int value) {
    final text = '${value.clamp(widget.min, widget.max)}';
    setState(
      () => _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
  }

  void _submit() {
    if (_valid) Navigator.pop(context, _value);
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return Padding(
      // Le clavier ne recouvre pas la saisie.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: AppText.bold(17), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(
                'Entre ${widget.min} et ${widget.max}',
                style: AppText.regular(12, color: AppColors.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StepButton(
                    icon: AppIcons.minus,
                    tooltip: 'Moins',
                    onPressed: value != null && value > widget.min ? () => _set(value - 1) : null,
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                      style: AppText.bold(34),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  _StepButton(
                    icon: AppIcons.plus,
                    tooltip: 'Plus',
                    onPressed: value == null || value < widget.max ? () => _set((value ?? widget.min - 1) + 1) : null,
                  ),
                ],
              ),
              Text(
                _valid ? widget.unit(value!) : 'Valeur entre ${widget.min} et ${widget.max}',
                style: AppText.medium(12, color: _valid ? AppColors.muted : AppColors.danger),
                textAlign: TextAlign.center,
              ),
              if (widget.presets.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in widget.presets)
                      ChoiceChip(
                        label: Text('$p'),
                        selected: value == p,
                        showCheckmark: false,
                        onSelected: (_) => _set(p),
                        labelStyle: AppText.semibold(13, color: value == p ? Colors.white : AppColors.ink),
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.background,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(label: 'Valider', trailingIcon: null, onPressed: _valid ? _submit : null),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});

  final AppIcons icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(backgroundColor: AppColors.primarySoft),
      icon: AppIcon(icon, size: 20, color: onPressed == null ? AppColors.muted : AppColors.primary),
    );
  }
}
