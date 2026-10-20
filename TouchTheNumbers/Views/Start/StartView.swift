import SwiftUI

struct StartView: View {
  @State var showPlayView: Bool = false
  @State var showRankingView: Bool = false
  @State var selectedLevel: Level?

  @StateObject var viewModel: StartViewModel = .init()
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @State private var screenHeight: CGFloat = 0

  /// iPad の広い画面では、文字とボタンを大きくする（小さいまま真ん中に浮かない）。
  /// 折りたたみの見開きは横に広くても縦が足りないので、高さがあるときだけ
  private var isRegular: Bool {
    horizontalSizeClass == .regular && screenHeight >= 900
  }

  var body: some View {
    VStack(spacing: 32) {
      VStack {
        Text("Touch\nThe Numbers")
          .font(.caprasimo(size: isRegular ? 80 : 48))
          .multilineTextAlignment(.center)
          .bold()

        HStack {
          Text("ID:")
          if let uid = viewModel.userID {
            Text(uid.prefix(6))
          }
        }
        .font(isRegular ? .body : .caption)
        .foregroundColor(.secondary)
      }

      VStack(spacing: 16) {
        ForEach(Level.allCases) { level in
          VStack(alignment: .center, spacing: 4) {
            Button(action: {
              selectedLevel = level
              showPlayView = true
            }, label: {
              Text(level.title)
                .frame(maxWidth: .infinity)
                .bold()
                .font(isRegular ? .title2 : .headline)
                .padding(isRegular ? 16 : 8)
            })
            .buttonStyle(.borderedProminent)
            .tint(level.color)

            HStack {
              Text("HighScore:")
              if let score = viewModel.scores.first(where: { $0.level == level }) {
                Text(String(format: "%.4f", score.time))
              } else {
                Text("???")
              }
            }
            .font(isRegular ? .title3 : .body)
            .foregroundColor(.secondary)
          }
          .padding(.horizontal, 32)
        }
      }
      .frame(maxWidth: isRegular ? 720 : 560)
    }
    .padding(.vertical, 32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onGeometryChange(for: CGFloat.self) { proxy in
      proxy.size.height
    } action: { height in
      screenHeight = height
    }
    .safeAreaInset(edge: .bottom, content: {
      Button(action: {
        showRankingView = true
      }, label: {
        Label("Ranking", systemImage: "medal")
          .font(.title)
          .fontWeight(.bold)
      })
      .buttonStyle(.borderedProminent)
      .tint(.black)
    })
    .fullScreenCover(item: $selectedLevel, onDismiss: {
      Task {
        await viewModel.onAppear()
      }
    }, content: { level in
      PlayView(viewModel: .init(selectedLevel: level, oldScore: viewModel.scores.first(where: { $0.level == level })))
    })
    .sheet(isPresented: $showRankingView, content: {
      if #available(iOS 18.0, *) {
        // iPad の既定のフォームシートだと、縦長の一覧が小さな箱に潰れる
        RankingView()
          .presentationSizing(.page)
      } else {
        RankingView()
      }
    })
    .task {
      await viewModel.onAppear()
      openSnapshotScreen()
    }
  }

  /// ストア用スクショで目的の画面を直接開く（SnapshotLaunch）
  private func openSnapshotScreen() {
    switch SnapshotLaunch.screen {
    case "play":
      selectedLevel = SnapshotLaunch.level ?? .normal
    case "ranking":
      showRankingView = true
    default:
      break
    }
  }
}
//
//@available(iOS 17.0, *)
//#Preview {
//  StartView()
//}
