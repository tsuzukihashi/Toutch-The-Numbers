import Foundation

class RankingViewModel: ObservableObject {
  @Published var selectedLevel: Level = SnapshotLaunch.level ?? .easy
  @Published var scores: [Score] = []

  private let scoreService: ScoreService = .shared

  func fetchScore() async {
    if SnapshotLaunch.isActive {
      await updateScores(SnapshotLaunch.rankingScores(level: selectedLevel))
      return
    }

    do {
      let value = try await scoreService.fetchScores(level: selectedLevel)
      await updateScores(value)
    } catch {
      print(error.localizedDescription)
    }
  }

  @MainActor
  func updateScores(_ scores: [Score]) {
    self.scores = scores
  }
}
