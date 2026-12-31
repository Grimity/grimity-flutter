// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/app/app_user.dart';
import 'package:grimity/extensions/dio_exception.dart';
import 'package:grimity/presentation/feed_detail/views/feed_detail_article.dart';
import 'package:grimity/presentation/feed_detail/views/feed_detail_latest_feeds.dart';
import 'package:grimity/presentation/feed_detail/views/feed_detail_author.dart';
import 'package:grimity/presentation/feed_detail/widgets/feed_detail_input_bar.dart';
import 'package:grimity/presentation/feed_upload/pages/feed_upload_page.dart';
import 'package:grimity/presentation/profile/pages/profile_page.dart';
import 'package:grimity/presentation/report/screens/report_screen.dart';
import 'package:grimity/presentation/settings/views/settings_identity_verification.dart';
import 'package:grimity/views/show_confirm_alert.dart';
import 'package:grimity/views/show_notice_alert.dart';
import 'package:grimity/views/show_share_modal.dart';
import 'package:grimity/widgets/app_sidebar.dart';
import 'package:grimity/widgets/app_top_navigation.dart';
import 'package:grimity/widgets/sliver_scroll_view.dart';
import 'package:pervice/pervice.dart';

/// 피드 상세 정보와 댓글, 작성자 정보와 이후 최신 그림을 표시하는 페이지.
class FeedDetailPage extends StatelessWidget {
  const new({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final detailService = context.serviceOf(
      () => GetFeedsById(id: id),
      key: ValueKey(id),
    );

    final commentService = context.serviceOf(
      () => GetFeedComments(feedId: id),
      key: ValueKey(id),
    );

    final latestFeedsService = context.serviceOf(
      FeedDetailLatestFeeds.createService,
      key: ValueKey(id),
    );

    return GdsScaffold(
      appBar: AppTopNavigation.title(),
      drawer: const AppSidebar(),
      body: detailService.page(
        failed: (error, stackTrace) {
          if (error is DioException && error.statusCode == 404) {
            return const GdsEmptyState(
              illust: .warning,
              title: '비공개로 바뀌었거나 삭제된 그림이에요',
            );
          }

          return null;
        },
        loaded: (data) {
          context.onInitState(() => onLoaded(context, detailService));

          return Column(
            children: [
              Expanded(
                child: GdsInfiniteScroll(
                  onLoadMore: latestFeedsService.loadMore,
                  enabled: latestFeedsService.canLoreMore,
                  child: SliverScrollView(
                    padding: context.whenDevice(
                      mobile: 8.top + 16.bottom + 16.horizontal,
                      tablet: 24.top + 20.bottom + 20.horizontal,
                    ),
                    spacing: 56,
                    slivers: [
                      // 상세 화면 표시
                      FeedDetailArticle(
                        id: id,
                        service: detailService,
                        commentService: commentService,
                      ),

                      // 작성자 피드 표시
                      FeedDetailAuthor(
                        authorId: data.author.id,
                        authorName: data.author.name,
                      ),

                      // 최신 그림 표시
                      FeedDetailLatestFeeds(
                        service: latestFeedsService,
                      ),
                    ],
                  ),
                ),
              ),

              // 댓글 작성 입력창 표시
              if (!data.isRestricted) ...[
                FeedDetailInputBar(
                  id: id,
                  service: commentService,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// 피드 조회 완료 시 조회수를 집계하고 필요한 안내를 표시합니다.
  static void onLoaded(
    BuildContext context,
    GetFeedsById service,
  ) async {
    final data = service.data;

    // 피드 조회수 집계.
    PutFeedsByIdView(id: data.id).request();

    // 차단된 작성자의 피드인 경우.
    if (data.author.isBlocked) {
      GdsToast.show('차단된 계정이에요', status: .negative);
    }

    // 접근이 제한된 그림은 인증 상태에 따라 안내.
    if (data.isRestricted) {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return;

      // 이미 사용자가 본인 인증을 했을 경우.
      if (profile.isVerified) {
        showNoticeAlert(
          context,
          title: '19세 이상만 볼 수 있는 그림이에요',
          description: profile.isAdult
              ? '웹사이트 설정에서 19금 그림 표시를 켜주세요.' //
              : '본인 인증한 생년월일 기준으로 아직 볼 수 없어요.',
        );
      } else {
        final isConfirmed = await showConfirmAlert(
          context,
          label: '본인 인증하기',
          title: '19세 이상만 볼 수 있는 그림이에요',
          description: '본인 인증을 통해 성인 여부를 확인해주세요.',
        );

        // 사용자가 동의했을 경우, 본인 인증 페이지로 이동.
        if (isConfirmed == true && context.mounted) {
          final isSuccess = await context.push(
            const SettingsIdentityVerification(),
          );

          // 열람 제한 여부를 다시 확인하기 위해 새로고침.
          if (isSuccess == true && context.mounted) {
            context.pushReplacement(FeedDetailPage(id: data.id));
          }
        }
      }
    }
  }

  /// 선택한 항목으로 피드 상세의 메뉴를 엽니다.
  static Future<void> openMenu(
    BuildContext context,
    GetFeedsById service,
    LayerLink layerLink, {
    bool share = false,
    bool report = false,
    bool profile = false,
    bool delete = false,
    bool edit = false,
  }) async {
    return GdsAdaptiveMenu.show<void>(
      context,
      layerLink: layerLink,
      position: .right,
      builder: (context) => GdsAdaptiveMenu(
        items: [
          if (share) ...[
            .new(
              label: '공유하기',
              onTap: () {
                context.pop();
                onShare(context, service);
              },
            ),
          ],

          if (profile) ...[
            .new(
              label: '유저 프로필로 이동',
              onTap: () => onProfile(context, service),
            ),
          ],

          if (report) ...[
            .new(
              label: '신고하기',
              onTap: () => onReport(context, service),
            ),
          ],

          if (edit) ...[
            .new(
              label: '수정하기',
              onTap: () => onEdit(context, service),
            ),
          ],

          if (delete) ...[
            .new(
              label: '삭제하기',
              onTap: () => onDelete(context, service),
            ),
          ],
        ],
      ),
    );
  }

  /// 공유 방법을 선택하는 모달을 엽니다.
  static Future<void> onShare(
    BuildContext context,
    GetFeedsById service,
  ) {
    return showShareModal(
      context,
      name: '그림',
      text: '이 그림 어때요?',
      path: 'feeds/${service.data.id}',
    );
  }

  /// 피드 작성자의 프로필로 이동할 때 호출됩니다.
  static void onProfile(
    BuildContext context,
    GetFeedsById service,
  ) {
    context.pushReplacement(
      ProfilePage(url: service.data.author.url),
    );
  }

  /// 피드를 신고할 때 호출됩니다.
  static void onReport(
    BuildContext context,
    GetFeedsById service,
  ) {
    final page = ReportScreen(
      refId: service.data.id,
      refType: .feed,
    );

    page.pushReplacement(context);
  }

  /// 피드를 수정할 때 호출됩니다.
  static void onEdit(
    BuildContext context,
    GetFeedsById service,
  ) async {
    // 피드 업로드 페이지로 이동.
    final isEdited = await context.pushReplacement<bool?, void>(
      FeedUploadPage(initialFeed: service.data),
    );

    // 피드 수정을 완료했을 경우.
    if (isEdited == true) {
      service.refresh();
    }
  }

  /// 피드를 삭제할 때 호출됩니다.
  static void onDelete(
    BuildContext context,
    GetFeedsById service,
  ) async {
    final data = service.data;
    context.pop();
    await DeleteFeedsById(id: data.id).request();

    // 삭제 완료 시 상세 페이지를 닫고 완료 토스트 표시.
    if (context.mounted) {
      context.pop();

      GdsToast.show('${data.title} 피드를 삭제했어요', status: .positive);
    }
  }
}
