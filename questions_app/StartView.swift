import SwiftUI
import AVKit

struct StartView: View {
    @State private var showQuiz = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            VideoBackgroundView(videoName: "turtle", fileExtension: "MP4")
                .ignoresSafeArea()
                .allowsHitTesting(false)

            Color.black.opacity(0.25)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 28) {
                Spacer().frame(height: 120)

                Text("水肺潛水小學堂")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
                    .padding(.horizontal, 24)
                    .multilineTextAlignment(.center)

                Spacer().frame(height: 300)

                Button {
                    DispatchQueue.main.async {
                        showQuiz = true
                    }
                } label: {
                    Text("開始測驗")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 36)
                        .background(.white.opacity(0.92), in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.white.opacity(0.65), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 3)
                }
                .contentShape(Capsule())
                .accessibilityIdentifier("start_button")

                Spacer()
            }
            .padding(.horizontal, 24)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                NotificationCenter.default.post(name: .resumeBackgroundVideo, object: nil)
            }
        }
        .fullScreenCover(isPresented: $showQuiz) {
            QuizContainer {
                showQuiz = false
            }
        }
    }
}

private struct QuizContainer: View {
    @Environment(\.dismiss) private var dismiss
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            ContentView()

            Button {
                onClose()
                dismiss()
            } label: {
                Text("返回首頁")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 18)
                    .background(.white.opacity(0.92), in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(0.65), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
            }
            .padding(.bottom, 20)
        }
    }
}


private struct VideoBackgroundView: UIViewRepresentable {
    let videoName: String
    let fileExtension: String

    func makeUIView(context: Context) -> LoopingPlayerView {
        let view = LoopingPlayerView(videoName: videoName, fileExtension: fileExtension)
        return view
    }

    func updateUIView(_ uiView: LoopingPlayerView, context: Context) {
        // No-op
    }
}

final class LoopingPlayerView: UIView {
    private let playerLayer = AVPlayerLayer()
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var observer: Any?

    init(videoName: String, fileExtension: String) {
        super.init(frame: .zero)
        backgroundColor = .black
        layer.addSublayer(playerLayer)
        configure(videoName: videoName, fileExtension: fileExtension)

        NotificationCenter.default.addObserver(self, selector: #selector(resumePlayback), name: .resumeBackgroundVideo, object: nil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        layer.addSublayer(playerLayer)
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        NotificationCenter.default.removeObserver(self)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        player?.play()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    private func configure(videoName: String, fileExtension: String) {
        guard let url = Bundle.main.url(forResource: videoName, withExtension: fileExtension) else {
            print("Video \(videoName).\(fileExtension) not found in bundle.")
            return
        }

        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)

        let queuePlayer = AVQueuePlayer()
        queuePlayer.isMuted = true
        queuePlayer.actionAtItemEnd = .none

        let looper = AVPlayerLooper(player: queuePlayer, templateItem: item)
        self.player = queuePlayer
        self.looper = looper

        playerLayer.player = queuePlayer
        playerLayer.videoGravity = .resizeAspectFill

        queuePlayer.play()
    }

    @objc private func resumePlayback() {
        player?.play()
    }
}

private extension Notification.Name {
    static let resumeBackgroundVideo = Notification.Name("ResumeBackgroundVideoNotification")
}
