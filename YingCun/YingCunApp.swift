import SwiftUI
import AVFoundation

@main
struct YingCunApp: App {
    @StateObject private var store = MediaStore()
    @StateObject private var downloads = DownloadManager()
    @StateObject private var lock = LockManager()

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        Theme.applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(downloads)
                .environmentObject(lock)
                .tint(Theme.gold)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var lock: LockManager

    var body: some View {
        TabView {
            BrowserView()
                .tabItem { Label("瀏覽", systemImage: "safari") }
            LibraryView()
                .tabItem { Label("檔案庫", systemImage: "folder") }
            PlaylistView()
                .tabItem { Label("清單", systemImage: "list.bullet") }
            DownloadsView()
                .tabItem { Label("下載", systemImage: "arrow.down.circle") }
            SettingsView()
                .tabItem { Label("設定", systemImage: "gearshape") }
        }
        .overlay {
            if lock.isLocked {
                LockView()
            }
        }
    }
}
