// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flexible_horizontal_list_view/flexible_horizontal_list_view.dart';
import 'package:flutter/widgets.dart';
import 'package:gap/gap.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/app/app_use_case.dart';
import 'package:grimity/presentation/profile/pages/profile_page.dart';
import 'package:grimity/widgets/app_album.dart';
import 'package:pervice/pervice.dart';

/// 피드 작성자의 프로필과 관련된 피드 목록을 표시하는 화면.
class FeedDetailAuthor extends StatelessWidget {
  const new({
    super.key,
    required this.authorId,
    required this.authorName,
  });

  final String authorId;
  final String authorName;

  /// 작성자 프로필을 불러오는 동안 표시할 임시 데이터.
  static const userPlaceholder = UserProfileResponse(
    id: '',
    name: 'Placeholder',
    image: '',
    url: '',
    isBlocked: false,
    description: '',
    links: [],
    followerCount: 0,
    followingCount: 0,
    feedCount: 0,
    postCount: 0,
    isFollowing: false,
    isBlocking: false,
    albums: [],
  );

  /// 작성자의 피드를 불러오는 동안 표시할 임시 피드 데이터.
  static final feedPlaceholder = UserFeedsResponse(
    feeds: List.generate(10, (index) {
      return .new(
        id: '',
        title: 'Placeholder',
        thumbnail: '',
        likeCount: 0,
        viewCount: 0,
        isAdult: false,
        isPublic: true,
        isRestricted: false,
        cards: [],
        createdAt: .now(),
        commentCount: 0,
        isLike: false,
      );
    }),
  );

  @override
  Widget build(BuildContext context) {
    final userService = context.serviceOf(() => GetUsersById(id: authorId));
    final feedService = context.serviceOf(() => GetUsersByIdFeeds(id: authorId));

    return SliverToBoxAdapter(
      child: Column(
        spacing: 12,
        children: [
          // 작성자 프로필과 팔로우 버튼 표시
          userService.builder(
            placeholder: userPlaceholder,
            builder: (data) {
              // SHARED STATE
              final followerCount = context.sharedStateOf(
                () => data.followerCount.toInt(),
                key: ValueKey('user-${data.id}:follower-count'),
              );

              final isFollowing = context.sharedStateOf(
                () => data.isFollowing,
                key: ValueKey('user-${data.id}:is-following'),
              );

              return GdsUserItem.follow(
                followerCount: followerCount.value,
                followingCount: data.followingCount.toInt(),
                nickname: data.name,
                profile: data.image?.toImage(),
                onUser: () {
                  // 해당 사용자의 프로필 페이지로 이동.
                  context.push(ProfilePage(url: data.url));
                },
                actions: [
                  .new(
                    type: .outlined,
                    label: '작품 보기',
                    onTap: () {
                      // 해당 사용자의 프로필 페이지로 이동.
                      context.push(ProfilePage(url: data.url));
                    },
                  ),

                  // 팔로우 버튼 표시
                  .follow(
                    following: isFollowing.value,
                    onFollow: () {
                      AppUseCase.follow(
                        context,
                        id: authorId,
                        value: true,
                        isFollowing: isFollowing,
                        followerCount: followerCount,
                      );
                    },
                    onUnFollow: () {
                      AppUseCase.follow(
                        context,
                        id: authorId,
                        value: false,
                        isFollowing: isFollowing,
                        followerCount: followerCount,
                      );
                    },
                  ),
                ],
              );
            },
          ),

          // 작성자의 다른 작품 목록 표시
          feedService.builder(
            placeholder: feedPlaceholder,
            builder: (data) {
              final feeds = data.feeds;

              // 극히 예외적으로 작성자의 피드가 아예 없는 경우.
              if (feeds.isEmpty) {
                return SizedBox.shrink();
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  // 작품 카드의 너비를 피드 그리드의 열 개수와 간격에 맞춤.
                  final maxWidth = constraints.maxWidth;
                  final spacing = 16.0;
                  final count = context.feedGridCrossAxisCount;
                  final width = (maxWidth - spacing * (count - 1)) / count;

                  return HorizontalListView.separated(
                    itemCount: feeds.length,
                    separatorBuilder: (context, index) => Gap(spacing),
                    clipBehavior: .none,

                    // 대용량 이미지로 인한 성능 이슈로 0 픽셀로 조정.
                    cacheExtent: 0,
                    itemBuilder: (context, index) {
                      final feed = feeds[index];

                      return SizedBox(
                        width: width,
                        child: AppAlbum(
                          id: feed.id,
                          thumbnail: feed.thumbnail,
                          title: feed.title,
                          nickname: authorName,
                          likeCount: feed.likeCount.toInt(),
                          viewCount: feed.viewCount.toInt(),
                          isLike: feed.isLike,
                          isRestricted: feed.isRestricted,
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
