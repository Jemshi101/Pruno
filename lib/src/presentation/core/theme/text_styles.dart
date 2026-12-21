import 'package:flutter/material.dart';

class TextStyles {
  TextStyles._();

  static const kRoboto = "Roboto";

  static TextTheme _theme(BuildContext context) => Theme.of(context).textTheme;

  static TextStyle? headline(BuildContext context) =>
      _theme(context).headlineSmall?.copyWith(fontFamily: kRoboto);

  static TextStyle? titleLarge(BuildContext context) =>
      _theme(context).titleLarge?.copyWith(fontFamily: kRoboto);

  static TextStyle? titleMedium(BuildContext context) =>
      _theme(context).titleMedium?.copyWith(fontFamily: kRoboto);

  static TextStyle? titleSmall(BuildContext context) =>
      _theme(context).titleSmall?.copyWith(fontFamily: kRoboto);

  static TextStyle? bodyRegular(BuildContext context) =>
      _theme(context).bodyMedium?.copyWith(fontFamily: kRoboto);

  static TextStyle? bodySmall(BuildContext context) =>
      _theme(context).bodySmall?.copyWith(fontFamily: kRoboto);

  static TextStyle? labelLarge(BuildContext context) =>
      _theme(context).labelLarge?.copyWith(fontFamily: kRoboto);

  static TextStyle? labelMedium(BuildContext context) =>
      _theme(context).labelMedium?.copyWith(fontFamily: kRoboto);

  static TextStyle? labelSmall(BuildContext context) =>
      _theme(context).labelSmall?.copyWith(fontFamily: kRoboto);

  static TextStyle? monoSmall(BuildContext context) =>
      _theme(context).bodySmall?.copyWith(fontFamily: 'monospace');

  static TextStyle? error(BuildContext context) =>
      bodyRegular(context)
          ?.copyWith(color: Theme.of(context).colorScheme.error);
}
