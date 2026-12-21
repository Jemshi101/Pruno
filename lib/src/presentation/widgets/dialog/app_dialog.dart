import 'package:flutter/material.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';

///Returns true if Positive Button clicked, false otherwise
Future<bool?> openAppDialog(
  BuildContext context, {
  String? title,
  String? content,
  Widget? child,
  IconData? icon,
  String? positiveButtonText,
  String? negativeButtonText,
  bool isDestructive = false,
  bool useRootNavigator = true,
}) {
  assert(title != null || child != null);
  return showDialog<bool>(
    context: context,
    useRootNavigator: useRootNavigator,
    builder: (currentContext) {
      return AlertDialog(
        icon: icon != null ? Icon(icon) : null,
        title: title != null
            ? Text(
                title,
                style: TextStyles.titleLarge(context),
              )
            : null,
        content: content != null || child != null
            ? _getContent(context, content, child)
            : null,
        actions: <Widget>[
          if (negativeButtonText != null)
            TextButton(
              onPressed: () => Navigator.pop(currentContext, false),
              child: Text(negativeButtonText),
            ),
          if (positiveButtonText != null)
            FilledButton(
              style: isDestructive
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                    )
                  : null,
              onPressed: () => Navigator.pop(currentContext, true),
              child: Text(positiveButtonText),
            ),
        ],
      );
    },
  );
}

Widget _getContent(BuildContext context, String? content, Widget? child) {
  return SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (content != null)
          Text(
            content,
            style: TextStyles.bodyRegular(context),
          ),
        ?child,
      ],
    ),
  );
}
