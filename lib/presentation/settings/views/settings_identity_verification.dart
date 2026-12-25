// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/app/app_user.dart';
import 'package:pervice/pervice.dart';
import 'package:portone_flutter/v2/model/request/identity_verification_request.dart';
import 'package:portone_flutter/v2/model/response/identity_verification_response.dart';
import 'package:portone_flutter/v2/portone_identity_verification.dart';
import 'package:uuid/uuid.dart';

/// 포트원 본인 인증을 진행하고 인증 결과를 서버에 전달하는 설정 페이지.
class SettingsIdentityVerification extends StatelessWidget {
  const new({super.key});

  /// 포트원에서 상점을 식별하는 공개 아이디.
  static const storeId = 'store-de5f4cee-733f-49e9-a61a-22077fc32d25';

  /// 포트원 본인 인증 채널을 식별하는 공개 키.
  static const channelKey = 'channel-key-52a4f125-98e1-4fe9-9dcd-aa91bb714c16';

  @override
  Widget build(BuildContext context) {
    final request = context.stateOf(createRequest).value;

    return GdsScaffold(
      appBar: GdsTopNavigation.iconButton(
        onBack: context.pop,
        title: '본인 인증',
        actions: const [],
      ),
      body: PortoneIdentityVerification(
        data: request,
        callback: (response) {
          onComplete(context, request, response);
        },
      ),
    );
  }

  /// 포트원에 대한 본인 인증 요청 데이터를 생성합니다.
  static IdentityVerificationRequest createRequest() {
    return IdentityVerificationRequest(
      storeId: storeId,
      channelKey: channelKey,
      identityVerificationId: Uuid().v4(),
    );
  }

  /// 포트원에서 인증이 완료된 경우 호출됩니다.
  static Future<void> onComplete(
    BuildContext context,
    IdentityVerificationRequest request,
    IdentityVerificationResponse response,
  ) async {
    // 오류 코드가 있는 경우.
    if (response.code != null) {
      GdsToast.show('본인 인증에 실패했어요', status: .negative);

      // 서버에 검증 요청하지 않고 예외를 발생시키기.
      throw Exception(response.code);
    }

    try {
      await PostMeIdentityVerification(
        request: .new(identityVerificationId: request.identityVerificationId),
      ).request();

      AppUser.refresh();

      // 인증 완료 후 화면을 닫고 완료 메시지 표시.
      if (context.mounted) {
        context.pop(true);
        GdsToast.show('본인 인증을 완료했어요', status: .positive);
      }
    } on DioException catch (error) {
      // 인증 실패한 경우 화면을 닫고 실패 메시지 표시.
      if (context.mounted) {
        context.pop(false);

        final data = error.response?.data;
        final errorCode = data['errorCode'];
        final errorMessage = switch (errorCode) {
          'CI_TAKEN' => '이미 다른 계정에서 본인 인증을 완료했어요',
          'CI_MISMATCH' => '처음 인증한 본인 명의로 다시 인증해주세요',
          'CI_NOT_PROVIDED' => '카카오톡 인증은 사용할 수 없어요. 다른 인증 수단을 선택해주세요',
          'ID_REUSED' => '이미 사용한 인증 정보예요. 다시 인증해주세요',
          'NOT_VERIFIED' => '본인 인증이 완료되지 않았어요. 다시 시도해주세요',
          'INCOMPLETE_VERIFIED_CUSTOMER' => '인증 정보가 부족해요. 다른 인증 수단을 선택해주세요',
          _ => '본인 인증에 실패했어요',
        };

        GdsToast.show(errorMessage, status: .negative);
      }
    }
  }
}
