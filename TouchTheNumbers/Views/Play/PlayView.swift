import SwiftUI

struct PlayView: View {
  @StateObject var viewModel: PlayViewModel
  @Environment(\.dismiss) var dismiss
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass

  init(viewModel: PlayViewModel) {
    self._viewModel = StateObject(wrappedValue: viewModel)
  }

  func header() -> some View {
    HStack {
      Text("Time: ")

      if let endTimeStr = viewModel.convertDate() {
        Text(endTimeStr)
      } else if let startTime = viewModel.startTime {
        Text(startTime, style: .timer)
      }
    }
    .font(horizontalSizeClass == .regular ? .largeTitle : .title)
    .fontWeight(.bold)
  }

  @ViewBuilder
  func main(proxy: GeometryProxy) -> some View {
    // 横向き・見開きでは幅で決めると盤が縦にはみ出すので、短いほうの辺で決める
    let side = min(proxy.size.width, proxy.size.height * 0.7)
    let size = side * viewModel.getWidthPercent()

    LazyVGrid(
      columns: viewModel.createColumns(size: size),
      content: {
        ForEach(viewModel.numbers, id: \.display) { num in
          ZStack {
            RoundedRectangle(cornerRadius: 8)
              .foregroundColor((viewModel.getTargetNumber(num: num)?.isSelected == true) ? .secondary : .red)
            // 盤の大きさは端末で変わるので、数字もマスの大きさに合わせる
            Text("\(num.display)")
              .font(.system(size: size * 0.42))
              .bold()
              .foregroundColor(.white)
          }
          .frame(height: size)
          .onTapGesture {
            viewModel.tapNumber(num: num)
          }
        }
      })
  }

  var body: some View {
    GeometryReader { proxy in
      VStack {
        header()
        main(proxy: proxy)
        Spacer()
      }
      .onAppear {
        viewModel.onAppear()
      }
      .animation(.easeInOut, value: viewModel.numbers)
      .safeAreaInset(edge: .bottom) {
        Button {
          if viewModel.finished {
            Task {
              await viewModel.uploadScoreButton()
            }
          }
          dismiss()
        } label: {
          Text(viewModel.finished ? LocalizedStringKey("DONE") : LocalizedStringKey("CLOSE"))
            .font(.caprasimo(size: 32))
            .padding()
        }
        .buttonStyle(.borderedProminent)
        .padding(.bottom, 4)
      }
    }
  }
}
//
//@available(iOS 17.0, *)
//#Preview {
//  PlayView(viewModel: .init(selectedLevel: .easy, oldScore: nil))
//}
