// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';

/// 확인 버튼만 있는 안내 팝업을 표시합니다.
Future<bool?> showNoticeAlert(
  BuildContext context, {
  required String title,
  required String description,
}) async {
  return GdsAlert.show<bool>(
    context,
    builder: (context) {
      return GdsAlert(
        title: title,
        description: description,
        primaryButton: .new(
          label: '확인',
          onTap: () => context.pop(true),
        ),
      );
    },
  );
}
