// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'package:flutter/widgets.dart';
import 'package:gap/gap.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:grimity/presentation/settings/views/settings_identity_verification.dart';
import 'package:pervice/pervice.dart';

/// 본인 인증 정보를 조회하는 설정 페이지.
class SettingsIdentity extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.serviceOf(GetMeIdentityVerification.new);

    return GdsScaffold(
      appBar: GdsTopNavigation.iconButton(
        onBack: context.pop,
        title: '본인 인증',
        actions: const [],
      ),
      body: service.page(
        loaded: (data) {
          return ListView(
            padding: context.whenDevice(
              mobile: 16.all,
              tablet: 24.vertical + 20.horizontal,
            ),
            children: [
              GdsText(
                '본인인증 정보',
                color: .textGrayBold,
                style: context.whenDevice(
                  mobile: .title2,
                  tablet: .title1,
                ),
              ),
              const Gap(24),

              // e.g. 2026.03.21
              _Section(
                title: '인증 날짜',
                value: data.verifiedAt?.dateLabel ?? '-',
              ),
              const Gap(16),

              // e.g. 010-12**-56**
              _Section(
                title: '휴대폰 번호',
                value: data.phoneNumber ?? '-',
              ),
              const Gap(24),

              Align(
                alignment: .centerLeft,
                child: GdsButton.text(
                  size: .sm,
                  type: .borderless,
                  variant: .assistive,
                  label: '본인인증 정보 수정하기',
                  onTap: () {
                    // 본인 인증 페이지로 이동.
                    context.push(const SettingsIdentityVerification());
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 본인 인증 정보의 항목명과 값을 표시하는 위젯.
class _Section extends StatelessWidget {
  const new({
    required this.title,
    required this.value,
  });

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        GdsText(
          title,
          color: .textGrayBold,
          style: .subtitle2,
        ),

        GdsText(
          value,
          color: .textGrayBold,
          style: .body2R,
        ),
      ],
    );
  }
}
