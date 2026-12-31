import SwiftUI
import WebKit

struct BrowserView: View {
    @EnvironmentObject var store: MediaStore
    @EnvironmentObject var downloads: DownloadManager
    @State private var address = "https://"
    @State private var detected: [DetectedMedia] = []
    @State private var showDetected = false
    @State private var webView = WKWebView()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button { webView.goBack() } label: { Image(systemName: "chevron.left") }
                    Button { webView.goForward() } label: { Image(systemName: "chevron.right") }
                    TextField("輸入網址", text: $address)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .onSubmit { load() }
                    Button("前往") { load() }.buttonStyle(GoldButtonStyle())
                }
                .padding(8)

                WebViewRepresentable(webView: webView, onURLChange: { url in
                    if let url = url { address = url.absoluteString }
                })
            }
            .navigationTitle("瀏覽")
            .themedList()
            .toolbar {
                Button {
                    scan()
                } label: {
                    Label("偵測媒體 (\(detected.count))", systemImage: "arrow.down.circle")
                }
            }
            .sheet(isPresented: $showDetected) {
                DetectedListView(items: detected) { media in
                    downloads.onFinish = { url in store.register(fileAt: url) }
                    downloads.download(media.url)
                }
            }
            .onAppear {
                downloads.onFinish = { url in store.register(fileAt: url) }
                if webView.url == nil, let url = URL(string: "https://www.google.com") {
                    webView.load(URLRequest(url: url))
                }
            }
        }
    }

    private func load() {
        var text = address.trimmingCharacters(in: .whitespaces)
        if !text.hasPrefix("http") { text = "https://" + text }
        if let url = URL(string: text) {
            webView.load(URLRequest(url: url))
        }
    }

    private func scan() {
        let js = """
        (function() {
          var found = [];
          function push(u, label) { if (u) found.push({url: u, label: label || ''}); }
          document.querySelectorAll('video').forEach(function(v) {
            push(v.currentSrc || v.src, (v.videoWidth ? v.videoWidth + 'x' + v.videoHeight : '影片'));
            v.querySelectorAll('source').forEach(function(s) { push(s.src, s.type || '影片來源'); });
          });
          document.querySelectorAll('audio').forEach(function(a) {
            push(a.currentSrc || a.src, '音樂');
            a.querySelectorAll('source').forEach(function(s) { push(s.src, s.type || '音樂來源'); });
          });
          document.querySelectorAll('a[href]').forEach(function(a) {
            if (/\\.(mp4|mov|m4v|mp3|m4a|wav)(\\?|$)/i.test(a.href)) push(a.href, a.textContent.trim().slice(0, 40));
          });
          var seen = {}, out = [];
          found.forEach(function(f) { if (!seen[f.url]) { seen[f.url] = 1; out.push(f); } });
          return JSON.stringify(out);
        })()
        """
        webView.evaluateJavaScript(js) { result, _ in
            guard let json = result as? String,
                  let data = json.data(using: .utf8),
                  let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: String]]
            else {
                detected = []
                showDetected = true
                return
            }
            detected = rows.compactMap { row in
                guard let s = row["url"], let url = URL(string: s) else { return nil }
                let label = row["label"]?.isEmpty == false ? row["label"]! : url.lastPathComponent
                return DetectedMedia(url: url, label: label)
            }
            showDetected = true
        }
    }
}

struct DetectedListView: View {
    var items: [DetectedMedia]
    var onDownload: (DetectedMedia) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List(items) { media in
                HStack {
                    Image(systemName: media.kind == .audio ? "music.note" : "film")
                    VStack(alignment: .leading) {
                        Text(media.label).lineLimit(1)
                        Text(media.url.absoluteString)
                            .font(.caption).foregroundColor(Theme.textSecondary).lineLimit(1)
                    }
                    Spacer()
                    Button("下載") {
                        onDownload(media)
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .overlay {
                if items.isEmpty {
                    Text("此頁面沒有偵測到可下載的媒體\n請先播放影片再按偵測")
                        .multilineTextAlignment(.center)
                        .foregroundColor(Theme.textSecondary)
                }
            }
            .navigationTitle("可下載媒體")
            .themedList()
            .toolbar {
                Button("關閉") { dismiss() }
            }
        }
    }
}

struct WebViewRepresentable: UIViewRepresentable {
    var webView: WKWebView
    var onURLChange: (URL?) -> Void

    func makeUIView(context: Context) -> WKWebView {
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onURLChange: onURLChange) }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var onURLChange: (URL?) -> Void
        init(onURLChange: @escaping (URL?) -> Void) { self.onURLChange = onURLChange }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onURLChange(webView.url)
        }
    }
}
