import Foundation

enum MediaKind: String, Codable, CaseIterable {
    case video, audio, image, other
    var title: String {
        switch self {
        case .video: return "影片"
        case .audio: return "音樂"
        case .image: return "圖片"
        case .other: return "其他"
        }
    }
    static func from(url: URL) -> MediaKind {
        switch url.pathExtension.lowercased() {
        case "mp4", "mov", "m4v", "mkv", "webm", "avi": return .video
        case "mp3", "m4a", "aac", "wav", "flac", "ogg": return .audio
        case "jpg", "jpeg", "png", "gif", "heic", "webp": return .image
        default: return .other
        }
    }
}

struct MediaItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var fileName: String
    var kind: MediaKind
    var addedAt: Date = Date()
    var locked: Bool = false

    var url: URL { MediaStore.documentsURL.appendingPathComponent(fileName) }
}

struct Playlist: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var itemIDs: [UUID] = []
}

struct DetectedMedia: Identifiable, Hashable {
    var id: String { url.absoluteString }
    var url: URL
    var label: String
    var kind: MediaKind { MediaKind.from(url: url) }
}

final class MediaStore: ObservableObject {
    @Published var items: [MediaItem] = [] { didSet { save() } }
    @Published var playlists: [Playlist] = [] { didSet { save() } }

    static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private var metaURL: URL { Self.documentsURL.appendingPathComponent("library.json") }

    private struct Meta: Codable {
        var items: [MediaItem]
        var playlists: [Playlist]
    }

    init() { load() }

    func load() {
        guard let data = try? Data(contentsOf: metaURL),
              let meta = try? JSONDecoder().decode(Meta.self, from: data) else { return }
        items = meta.items.filter { FileManager.default.fileExists(atPath: $0.url.path) }
        playlists = meta.playlists
    }

    private func save() {
        let meta = Meta(items: items, playlists: playlists)
        if let data = try? JSONEncoder().encode(meta) {
            try? data.write(to: metaURL)
        }
    }

    @discardableResult
    func register(fileAt url: URL, name: String? = nil) -> MediaItem {
        let item = MediaItem(name: name ?? url.deletingPathExtension().lastPathComponent,
                             fileName: url.lastPathComponent,
                             kind: MediaKind.from(url: url))
        if !items.contains(where: { $0.fileName == item.fileName }) {
            items.insert(item, at: 0)
        }
        return item
    }

    func importFile(from source: URL) {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        var dest = Self.documentsURL.appendingPathComponent(source.lastPathComponent)
        if FileManager.default.fileExists(atPath: dest.path) {
            dest = Self.documentsURL.appendingPathComponent(
                "\(source.deletingPathExtension().lastPathComponent)-\(Int(Date().timeIntervalSince1970)).\(source.pathExtension)")
        }
        do {
            try FileManager.default.copyItem(at: source, to: dest)
            register(fileAt: dest)
        } catch {
            print("import failed: \(error)")
        }
    }

    func delete(_ item: MediaItem) {
        try? FileManager.default.removeItem(at: item.url)
        items.removeAll { $0.id == item.id }
        for i in playlists.indices {
            playlists[i].itemIDs.removeAll { $0 == item.id }
        }
    }

    func toggleLock(_ item: MediaItem) {
        if let i = items.firstIndex(where: { $0.id == item.id }) {
            items[i].locked.toggle()
        }
    }

    func addPlaylist(name: String) {
        playlists.append(Playlist(name: name))
    }

    func add(_ item: MediaItem, to playlist: Playlist) {
        if let i = playlists.firstIndex(where: { $0.id == playlist.id }),
           !playlists[i].itemIDs.contains(item.id) {
            playlists[i].itemIDs.append(item.id)
        }
    }

    func items(in playlist: Playlist) -> [MediaItem] {
        playlist.itemIDs.compactMap { id in items.first { $0.id == id } }
    }
}
