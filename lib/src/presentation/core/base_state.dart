import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pruno/generated/l10n.dart';
import 'package:pruno/src/application/core/base_bloc.dart';
import 'package:pruno/src/presentation/core/theme/text_styles.dart';
import 'package:pruno/src/presentation/widgets/dialog/app_dialog.dart';
import 'package:pruno/src/utils/string_utils.dart';
import 'package:tuple/tuple.dart';

abstract class BaseState<T extends StatefulWidget> extends State<T> {
  final _subscriptions = <StreamSubscription<dynamic>>[];

  /// Shows [bloc]'s messages and dialog messages while this page is mounted.
  void listenToMessages(BaseBloc bloc) {
    _subscriptions
      ..add(bloc.message.listen(showMessage))
      ..add(bloc.dialogMessage.listen(showMessageDialog));
  }

  /// Keeps [subscription] until this page is disposed.
  void addSubscription(StreamSubscription<dynamic> subscription) =>
      _subscriptions.add(subscription);

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }

  void showMessage(Tuple2<String, int> value) {
    if (StringUtils.isNotNullAndEmpty(value.item1) && mounted) {
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value.item1,
            style: TextStyles.bodyRegular(context)!.copyWith(
              color: colors.onPrimary,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: value.item2),
          backgroundColor: colors.primary,
        ),
      );
    }
  }

  void showShortMessage(String value) {
    showMessage(Tuple2(value, 3));
  }

  void showMessageDialog(String value) {
    if (StringUtils.isNotNullAndEmpty(value) && mounted) {
      openAppDialog(
        context,
        icon: Icons.error_outline,
        title: value,
        positiveButtonText: S.current.btnOk,
      );
    }
  }
}
