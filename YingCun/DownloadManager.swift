import Foundation

struct DownloadTaskInfo: Identifiable {
    var id: Int
    var url: URL
    var name: String
    var progress: Double = 0
    var state: String = "下載中"
}

final class DownloadManager: NSObject, ObservableObject, URLSessionDownloadDelegate {
    @Published var tasks: [DownloadTaskInfo] = []
    var onFinish: ((URL) -> Void)?

    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.background(withIdentifier: "com.yingcun.downloads")
        config.sessionSendsLaunchEvents = true
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    func download(_ url: URL) {
        let task = session.downloadTask(with: url)
        DispatchQueue.main.async {
            self.tasks.insert(DownloadTaskInfo(id: task.taskIdentifier, url: url,
                                               name: url.lastPathComponent), at: 0)
        }
        task.resume()
    }

    func cancel(_ info: DownloadTaskInfo) {
        session.getAllTasks { tasks in
            tasks.first { $0.taskIdentifier == info.id }?.cancel()
        }
        DispatchQueue.main.async {
            if let i = self.tasks.firstIndex(where: { $0.id == info.id }) {
                self.tasks[i].state = "已取消"
            }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let p = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        DispatchQueue.main.async {
            if let i = self.tasks.firstIndex(where: { $0.id == downloadTask.taskIdentifier }) {
                self.tasks[i].progress = p
            }
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        guard let source = downloadTask.originalRequest?.url else { return }
        var name = source.lastPathComponent
        if name.isEmpty || !name.contains(".") {
            name = "media-\(Int(Date().timeIntervalSince1970)).mp4"
        }
        var dest = MediaStore.documentsURL.appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: dest.path) {
            dest = MediaStore.documentsURL.appendingPathComponent(
                "\(dest.deletingPathExtension().lastPathComponent)-\(Int(Date().timeIntervalSince1970)).\(dest.pathExtension)")
        }
        do {
            try FileManager.default.moveItem(at: location, to: dest)
            DispatchQueue.main.async {
                if let i = self.tasks.firstIndex(where: { $0.id == downloadTask.taskIdentifier }) {
                    self.tasks[i].progress = 1
                    self.tasks[i].state = "完成"
                }
                self.onFinish?(dest)
            }
        } catch {
            DispatchQueue.main.async {
                if let i = self.tasks.firstIndex(where: { $0.id == downloadTask.taskIdentifier }) {
                    self.tasks[i].state = "失敗"
                }
            }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error else { return }
        DispatchQueue.main.async {
            if let i = self.tasks.firstIndex(where: { $0.id == task.taskIdentifier }),
               self.tasks[i].state == "下載中" {
                self.tasks[i].state = "失敗：\(error.localizedDescription)"
            }
        }
    }
}
