import SwiftUI
import AVKit

struct PlayerScreen: View {
    var item: MediaItem
    @EnvironmentObject var store: MediaStore
    @State private var showTools = false
    @State private var secondItem: MediaItem?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if item.kind == .image {
                    if let image = UIImage(contentsOfFile: item.url.path) {
                        Image(uiImage: image)
                            .resizable().scaledToFit()
                            .cornerRadius(12)
                    } else {
                        Text("無法顯示圖片").foregroundColor(Theme.textSecondary)
                    }
                } else {
                    VideoPlayerView(url: item.url)
                        .frame(height: 240)
                        .cornerRadius(12)
                    Text("支援後台播放與小窗播放（PiP）：播放中按 Home 或切換 App 即可")
                        .font(.caption).foregroundColor(Theme.textSecondary)
                }

                if let second = secondItem {
                    Text("第二支影片：\(second.name)").font(.headline)
                    VideoPlayerView(url: second.url)
                        .frame(height: 200)
                        .cornerRadius(12)
                    Button("關閉第二支") { secondItem = nil }
                }

                HStack(spacing: 12) {
                    Button {
                        showTools = true
                    } label: {
                        Label("影片工具", systemImage: "scissors")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(item.kind != .video)

                    Menu {
                        ForEach(store.items.filter { $0.kind == .video && $0.id != item.id }) { other in
                            Button(other.name) { secondItem = other }
                        }
                    } label: {
                        Label("雙影片播放", systemImage: "rectangle.on.rectangle")
                    }
                    .buttonStyle(.bordered)
                    .disabled(item.kind != .video)
                }
            }
            .padding()
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showTools) {
            VideoToolsView(item: item)
        }
    }
}

struct VideoPlayerView: UIViewControllerRepresentable {
    var url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(url: url)
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.player?.play()
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}
