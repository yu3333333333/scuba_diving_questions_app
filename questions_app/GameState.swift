import Foundation
import Combine

@MainActor
final class GameState: ObservableObject {
    @Published private(set) var selectedQuestions: [DiveQuestion] = []
    @Published private(set) var currentIndex: Int = 0
    @Published private(set) var score: Int = 0
    @Published private(set) var correctCount: Int = 0
    @Published private(set) var shuffledChoices: [String] = []
    @Published private(set) var correctIndexInShuffled: Int = 0
    @Published private(set) var isFinished: Bool = false

    let totalQuestionsToPlay = 10
    let pointsPerCorrect = 10

    func startNewGame() {
        score = 0
        correctCount = 0
        currentIndex = 0
        isFinished = false

        var all = QuestionBank.all
        all.shuffle() // 題庫整體洗牌
        selectedQuestions = Array(all.prefix(totalQuestionsToPlay)) // 取前 10 題
        prepareCurrentQuestion()
    }

    func prepareCurrentQuestion() {
        guard currentIndex < selectedQuestions.count else { return }
        let q = selectedQuestions[currentIndex]
        var idxChoices = q.choices.enumerated().map { ($0.offset, $0.element) }
        idxChoices.shuffle() // 每題選項洗牌
        shuffledChoices = idxChoices.map { $0.1 }
        if let newIdx = idxChoices.firstIndex(where: { $0.0 == q.correctIndex }) {
            correctIndexInShuffled = newIdx
        } else {
            correctIndexInShuffled = 0
        }
    }

    func answer(at choiceIndex: Int) {
        guard !isFinished else { return }
        let correct = (choiceIndex == correctIndexInShuffled)
        if correct {
            score += pointsPerCorrect   // 答對加 10 分
            correctCount += 1
        }

        if currentIndex + 1 < totalQuestionsToPlay {
            currentIndex += 1
            prepareCurrentQuestion()
        } else {
            isFinished = true
        }
    }
}
