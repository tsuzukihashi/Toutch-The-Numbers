import XCTest

/// ストア用の生スクショを撮る（docs/store/CONCEPT.md の5枚）。
///
/// 絵は XCTAttachment に入れ、ホスト側で xcresult から持ち出す
/// （scripts/store/capture_shots.sh）。fastlane snapshot は使わない:
/// シミュレータを起動し直すので、開いてある iPhone Duo が畳まれる。
///
/// 端末に画面が2つあるとき（iPhone Duo）は、`XCUIScreen.main` が
/// 消えている外側を返すので、全部の画面を撮って添付し、ホスト側で明るいほうを選ぶ。
final class StoreScreenshotTests: XCTestCase {
  @MainActor
  func testStoreScreenshots() {
    continueAfterFailure = false

    // 1枚目: ふつう（4×4）を遊んでいる途中。1から順に押していく
    shoot("01_play", arguments: ["-snapshotScreen", "play", "-snapshotLevel", "normal", "-snapshotTapped", "6"],
          waitFor: "7")
    // 2枚目: みんなのランキング
    shoot("02_ranking", arguments: ["-snapshotScreen", "ranking", "-snapshotLevel", "normal"],
          waitFor: "みんなのランキング")
    // 3枚目: スタート画面。4つのレベルと自己ベスト
    shoot("03_levels", arguments: ["-snapshotScreen", "start"], waitFor: "おに")
    // 4枚目: おに（7×7）
    shoot("04_extra", arguments: ["-snapshotScreen", "play", "-snapshotLevel", "extra", "-snapshotTapped", "13"],
          waitFor: "49")
    // 5枚目: むずかしい（5×5）を押し終えたところ。タイムが止まる
    shoot("05_finished", arguments: ["-snapshotScreen", "play", "-snapshotLevel", "hard", "-snapshotFinished"],
          waitFor: "DONE")
  }

  @MainActor
  private func shoot(_ name: String, arguments: [String], waitFor label: String) {
    let app = XCUIApplication()
    app.launchArguments = arguments
    app.launch()
    dismissSystemAlerts()

    // ボタンの中の文字は staticTexts に出ないので、種類を問わずラベルで探す
    let target = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    XCTAssertTrue(target.waitForExistence(timeout: 20), "\(name): 「\(label)」が出ない")
    // 全画面の表示とシートが上がりきるまで
    Thread.sleep(forTimeInterval: 2.0)

    for (index, screen) in XCUIScreen.screens.enumerated() {
      let attachment = XCTAttachment(screenshot: screen.screenshot())
      attachment.name = "\(name)__screen\(index)"
      attachment.lifetime = .keepAlways
      add(attachment)
    }
    app.terminate()
  }

  /// 共有のシミュレータには、ほかのアプリが出した確認（ATT など）が残っていることがある。
  /// そのまま撮るとストアに写るので、撮る前に閉じる
  @MainActor
  private func dismissSystemAlerts() {
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    for _ in 0..<3 {
      let alert = springboard.alerts.firstMatch
      guard alert.waitForExistence(timeout: 2) else { return }
      let buttons = alert.buttons
      let deny = buttons.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "要求", "Ask")).firstMatch
      (deny.exists ? deny : buttons.element(boundBy: 0)).tap()
    }
  }
}
