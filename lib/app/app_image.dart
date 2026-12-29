// Copyright © 2026 Grimity. All rights reserved.
// Licensed under the Grimity Source-Available License v1.0.
// AI/ML training and dataset use are prohibited. See LICENSE.

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:gds_flutter/gds_flutter.dart';
import 'package:grimity/api/api.dart';
import 'package:image_size_getter/image_size_getter.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

/// 업로드한 이미지의 저장 경로와 URL.
typedef ImageUploadResult = ({
  String url,
  String name,
});

/// 이미지 변환과 업로드를 처리합니다.
abstract class AppImage {
  static final _dio = Dio();

  /// 기기 사진이나 크롭 이미지의 해상도를 유지하면서 WebP로 압축한 바이트를 반환합니다.
  static Future<Uint8List> _compress(ImageProvider image) async {
    if (image is AssetEntityImageProvider) {
      final file = await image.entity.file;
      if (file == null) {
        throw StateError('이미지 파일을 읽을 수 없습니다.');
      }

      final bytes = await FlutterImageCompress.compressWithFile(
        file.path,
        format: .webp,
        quality: 100,
        minWidth: 0x7fffffff,
        minHeight: 0x7fffffff,
      );

      if (bytes == null) {
        throw StateError('이미지를 WebP로 변환할 수 없습니다.');
      }

      return bytes;
    }

    if (image is MemoryImage) {
      return FlutterImageCompress.compressWithList(
        image.bytes,
        format: .webp,
        quality: 100,
        minWidth: 0x7fffffff,
        minHeight: 0x7fffffff,
      );
    }

    throw UnsupportedError('지원하지 않는 이미지 형식입니다: ${image.runtimeType}');
  }

  /// 기기 사진과 크롭 이미지를 WebP로 업로드하고 입력 순서대로 결과를 반환합니다.
  static Future<List<ImageUploadUrlResponse>> upload(
    List<ImageProvider> providers,
    ImageType type,
  ) async {
    if (providers.isEmpty) {
      return [];
    }

    final images = <({Uint8List bytes, GetImageUploadUrlRequest request})>[];

    // 실제 업로드할 WebP 파일로 변환한 뒤 크기 확인.
    for (final provider in providers) {
      final bytes = await _compress(provider);
      final size = ImageSizeGetter.getSizeResult(MemoryInput(bytes)).size;

      images.add((
        bytes: bytes,
        request: .new(
          type: type,
          ext: .webp,
          width: size.width,
          height: size.height,
        ),
      ));
    }

    final service = PostImagesGetUploadUrls(
      request: images.map((image) => image.request).toList(),
    );

    final urls = await service.request();

    // 부분 업로드를 방지하기 위해 응답된 URL 개수 확인.
    if (urls.length != images.length) {
      throw StateError('업로드 URL 개수가 이미지 개수와 일치하지 않습니다.');
    }

    // 발급된 URL에 인증 헤더 없이 이미지 바이트 업로드.
    for (var index = 0; index < images.length; index++) {
      final bytes = images[index].bytes;

      await _dio.put<void>(
        urls[index].uploadUrl,
        data: Stream.value(bytes),
        options: .new(
          contentType: 'image/webp',
          responseType: .plain,
          headers: {
            Headers.contentLengthHeader: bytes.length,
          },
        ),
      );
    }

    return urls;
  }

  /// 새 이미지는 업로드하고 기존 이미지는 재사용하여 입력 순서대로 저장 경로를 반환합니다.
  static Future<List<ImageUploadResult>> resolve(
    List<ImageProvider> images,
    ImageType type,
  ) async {
    final imagesToUpload = images.where((image) => image is! ResponsiveImage).toList();
    final uploadedImages = await upload(imagesToUpload, type);
    var index = 0;

    return images.builder((image) {
      if (image is ResponsiveImage) {
        return (
          url: image.url,
          name: image.name,
        );
      }

      final response = uploadedImages[index++];
      return (
        url: response.imageUrl,
        name: response.imageName,
      );
    });
  }
}

/// [ImageUploadResult] 목록에 대한 유틸리티 확장.
extension ImageUploadResultExtension on List<ImageUploadResult> {
  /// 이미지 저장 경로 목록.
  List<String> get names {
    return builder((result) => result.name);
  }

  /// 이미지 URL 목록.
  List<String> get urls {
    return builder((result) => result.url);
  }
}
