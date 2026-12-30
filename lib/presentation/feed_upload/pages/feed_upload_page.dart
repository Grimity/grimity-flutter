// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/app/app_image.dart';
import 'package:grimity/app/app_user.dart';
import 'package:grimity/presentation/feed_detail/pages/feed_detail_page.dart';
import 'package:grimity/presentation/feed_upload/models/feed_upload_model.dart';
import 'package:grimity/presentation/feed_upload/views/show_feed_upload_album_select_alert.dart';
import 'package:grimity/presentation/feed_upload/views/show_feed_upload_no_album_alert.dart';
import 'package:grimity/presentation/feed_upload/widgets/feed_upload_images.dart';
import 'package:grimity/presentation/feed_upload/widgets/feed_upload_image_picker.dart';
import 'package:grimity/presentation/feed_upload/widgets/feed_upload_section.dart';
import 'package:grimity/presentation/settings/views/settings_identity_verification.dart';
import 'package:grimity/views/show_confirm_alert.dart';
import 'package:grimity/views/show_notice_alert.dart';
import 'package:grimity/widgets/app_exit_scope.dart';
import 'package:grimity/widgets/app_loading_popup.dart';
import 'package:pervice/pervice.dart';

/// 이미지와 제목, 본문, 태그, 앨범을 설정하여 피드를 작성하거나 수정하는 페이지.
class FeedUploadPage extends StatelessWidget {
  const new({
    super.key,
    this.initialFeed,
  });

  /// 수정 시 초기값으로 사용할 기존 피드.
  final FeedDetailResponse? initialFeed;

  /// 기존 피드를 수정하는 모드인지 여부.
  bool get isEdit => initialFeed != null;

