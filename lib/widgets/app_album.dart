// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/app/app_use_case.dart';
import 'package:grimity/app/app_user.dart';
import 'package:grimity/presentation/feed_detail/pages/feed_detail_page.dart';
import 'package:pervice/pervice.dart';

/// 피드 정보와 좋아요 상태를 앨범 카드로 표시하는 위젯.
class AppAlbum extends StatelessWidget {
  const new({
    super.key,
    required this.id,
    required this.thumbnail,
    required this.title,
    required this.nickname,
    this.rank,
    required this.likeCount,
    required this.viewCount,
    required this.isLike,
    required this.isRestricted,
  });

  final String id;
  final String thumbnail;
  final String title;
  final String nickname;
  final int? rank;
  final int likeCount;
  final int viewCount;
  final bool isLike;
  final bool isRestricted;

  @override
  Widget build(BuildContext context) {
    // SHARED STATE
    final isLike = context.sharedStateOf(
      () => this.isLike,
      key: ValueKey('feed-$id:is-like'),
    );

    final likeCount = context.sharedStateOf(
      () => this.likeCount,
      key: ValueKey('feed-$id:like-count'),
    );

    final viewCount = context.sharedStateOf(
      () => this.viewCount,
      key: ValueKey('feed-$id:view-count'),
    );

    // 본인이 작성한 피드인지 여부.
    final isMine = nickname == profile.name;

    // 사용자가 좋아요 버튼을 누를 경우.
    void onLike(bool value) {
      AppUseCase.likeFeed(
        context,
        id: id,
        value: value,
        isLike: isLike,
        likeCount: likeCount,
      );
    }

    return GdsAlbum(
      image: thumbnail.toImage(),
      title: title,
      nickname: nickname,
      likeCount: likeCount.value,
      viewCount: viewCount.value,
      like: isLike.value,
      rank: rank,
      onTap: () {
        // 피드 상세 페이지로 이동.
        context.push(FeedDetailPage(id: id));
      },
      onLike: isMine || isRestricted ? null : onLike,
    );
  }
}
