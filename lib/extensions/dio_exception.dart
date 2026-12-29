// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'dart:convert';

import 'package:dio/dio.dart';

/// [DioException]에 대한 유틸리티 확장.
extension DioExceptionExtension on DioException {
  /// 서버가 보낸 오류 응답을 Map으로 변환합니다.
  Map<String, dynamic> get json {
    return jsonDecode(response?.data ?? '{}');
  }

  /// 서버가 명시적으로 지정한 오류 코드.
  String? get errorCode => json['errorCode'];

  /// 서버 응답의 HTTP 상태 코드.
  int? get statusCode => response?.statusCode;
}