  @override
  Widget build(BuildContext context) {
    final model = context.stateOf(() => FeedUploadModel.from(initialFeed));

    // 앨범이 없으면 안내 팝업을, 있으면 앨범 선택 팝업을 표시.
    Future<void> selectAlbum() async {
      if (AppUser.albums.isEmpty) {
        showFeedUploadNoAlbumAlert(context);
      } else {
        final newAlbum = await showFeedUploadAlbumSelectAlert(
          context,
          model.value.album,
        );

        // 사용자가 앨범을 선택한 경우 이를 반영.
        if (context.mounted && newAlbum != null) {
          model.value = model.value.copyWith(album: newAlbum);
        }
      }
    }

    return AppExitScope(
      title: '업로드를 취소하고 나가시겠어요?',
      description: '작성한 내용들은 모두 초기화돼요',
      hasChanges: model.value.hasChanges,
      child: GdsScaffold(
        appBar: GdsTopNavigation.editor(
          onBack: context.maybePop,
          onMenu: selectAlbum,
          action: .new(
            label: isEdit ? '수정' : '업로드',
            onTap: () => submit(context, model.value),
            enabled: model.value.canSubmit,
          ),
          title: model.value.album?.name ?? '전체 앨범',
        ),
        body: SingleChildScrollView(
          padding: context.whenDevice(
            mobile: 8.top + 16.bottom + 16.horizontal,
            tablet: 24.top + 20.bottom + 20.horizontal,
          ),
          child: Column(
            spacing: 12,
            children: [
              // 이미지가 없으면 선택 버튼, 있으면 이미지 목록을 표시.
              if (model.value.images.isEmpty) ...[
                FeedUploadImagePicker(model: model),
              ] else ...[
                FeedUploadImages(model: model),
              ],

              // 제목의 입력 필드 표시
              GdsTextField.title(
                size: context.whenDevice(
                  mobile: .sm,
                  tablet: .md,
                ),
                maxLength: 32,
                placeholder: '제목을 입력해주세요',
                initialText: model.value.title,
                onChanged: (title) => model.value = model.value.copyWith(title: title),
              ),

              // 내용의 입력 필드 표시
              GdsTextArea(
                variant: .text,
                maxLength: 500,
                placeholder: '내용을 입력해주세요',
                initialText: model.value.content,
                onChanged: (content) => model.value = model.value.copyWith(content: content),
              ),

              // 태그의 입력 필드 표시
              FeedUploadSection(
                title: '태그',
                child: GdsTagSelect(
                  size: context.whenDevice(
                    mobile: .xs,
                    tablet: .md,
                  ),
                  tags: model.value.tags,
                  onAdded: (tag) {
                    model.value = model.value.copyWith(tags: [...model.value.tags, tag]);
                  },
                  onRemoved: (tag) {
                    final tags = model.value.tags.toList()..remove(tag);
                    model.value = model.value.copyWith(tags: tags);
                  },
                ),
              ),

              // 앨범의 입력 필드 표시
              FeedUploadSection(
                title: '앨범',
                child: Align(
                  alignment: .centerStart,
                  child: GdsButton.text(
                    size: .lg,
                    type: .borderless,
                    variant: .assistive,
                    trailingIcon: .chevronRight,
                    label: model.value.album?.name ?? '전체 앨범',
                    onTap: selectAlbum,
                  ),
                ),
              ),

              // 공개 범위 옵션 표시
              FeedUploadSection(
                title: '공개',
                child: Row(
                  spacing: 16,
                  children: [
                    // 전체 공개
                    GdsControl.label(
                      label: '전체 공개',
                      onTap: () => model.value = model.value.copyWith(isPublic: true),
                      control: GdsRadio(value: model.value.isPublic),
                    ),

                    // 비공개
                    GdsControl.label(
                      label: '비공개',
                      onTap: () => model.value = model.value.copyWith(isPublic: false),
                      control: GdsRadio(value: !model.value.isPublic),
                    ),
                  ],
                ),
              ),

              // 성인 여부 옵션 표시
              FeedUploadSection(
                title: '성인',
                child: GdsControl.label(
                  label: '19세 이상만 볼 수 있어요',
                  onTap: () async {
                    if (profile.isVerified) {
                      if (profile.isAdult) {
                        model.value = model.value.copyWith(isAdult: !model.value.isAdult);
                      } else {
                        showNoticeAlert(
                          context,
                          title: '19금 그림을 올릴 수 없어요',
                          description: '본인 인증한 생년월일을 기준으로 19세 이상만 올릴 수 있어요.',
                        );
                      }
                    } else {
                      final isConfirmed = await showConfirmAlert(
                        context,
                        label: '인증하기',
                        title: '본인 인증을 진행하시겠어요?',
                        description: '19금 그림은 본인 인증 후 올릴 수 있어요.',
                      );

                      // 사용자가 동의했을 경우, 본인 인증 페이지로 이동.
                      if (isConfirmed == true && context.mounted) {
                        final isSuccess = await context.push(
                          const SettingsIdentityVerification(),
                        );

                        // 본인 인증을 통해 성인으로 확인된 경우, 19금 옵션 활성화.
                        if (isSuccess == true && profile.isAdult) {
                          model.value = model.value.copyWith(isAdult: true);
                        }
                      }
                    }
                  },
                  control: GdsCheckBox(size: .md, value: model.value.isAdult),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 이미지를 업로드하고 피드를 생성하거나 수정합니다.
  Future<void> submit(BuildContext context, FeedUploadModel model) async {
    final popup = AppLoadingPopup(
      title: '이미지를 업로드 중이에요',
      description: '이미지 업로드 도중 화면을 닫거나\n뒤로가면 업로드가 중단될 수 있어요',
      onAsync: () async {
        final thumbnailIndex = model.images.indexOf(model.thumbnail!);
        final cards = (await AppImage.resolve(model.images, .feed)).names;

        if (isEdit) {
          final service = PutFeedsById(
            id: initialFeed!.id,
            request: .new(
              title: model.title.trim(),
              cards: cards,
              content: model.content.trim(),
              tags: model.tags,
              thumbnail: cards[thumbnailIndex],
              albumId: model.album?.id,
              isPublic: model.isPublic,
              isAdult: model.isAdult,
            ),
          );

          await service.request();

          // 현재 페이지를 닫고 완료 안내 표시.
          return () {
            if (context.mounted) {
              context.pop(true);

              GdsToast.show('피드를 수정했어요', status: .positive);
            }
          };
        } else {
          final service = PostFeeds(
            request: .new(
              title: model.title.trim(),
              cards: cards,
              content: model.content.trim(),
              tags: model.tags,
              thumbnail: cards[thumbnailIndex],
              albumId: model.album?.id,
              isPublic: model.isPublic,
              isAdult: model.isAdult,
            ),
          );

          final response = await service.request();

          // 상세 페이지로 이동하고 완료 안내 표시.
          return () {
            if (context.mounted) {
              context.pushReplacement(
                FeedDetailPage(id: response.id),
              );

              GdsToast.show('그림을 업로드했어요', status: .positive);
            }
          };
        }
      },
    );

    await popup.open(context);
  }
}
