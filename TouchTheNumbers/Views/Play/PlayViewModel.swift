import SwiftUI

class PlayViewModel: ObservableObject {
  @Published var numbers: [NumberModel] = []
  @Published var lastTappedNumber: NumberModel = .init(display: 0)
  @Published var startTime: Date?
  @Published var endTime: Date?
  @Published var finished: Bool = false

  private let scoreService: ScoreService = .shared

  var selectedLevel: Level
  let oldScore: Score?

  init(selectedLevel: Level, oldScore: Score?) {
    self.selectedLevel = selectedLevel
    self.oldScore = oldScore
  }

  func onAppear() {
    if SnapshotLaunch.isActive {
      prepareSnapshot()
      return
    }

    startTime = .now
    numbers = (1...selectedLevel.maxNum).map { NumberModel(display: $0) }.shuffled()
  }

  /// ストア用スクショの途中・終わりの絵を作る（SnapshotLaunch）
  private func prepareSnapshot() {
    numbers = SnapshotLaunch.shuffledNumbers(level: selectedLevel)
    let tapped = SnapshotLaunch.finished ? selectedLevel.maxNum : min(SnapshotLaunch.tappedCount, selectedLevel.maxNum)
    for index in numbers.indices where numbers[index].display <= tapped {
      numbers[index].isSelected = true
    }
    lastTappedNumber = .init(display: tapped)
    if SnapshotLaunch.finished {
      let start = Date.now
      startTime = start
      endTime = start.addingTimeInterval(6.4817)
      finished = true
    } else {
      startTime = Date.now.addingTimeInterval(-4)
    }
  }

  func createColumns(size: CGFloat) -> [GridItem] {
    let columns: [GridItem] = Array(repeating: .init(.fixed(size)), count: selectedLevel.row)

    return columns
  }

  func getTargetNumber(num: NumberModel) -> NumberModel? {
    guard let targetIndex = numbers.firstIndex(where: { $0.display == num.display }) else { return nil }
    return numbers[targetIndex]
  }

  func getWidthPercent() -> CGFloat {
    selectedLevel.widthPercent
  }

  func tapNumber(num: NumberModel) {
    guard let targetIndex = numbers.firstIndex(where: { $0.display == num.display }) else { return }

    if lastTappedNumber.display == num.display - 1 {
      numbers[targetIndex].isSelected = true
      self.lastTappedNumber = num
      check(num: num)
    }
  }

  func check(num: NumberModel) {
    if selectedLevel.maxNum == num.display {
      // TOOD: Finished
      endTime = .now
      finished = true
    }
  }

  func uploadScoreButton() async {
    guard let time = getDuration() else { return }

    if let oldScore {
      if oldScore.time > time {
        do {
          var score = oldScore
          score.time = time
          try await scoreService.updateScore(score)
        } catch {
          print(error.localizedDescription)
        }
      }
    } else {
      do {
        let score: Score = .init(iconType: .random(), level: selectedLevel, time: time)
        try await scoreService.uploadScore(score)
      } catch {
        print(error.localizedDescription)
      }
    }
  }

  func convertDate() -> String? {
    guard let startTime, let endTime else { return nil }
    // DateComponentsFormatter は秒未満を出せず「6」のように丸まるので、自己ベストと同じ書き方にする
    let time = endTime.timeIntervalSince(startTime)
    return String(format: "%.4f", time)
  }

  func getDuration() -> Double? {
    guard let startTime, let endTime else { return nil }
    return endTime.timeIntervalSince(startTime)
  }
}
