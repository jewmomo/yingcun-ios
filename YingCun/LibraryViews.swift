import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var store: MediaStore
    @State private var filter: MediaKind? = nil
    @State private var showImporter = false

    private var shown: [MediaItem] {
        guard let filter = filter else { return store.items }
        return store.items.filter { $0.kind == filter }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("分類", selection: $filter) {
                        Text("全部").tag(MediaKind?.none)
                        ForEach(MediaKind.allCases, id: \.self) { kind in
                            Text(kind.title).tag(MediaKind?.some(kind))
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    ForEach(shown) { item in
                        NavigationLink {
                            PlayerScreen(item: item)
                        } label: {
                            HStack {
                                Image(systemName: icon(for: item.kind))
                                VStack(alignment: .leading) {
                                    Text(item.name).lineLimit(1)
                                    Text(item.kind.title).font(.caption).foregroundColor(Theme.textSecondary)
                                }
                                if item.locked {
                                    Spacer()
                                    Image(systemName: "lock.fill").foregroundColor(Theme.gold)
                                }
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                store.delete(item)
                            } label: { Label("刪除", systemImage: "trash") }
                            Button {
                                store.toggleLock(item)
                            } label: {
                                Label(item.locked ? "解除鎖定" : "密碼鎖",
                                      systemImage: item.locked ? "lock.open" : "lock")
                            }
                            .tint(Theme.gold)
                        }
                        .contextMenu {
                            Menu("加入播放清單") {
                                ForEach(store.playlists) { playlist in
                                    Button(playlist.name) { store.add(item, to: playlist) }
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if shown.isEmpty {
                    Text("檔案庫是空的\n到瀏覽分頁下載，或按右上角匯入")
                        .multilineTextAlignment(.center)
                        .foregroundColor(Theme.textSecondary)
                }
            }
            .navigationTitle("檔案庫")
            .themedList()
            .toolbar {
                Button {
                    showImporter = true
                } label: {
                    Label("匯入", systemImage: "square.and.arrow.down")
                }
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.movie, .audio, .image, .data],
                          allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    urls.forEach { store.importFile(from: $0) }
                }
            }
        }
    }

    private func icon(for kind: MediaKind) -> String {
        switch kind {
        case .video: return "film"
        case .audio: return "music.note"
        case .image: return "photo"
        case .other: return "doc"
        }
    }
}

struct PlaylistView: View {
    @EnvironmentObject var store: MediaStore
    @State private var newName = ""
    @State private var showNew = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.playlists) { playlist in
                    NavigationLink {
                        PlaylistDetailView(playlist: playlist)
                    } label: {
                        HStack {
                            Image(systemName: "list.bullet.rectangle")
                            Text(playlist.name)
                            Spacer()
                            Text("\(playlist.itemIDs.count) 首/支")
                                .foregroundColor(Theme.textSecondary)
                        }
                    }
                }
                .onDelete { offsets in
                    store.playlists.remove(atOffsets: offsets)
                }
            }
            .overlay {
                if store.playlists.isEmpty {
                    Text("尚無播放清單").foregroundColor(Theme.textSecondary)
                }
            }
            .navigationTitle("播放清單")
            .themedList()
            .toolbar {
                Button {
                    showNew = true
                } label: { Image(systemName: "plus") }
            }
            .alert("新增播放清單", isPresented: $showNew) {
                TextField("名稱", text: $newName)
                Button("取消", role: .cancel) { newName = "" }
                Button("新增") {
                    let name = newName.trimmingCharacters(in: .whitespaces)
                    if !name.isEmpty { store.addPlaylist(name: name) }
                    newName = ""
                }
            }
        }
    }
}

struct PlaylistDetailView: View {
    var playlist: Playlist
    @EnvironmentObject var store: MediaStore

    var body: some View {
        List(store.items(in: playlist)) { item in
            NavigationLink {
                PlayerScreen(item: item)
            } label: {
                HStack {
                    Image(systemName: item.kind == .audio ? "music.note" : "film")
                    Text(item.name).lineLimit(1)
                }
            }
        }
        .navigationTitle(playlist.name)
            .themedList()
    }
}

struct DownloadsView: View {
    @EnvironmentObject var downloads: DownloadManager

    var body: some View {
        NavigationStack {
            List(downloads.tasks) { task in
                VStack(alignment: .leading, spacing: 6) {
                    Text(task.name).lineLimit(1)
                    ProgressView(value: task.progress)
                    HStack {
                        Text(task.state).font(.caption).foregroundColor(Theme.textSecondary)
                        Spacer()
                        if task.state == "下載中" {
                            Button("取消") { downloads.cancel(task) }
                                .font(.caption)
                        }
                    }
                }
            }
            .overlay {
                if downloads.tasks.isEmpty {
                    Text("尚無下載任務").foregroundColor(Theme.textSecondary)
                }
            }
            .navigationTitle("下載管理")
            .themedList()
        }
    }
}
