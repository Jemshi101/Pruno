import 'package:flutter/material.dart';
import 'package:pruno/src/presentation/core/theme/colors.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';

ThemeData getAppThemeData(Brightness brightness) {
  return ThemeData(
    colorSchemeSeed: AppColors.primary,
    brightness: brightness,
    fontFamily: TextStyles.kRoboto,
    visualDensity: VisualDensity.standard,
  );
}
