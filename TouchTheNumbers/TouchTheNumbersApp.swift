import SwiftUI
import FirebaseCore
import AppTrackingTransparency

@main
struct TouchTheNumbersApp: App {
  init() {
    FirebaseApp.configure()
  }
  
  var body: some Scene {
    WindowGroup {
      StartView()
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
          guard !SnapshotLaunch.isActive else { return }
          ATTrackingManager.requestTrackingAuthorization(completionHandler: { status in

          })
        }
    }
  }
}
