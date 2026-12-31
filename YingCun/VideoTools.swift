import SwiftUI
import AVFoundation

struct VideoToolsView: View {
    var item: MediaItem
    @EnvironmentObject var store: MediaStore
    @Environment(\.dismiss) var dismiss
    @State private var startSec: Double = 0
    @State private var endSec: Double = 10
    @State private var busy = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("壓縮") {
                    Button("壓縮為中畫質") { export(preset: AVAssetExportPresetMediumQuality, suffix: "-壓縮", ext: "mp4") }
                    Button("壓縮為低畫質（檔案最小）") { export(preset: AVAssetExportPresetLowQuality, suffix: "-小檔", ext: "mp4") }
                }
                Section("轉換") {
                    Button("影片轉音樂（m4a）") { exportAudioOnly() }
                    Button("消除音訊（只留畫面）") { exportVideoOnly() }
                }
                Section("剪切區間（秒）") {
                    HStack {
                        Text("開始")
                        TextField("0", value: $startSec, format: .number)
                            .keyboardType(.decimalPad)
                    }
                    HStack {
                        Text("結束")
                        TextField("10", value: $endSec, format: .number)
                            .keyboardType(.decimalPad)
                    }
                    Button("剪切輸出") { exportTrim() }
                        .disabled(endSec <= startSec)
                }
                if busy {
                    Section { HStack { ProgressView(); Text("處理中…") } }
                }
                if !message.isEmpty {
                    Section { Text(message).font(.caption) }
                }
            }
            .navigationTitle("影片工具")
            .themedList()
            .toolbar { Button("關閉") { dismiss() } }
        }
    }

    private func outputURL(suffix: String, ext: String) -> URL {
        MediaStore.documentsURL.appendingPathComponent(
            "\(item.name)\(suffix)-\(Int(Date().timeIntervalSince1970)).\(ext)")
    }

    private func run(_ session: AVAssetExportSession, output: URL) {
        busy = true
        message = ""
        session.outputURL = output
        session.shouldOptimizeForNetworkUse = true
        session.exportAsynchronously {
            DispatchQueue.main.async {
                busy = false
                if session.status == .completed {
                    store.register(fileAt: output)
                    message = "完成，已加入檔案庫：\(output.lastPathComponent)"
                } else {
                    message = "失敗：\(session.error?.localizedDescription ?? "未知錯誤")"
                }
            }
        }
    }

    private func export(preset: String, suffix: String, ext: String) {
        let asset = AVURLAsset(url: item.url)
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            message = "此影片不支援該壓縮格式"
            return
        }
        session.outputFileType = .mp4
        run(session, output: outputURL(suffix: suffix, ext: ext))
    }

    private func exportTrim() {
        let asset = AVURLAsset(url: item.url)
        guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
            message = "無法剪切此影片"
            return
        }
        session.outputFileType = .mp4
        session.timeRange = CMTimeRange(
            start: CMTime(seconds: startSec, preferredTimescale: 600),
            end: CMTime(seconds: endSec, preferredTimescale: 600))
        run(session, output: outputURL(suffix: "-剪切", ext: "mp4"))
    }

    private func composition(keepVideo: Bool, keepAudio: Bool) -> AVMutableComposition? {
        let asset = AVURLAsset(url: item.url)
        let comp = AVMutableComposition()
        let range = CMTimeRange(start: .zero, duration: asset.duration)
        if keepVideo, let track = asset.tracks(withMediaType: .video).first,
           let dest = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) {
            try? dest.insertTimeRange(range, of: track, at: .zero)
            dest.preferredTransform = track.preferredTransform
        }
        if keepAudio, let track = asset.tracks(withMediaType: .audio).first,
           let dest = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
            try? dest.insertTimeRange(range, of: track, at: .zero)
        }
        return comp
    }

    private func exportAudioOnly() {
        guard let comp = composition(keepVideo: false, keepAudio: true),
              let session = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetAppleM4A) else {
            message = "此影片沒有音訊軌"
            return
        }
        session.outputFileType = .m4a
        run(session, output: outputURL(suffix: "-音樂", ext: "m4a"))
    }

    private func exportVideoOnly() {
        guard let comp = composition(keepVideo: true, keepAudio: false),
              let session = AVAssetExportSession(asset: comp, presetName: AVAssetExportPresetHighestQuality) else {
            message = "無法處理此影片"
            return
        }
        session.outputFileType = .mp4
        run(session, output: outputURL(suffix: "-無聲", ext: "mp4"))
    }
}
