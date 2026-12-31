// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flutter/widgets.dart';
import 'package:gap/gap.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/extensions/model/feed_detail_response.dart';
import 'package:grimity/presentation/feed_detail/views/feed_detail_comments.dart';
import 'package:grimity/presentation/feed_detail/widgets/feed_detail_actions.dart';
import 'package:grimity/presentation/feed_detail/widgets/feed_detail_content.dart';
import 'package:grimity/presentation/feed_detail/widgets/feed_detail_header.dart';
import 'package:grimity/presentation/feed_detail/widgets/feed_detail_images.dart';
import 'package:grimity/widgets/sliver_column.dart';
import 'package:pervice/pervice.dart';

/// 피드의 정보, 이미지, 본문과 댓글을 표시하는 상세 화면.
class FeedDetailArticle extends StatelessWidget {
  const new({
    super.key,
    required this.id,
    required this.service,
    required this.commentService,
  });

  final String id;
  final GetFeedsById service;
  final GetFeedComments commentService;

  @override
  Widget build(BuildContext context) {
    final data = service.data;

    // SHARED STATE
    final isLike = context.sharedStateOf(
      () => data.isLike,
      key: ValueKey('feed-${data.id}:is-like'),
    );

    final likeCount = context.sharedStateOf(
      () => data.likeCount.toInt(),
      key: ValueKey('feed-${data.id}:like-count'),
    );

    final commentCount = context.sharedStateOf(
      () => data.commentCount.toInt(),
      key: ValueKey('feed-${data.id}:comment-count'),
    );

    return SliverColumn(
      children: [
        // 상세 피드 헤더 표시
        FeedDetailHeader(service: service),
        const SliverGap(8),

        // 피드 이미지 목록 표시
        FeedDetailImages(
          imageUrls: data.cards,
          isMine: data.isMine,
          isRestricted: data.isRestricted,
        ),
        const SliverGap(20),

        // 안내 팝업을 닫은 후에도 열람 제한 상태 표시
        if (data.isRestricted) ...[
          SliverToBoxAdapter(
            child: GdsText(
              '19세 이상만 볼 수 있는 그림이에요',
              color: .textGrayNormal,
              style: .body1R,
            ),
          ),
          const SliverGap(12),
        ],

        // 피드 내용 표시
        FeedDetailContent(
          title: data.title,
          content: data.content,
          likeCount: likeCount.value,
          viewCount: data.viewCount.toInt(),
          createdAt: data.createdAt,
          tags: data.tags,
        ),
        const SliverGap(32),

        // 액션 버튼 표시
        FeedDetailActions(
          service: service,
          likeCount: likeCount,
          commentCount: commentCount,
          isLike: isLike,
        ),
        const SliverGap(32),

        // 댓글과 대댓글 목록 표시
        if (!data.isRestricted) ...[
          FeedDetailComments(
            id: id,
            authorId: data.author.id,
            commentService: commentService,
          ),
          const SliverGap(20),
        ],

        // 구분선 표시
        SliverToBoxAdapter(
          child: GdsDivider(variant: .secondary),
        ),
      ],
    );
  }
}
