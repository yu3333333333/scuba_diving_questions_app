import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var game = GameState()
    @State private var navigateToScore = false
    @State private var showFeedback = false
    @State private var lastAnswerCorrect = false
    @State private var isLockingChoices = false

    var body: some View {
        NavigationStack {
            ZStack {
                Image("sea")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // 固定在最頂端的 Header
                    HeaderView(currentIndex: min(game.currentIndex + 1, game.totalQuestionsToPlay),
                               total: game.totalQuestionsToPlay,
                               score: game.score)
                        .padding(.horizontal, 30)
                        .padding(.top, 12)
                        .padding(.bottom, 8)

                    // 主內容：左進度條 + 右側題目區塊
                    HStack(spacing: 12) {
                        ZStack(alignment: .leading) {
                            DepthProgressView(total: game.totalQuestionsToPlay)
                                .frame(width: 28)
                                .padding(.vertical, 24)

                            DiverOverlayView(correctCount: game.correctCount, total: game.totalQuestionsToPlay)
                                .padding(.vertical, 24)
                                .frame(maxWidth: 80, alignment: .leading)
                        }
                        .frame(maxWidth: 20, alignment: .leading)

                        // 題目區塊
                        VStack(spacing: 20) {
                            QuestionCardView(
                                prompt: currentPrompt,
                                choices: game.shuffledChoices,
                                disabled: isLockingChoices,
                                showFeedback: showFeedback,
                                isCorrect: lastAnswerCorrect,
                                onChoice: handleChoice(_:)
                            )
                            .padding(.horizontal, 20)
                            Spacer()
                        }
                        // 讓題目欄位在可用空間置中
                        .frame(maxWidth: .infinity, alignment: .center)
                        .offset(y:30)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    .safeAreaPadding(.horizontal, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .navigationDestination(isPresented: $navigateToScore) {
                ScoreView(
                    score: game.score,
                    correctCount: game.correctCount,
                    totalQuestions: game.totalQuestionsToPlay,
                    playAgain: {
                        game.startNewGame()
                        navigateToScore = false
                    }
                )
            }
            .onAppear {
                game.startNewGame()
            }
        }
    }

    private var currentPrompt: String {
        if game.selectedQuestions.indices.contains(game.currentIndex) {
            return game.selectedQuestions[game.currentIndex].prompt
        }
        return ""
    }

    private func handleChoice(_ index: Int) {
        guard !isLockingChoices else { return }
        isLockingChoices = true

        let correct = (index == game.correctIndexInShuffled)
        lastAnswerCorrect = correct
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            showFeedback = true
        }

        withAnimation(.easeInOut(duration: 0.25)) {
            game.answer(at: index)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 0.2)) {
                showFeedback = false
            }
            isLockingChoices = false

            if game.isFinished {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    navigateToScore = true
                }
            }
        }
    }
}

// Header
private struct HeaderView: View {
    let currentIndex: Int
    let total: Int
    let score: Int

    var body: some View {
        HStack {
            Text("第 \(currentIndex) / \(total) 題")
                .font(.headline)
                .foregroundStyle(.black)
            Spacer()
            Text("分數：\(score)")
                .font(.headline)
                .foregroundStyle(.black)
        }
        .padding(.vertical, 6)
    }
}

// 題目卡
struct QuestionCardView: View {
    let prompt: String
    let choices: [String]
    let disabled: Bool
    let showFeedback: Bool
    let isCorrect: Bool
    let onChoice: (Int) -> Void

    private let optionColors: [Color] = [
        Color.white.opacity(0.22),
        Color.white.opacity(0.22),
        Color.white.opacity(0.22),
        Color.white.opacity(0.22)
    ]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(alignment: .center, spacing: 50) {
                // 題目
                Text(prompt)
                    .font(.title2.bold())
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity,maxHeight: 100, alignment: .leading)
                    .padding(18)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)

                // 選項
                VStack(spacing: 60) {
                    ForEach(choices.indices, id: \.self) { i in
                        Button {
                            onChoice(i)
                        } label: {
                            Text(choices[i])
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 200)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 12)
                                .background(optionColors[i % optionColors.count], in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                                )
                        }
                        .disabled(disabled)
                        .scaleEffect(disabled ? 0.98 : 1.0)
                        .animation(.easeInOut(duration: 0.15), value: disabled)
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)

            if showFeedback {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(isCorrect ? Color.green : Color.red)
                    .padding(6)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

// 進度條
struct DepthProgressView: View {
    let total: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [.teal, .black],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                let height = geo.size.height
                let steps = max(total, 1)
                let stepHeight = height / CGFloat(steps)

                ForEach(0...steps, id: \.self) { i in
                    let y = CGFloat(i) * stepHeight
                    VStack(spacing: 0) {
                        HStack(spacing: 4) {
                            Text("\(i)m")
                                .font(.caption2)
                                .foregroundStyle(Color.white)
                                .shadow(color: .black.opacity(0.9), radius: 1, x: 0, y: 0)
                                .frame(width: 26, alignment: .trailing)
                                .padding(.leading, 2)

                            Rectangle()
                                .fill(Color.white.opacity(0.55))
                                .frame(height: 1)
                                .padding(.trailing, 4)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(height: 0)
                    .position(x: geo.size.width/2, y: y)
                }
            }
        }
    }
}

// 潛水員
struct DiverOverlayView: View {
    let correctCount: Int
    let total: Int

    private let diverSize: CGFloat = 56
    private let topInset: CGFloat = 6
    private let bottomInset: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.clear

                let height = geo.size.height
                let usable = max(0, height - diverSize - topInset - bottomInset)
                let progress = min(max(CGFloat(correctCount) / CGFloat(max(total, 1)), 0), 1)
                let y = topInset + progress * usable

                Image("diver")
                    .resizable()
                    .scaledToFit()
                    .frame(width: diverSize, height: diverSize)
                    .shadow(color: .black.opacity(0.25), radius: 3, x: 0, y: 1)
                    .offset(x: -8, y: y)
                    .animation(.easeInOut(duration: 0.28), value: correctCount)
            }
        }
    }
}

struct ScoreView: View {
    let score: Int
    let correctCount: Int
    let totalQuestions: Int
    let playAgain: () -> Void

    var body: some View {
        ZStack {
            Image("sea")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Text("本次成績")
                        .font(.title.bold())
                        .foregroundStyle(.white)

                    Text("共答對 \(correctCount) / \(totalQuestions) 題\n總分：\(score) 分")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    
                    if correctCount <= 5 {
                        Text("快去複習一下吧！")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    }
                    else if correctCount <= 8{
                        Text("加油～再練習一次吧")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    }
                    else {
                        Text("恭喜！你已經精熟水肺知識了！")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding()
                .frame(maxWidth: 420)
                .background(RoundedRectangle(cornerRadius: 16).fill(.black.opacity(0.35)))

                Button {
                    playAgain()
                } label: {
                    Text("再玩一次")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: 240)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    ContentView()
}
