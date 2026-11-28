import UIKit
import UserNotifications

/// 수신한 FCM 푸시 이미지를 PNG로 변환해 첨부하는 알림 서비스 확장.
class NotificationService: UNNotificationServiceExtension {
  /// 처리가 끝난 알림을 iOS에 전달할 콜백. 전달 후 nil로 바꿔 중복 호출 방지.
  private var contentHandler: ((UNNotificationContent) -> Void)?

  /// 이미지 첨부 전후의 알림 내용. 실패하거나 시간이 초과되면 이 내용으로 전달.
  private var bestAttemptContent: UNMutableNotificationContent?

  /// 확장 제한 시간이 만료되면 취소할 이미지 다운로드 작업.
  private var downloadTask: URLSessionDataTask?

  /// 푸시를 표시하기 전에 이미지를 다운로드하고 PNG 첨부 파일로 변환.
  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    // 수정 가능한 복사본을 만들지 못하면 원본 알림을 그대로 전달.
    guard let content = request.content.mutableCopy() as? UNMutableNotificationContent else {
      contentHandler(request.content)
      return
    }

    self.contentHandler = contentHandler
    bestAttemptContent = content

    // FCM의 iOS 이미지 URL을 조회. 이미지가 없으면 텍스트 알림만 전달.
    guard let options = content.userInfo["fcm_options"] as? [String: Any],
      let image = options["image"] as? String,
      let url = URL(string: image)
    else {
      finish()
      return
    }

    // WebP를 포함한 이미지를 PNG로 변환해 iOS 알림에 첨부.
    downloadTask = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
      var attachment: UNNotificationAttachment?

      // 정상 HTTP 응답의 이미지만 디코딩하고, 알림에서 지원하는 PNG로 변환.
      if error == nil,
        let response = response as? HTTPURLResponse,
        (200..<300).contains(response.statusCode),
        let data = data,
        let png = UIImage(data: data)?.pngData()
      {

        // 알림 첨부는 로컬 파일이 필요하므로 고유한 이름으로 임시 저장.
        let file = FileManager.default.temporaryDirectory
          .appendingPathComponent(UUID().uuidString)
          .appendingPathExtension("png")

        do {
          try png.write(to: file)
          attachment = try UNNotificationAttachment(identifier: "image", url: file)
        } catch {
          // 저장 또는 첨부 실패 시 남은 파일을 정리하고 텍스트 알림으로 진행.
          NSLog("알림 이미지 첨부 실패: %@", error.localizedDescription)
          try? FileManager.default.removeItem(at: file)
        }
      }

      // 시간 초과 처리와 상태 변경이 겹치지 않도록 메인 큐에서 전달.
      // 다운로드나 변환에 실패하면 첨부 없이 기존 제목과 본문을 유지.
      DispatchQueue.main.async {
        // 이미 시간 초과로 알림을 전달했다면 늦게 도착한 결과는 무시.
        guard let self = self, self.contentHandler != nil else {
            return
        }

        if let attachment = attachment {
          self.bestAttemptContent?.attachments = [attachment]
        }

        self.finish()
      }
    }

    downloadTask?.resume()
  }

  /// 제한 시간이 만료되면 다운로드를 취소하고 텍스트 알림 전달.
  override func serviceExtensionTimeWillExpire() {
    downloadTask?.cancel()
    finish()
  }

  /// 다운로드 완료와 시간 초과가 겹쳐도 알림은 한 번만 전달.
  private func finish() {
    guard let handler = contentHandler, let content = bestAttemptContent else {
        return
    }
    contentHandler = nil
    handler(content)
  }
}
