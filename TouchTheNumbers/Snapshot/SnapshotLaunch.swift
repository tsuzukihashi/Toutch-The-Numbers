import Foundation

/// ストア用スクショを UI テストで撮るための起動引数。
/// App Store 版では使わないので、中身は DEBUG のときだけ読む。
///
///   -snapshotScreen start|play|ranking   最初に開く画面
///   -snapshotLevel normal                 遊ぶ・見せるレベル（easy / normal / hard / extra）
///   -snapshotTapped 6                     遊んでいる途中の絵にする（1〜6 まで押した状態）
///   -snapshotFinished                     全部押し終えた絵にする
///
/// どれか1つでも付いていれば撮影中とみなし、Firebase の読み書きと ATT の確認を止めて
/// 決まったサンプルを出す（ネットの中身で毎回絵が変わる・確認ダイアログが写り込むのを防ぐ）。
enum SnapshotLaunch {
  static var isActive: Bool {
    #if DEBUG
    ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-snapshot") }
    #else
    false
    #endif
  }

  static var screen: String? {
    value(for: "-snapshotScreen")
  }

  static var level: Level? {
    value(for: "-snapshotLevel").flatMap(Level.init(rawValue:))
  }

  static var tappedCount: Int {
    value(for: "-snapshotTapped").flatMap(Int.init) ?? 0
  }

  static var finished: Bool {
    #if DEBUG
    ProcessInfo.processInfo.arguments.contains("-snapshotFinished")
    #else
    false
    #endif
  }

  static let userID = "k7Qm2xWf"

  /// 自分の最高記録（スタート画面）
  static var myScores: [Score] {
    [
      sampleScore(uid: userID, iconType: .cat, level: .easy, time: 2.8714),
      sampleScore(uid: userID, iconType: .cat, level: .normal, time: 7.0352),
      sampleScore(uid: userID, iconType: .cat, level: .hard, time: 14.6208),
    ]
  }

  /// みんなのランキング
  static func rankingScores(level: Level) -> [Score] {
    let base: [(String, IconType, Double)] = [
      ("R2d9pXa1", .dog, 0.0),
      ("mQ4tLz8c", .woman, 0.18),
      ("k7Qm2xWf", .cat, 0.41),
      ("Hy6vNe3s", .man, 0.77),
      ("aP0wJr5u", .woman, 1.06),
      ("Zt8bCk2m", .dog, 1.52),
      ("eL3nUq7h", .man, 1.98),
      ("Wf1sGd4y", .cat, 2.61),
      ("pB9xTo6j", .woman, 3.37),
    ]
    let best: Double
    switch level {
    case .easy: best = 2.4183
    case .normal: best = 5.9127
    case .hard: best = 11.0846
    case .extra: best = 31.7462
    }
    let scale = Double(level.maxNum) / 9.0
    return base.map { uid, icon, gap in
      sampleScore(uid: uid, iconType: icon, level: level, time: best + gap * scale)
    }
  }

  /// 遊んでいる画面の並び。毎回同じ並びにする
  static func shuffledNumbers(level: Level) -> [NumberModel] {
    var generator = SeededGenerator(seed: UInt64(level.maxNum) * 7919)
    return (1...level.maxNum).map { NumberModel(display: $0) }.shuffled(using: &generator)
  }

  private static func sampleScore(uid: String, iconType: IconType, level: Level, time: Double) -> Score {
    var score = Score(iconType: iconType, level: level, time: time)
    score.uid = uid
    return score
  }

  private static func value(for key: String) -> String? {
    #if DEBUG
    let arguments = ProcessInfo.processInfo.arguments
    guard let index = arguments.firstIndex(of: key), arguments.indices.contains(index + 1) else {
      return nil
    }
    return arguments[index + 1]
    #else
    return nil
    #endif
  }
}

/// 並びを毎回同じにするための乱数（SplitMix64）
private struct SeededGenerator: RandomNumberGenerator {
  private var state: UInt64

  init(seed: UInt64) {
    self.state = seed
  }

  mutating func next() -> UInt64 {
    state &+= 0x9E3779B97F4A7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
    z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
    return z ^ (z >> 31)
  }
}
