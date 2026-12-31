// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flutter/widgets.dart';
import 'package:gap/gap.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/app/app_use_case.dart';
import 'package:grimity/presentation/feed_detail/pages/feed_detail_page.dart';
import 'package:grimity/presentation/following_feed/widgets/following_feed_carousel.dart';
import 'package:grimity/presentation/following_feed/widgets/following_feed_comment.dart';
import 'package:grimity/presentation/navigation/navigation_page.dart';
import 'package:grimity/presentation/profile/pages/profile_page.dart';
import 'package:grimity/presentation/report/screens/report_screen.dart';
import 'package:pervice/pervice.dart';

/// 팔로우한 작가의 피드를 이미지, 본문과 댓글을 포함하여 이를 목록으로 표시하는 위젯.
class FollowingFeeds extends StatelessWidget {
  const new({
    super.key,
    required this.service,
  });

  final LoadMoreService<FollowingFeedsResponse> service;

  /// 팔로잉 피드를 불러오는 동안 표시할 임시 데이터.
  static final placeholder = [
    FollowingFeedsResponse(
      feeds: List.generate(10, (_) {
        return .new(
          id: '',
          title: 'Placeholder',
          thumbnail: '',
          likeCount: 0,
          viewCount: 0,
          isAdult: false,
          isRestricted: false,
          author: .new(id: '', name: 'Placeholder', url: ''),
          isLike: false,
          cards: [''],
          tags: [],
          isSave: false,
          content: 'Placeholder',
          commentCount: 0,
          comment: null,
          createdAt: .now(),
        );
      }),
    ),
  ];

  /// 커서를 이용해 팔로잉 피드를 추가로 조회하는 서비스를 생성합니다.
  static LoadMoreService<FollowingFeedsResponse> createService() {
    return .new(
      builder: (cursor) => GetFeedsFollowing(cursor: cursor),
      cursorOf: (data) => data.nextCursor,
    );
  }

  @override
  Widget build(BuildContext context) {
    return service.sliver(
      placeholder: placeholder,
      builder: (data) {
        final feeds = data.expand((e) => e.feeds).toList();

        // 보여줄 수 있는 피드가 아예 없을 경우.
        if (feeds.isEmpty) {
          return SliverToBoxAdapter(
            child: GdsEmptyState(
              illust: .uploadSuccess,
              title: '팔로우한 작가가 없어요',
              description: '관심 있는 작가를 팔로우하고\n새로운 작품 소식을 받아보세요',
              action: .new(
                type: .solid,
                label: '인기 그림 보러가기',
                onTap: () {
                  // 랭킹 페이지로 이동.
                  NavigationPage.moveTo(context, 1);
                },
              ),
            ),
          );
        }

        return SliverList.separated(
          separatorBuilder: (_, _) => const Gap(24),
          itemCount: feeds.length,
          itemBuilder: (context, index) {
            final layerLink = context.useLayerLink();
            final feed = feeds[index];

            // SHARED STATE
            final isLike = context.sharedStateOf(
              () => feed.isLike,
              key: ValueKey('feed-${feed.id}:is-like'),
            );

            final likeCount = context.sharedStateOf(
              () => feed.likeCount.toInt(),
              key: ValueKey('feed-${feed.id}:like-count'),
            );

            final commentCount = context.sharedStateOf(
              () => feed.commentCount.toInt(),
              key: ValueKey('feed-${feed.id}:comment-count'),
            );

            // 팔로잉 피드 조회수 집계.
            if (feed.id.isNotEmpty) {
              context.stateOf(
                PutFeedsByIdView(id: feed.id).request,
                key: ValueKey(feed.id),
              );
            }

            return Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                // 작가 프로필 표시
                GdsUserItem.iconButton(
                  nickname: feed.author.name,
                  profile: feed.author.image?.toImage(),
                  actions: [
                    // 더보기 메뉴
                    .new(
                      icon: .dotmenuHorizontal,
                      layerLink: layerLink,
                      onTap: () => onMenu(context, layerLink, feed),
                    ),
                  ],
                  onUser: () {
                    // 해당 사용자의 프로필 페이지로 이동.
                    context.push(ProfilePage(url: feed.author.url));
                  },
                ),
                const Gap(8),

                // 제목 표시
                GdsText(
                  feed.title,
                  color: .textGrayBold,
                  style: context.whenDevice(
                    mobile: .title3,
                    tablet: .title2,
                  ),
                ),

                // 본문 표시
                if (feed.content.isNotEmpty) ...[
                  const Gap(12),

                  GdsExpandableText(
                    feed.content,
                    color: .textGrayBold,
                    style: .body1R,
                    maxLines: 3,
                  ),
                ],
                const Gap(20),

                // 이미지 표시
                FollowingFeedCarousel(
                  images: feed.cards.toImages(),
                  onTap: (value) {
                    // 피드 상세 페이지로 이동.
                    context.push(FeedDetailPage(id: feed.id));
                  },
                ),
                const Gap(12),

                Row(
                  spacing: 8,
                  children: [
                    // 좋아요 버튼 표시
                    if (!feed.isRestricted) ...[
                      GdsButton.text(
                        type: .borderless,
                        size: .lg,
                        variant: .assistive,
                        label: likeCount.value.compact,
                        leadingIcon: isLike.value ? .heartFill : .heart,
                        iconColor: isLike.value ? .statusNotification : null,
                        onTap: () {
                          AppUseCase.likeFeed(
                            context,
                            id: feed.id,
                            value: !isLike.value,
                            isLike: isLike,
                            likeCount: likeCount,
                          );
                        },
                      ),
                    ],

                    // 댓글 개수 표시
                    GdsButton.text(
                      type: .borderless,
                      size: .lg,
                      variant: .assistive,
                      label: commentCount.value.compact,
                      leadingIcon: .chatRound,
                    ),
                  ],
                ),

                // 주요 댓글 표시
                if (feed.comment != null) ...[
                  const Gap(12),

                  FollowingFeedComment(
                    profile: feed.comment!.writer.image?.toImage(),
                    content: feed.comment!.content,
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  /// 팔로잉 피드 항목의 더보기 메뉴를 엽니다.
  void onMenu(
    BuildContext context,
    LayerLink layerLink,
    FollowingFeedResponse feed,
  ) {
    GdsAdaptiveMenu.show(
      context,
      layerLink: layerLink,
      position: .right,
      builder: (context) {
        return .new(
          items: [
            .new(
              label: '신고하기',
              onTap: () {
                // 해당 피드의 신고 화면으로 이동.
                final screen = ReportScreen(refId: feed.id, refType: .feed);
                screen.pushReplacement(context);
              },
            ),
            .new(
              label: '유저 프로필로 이동',
              onTap: () {
                // 해당 작가의 프로필 페이지로 이동.
                context.pushReplacement(ProfilePage(url: feed.author.url));
              },
            ),
          ],
        );
      },
    );
  }
}
