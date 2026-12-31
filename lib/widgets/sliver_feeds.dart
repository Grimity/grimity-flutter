// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:dynamic_height_list_view/dynamic_height_view.dart';
import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/widgets/app_album.dart';

/// 인덱스에 해당하는 피드 데이터를 반환하는 빌더.
typedef SliverFeedBuilder = AppAlbum Function(
  BuildContext context,
  int index,
);

/// 피드 카드를 동적 높이의 그리드로 표시하는 슬리버.
class SliverFeeds extends StatelessWidget {
  const new({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final SliverFeedBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverDynamicHeightGridView(
      crossAxisCount: context.feedGridCrossAxisCount,
      crossAxisSpacing: 16,
      mainAxisSpacing: context.whenDevice(
        mobile: 24,
        tablet: 40,
      ),
      itemCount: itemCount,
      builder: itemBuilder,
    );
  }
}
