import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum _TagTone { primary, success, warning, onPrimary }

/// Petite étiquette arrondie (« À FAIRE », « OUVERT », « BROUILLON », « 01 »…).
/// Les couleurs suivent le thème actif (clair ou sombre).
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.background, this.foreground, this.padding = 6, this.radius = 8})
    : _tone = _TagTone.primary;

  const Tag.success(this.label, {super.key})
    : _tone = _TagTone.success,
      background = null,
      foreground = null,
      padding = 6,
      radius = 8;

  const Tag.warning(this.label, {super.key})
    : _tone = _TagTone.warning,
      background = null,
      foreground = null,
      padding = 6,
      radius = 8;

  /// Sur une carte violette : fond blanc, texte violet.
  const Tag.onPrimary(this.label, {super.key})
    : _tone = _TagTone.onPrimary,
      background = null,
      foreground = null,
      padding = 6,
      radius = 8;

  final String label;
  final Color? background;
  final Color? foreground;
  final double padding;
  final double radius;
  final _TagTone _tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (_tone) {
      _TagTone.primary => (background ?? AppColors.primarySoft, foreground ?? AppColors.primary),
      _TagTone.success => (AppColors.successSoft, AppColors.success),
      _TagTone.warning => (AppColors.warningSoft, AppColors.warning),
      _TagTone.onPrimary => (Colors.white, AppColors.primary),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Text(label, style: AppText.semibold(11, color: fg)),
      ),
    );
  }
}
