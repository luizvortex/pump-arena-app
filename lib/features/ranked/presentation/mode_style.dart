import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../pose/domain/exercise.dart';

/// Cada exercício é um modo da ranqueada, com a sua cor.
extension ModeStyle on Exercise {
  Color get color => switch (this) {
    Exercise.pushUp => AppColors.ice,
    Exercise.sitUp => AppColors.violet,
    Exercise.squat => AppColors.jade,
  };

  /// Com a primeira letra maiúscula.
  String get title => '${singular[0].toUpperCase()}${singular.substring(1)}';
}
