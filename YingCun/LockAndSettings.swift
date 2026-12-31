import SwiftUI
import LocalAuthentication

final class LockManager: ObservableObject {
    @Published var isLocked: Bool = false
    @AppStorage("lockEnabled") var lockEnabled: Bool = false
    @AppStorage("lockPassword") var lockPassword: String = ""

    init() {
        isLocked = UserDefaults.standard.bool(forKey: "lockEnabled")
    }

    func unlock(password: String) -> Bool {
        if password == lockPassword {
            isLocked = false
            return true
        }
        return false
    }

    func unlockWithBiometrics() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                               localizedReason: "解鎖影存檔案庫") { success, _ in
            DispatchQueue.main.async {
                if success { self.isLocked = false }
            }
        }
    }

    func lockNow() {
        if lockEnabled { isLocked = true }
    }
}

struct LockView: View {
    @EnvironmentObject var lock: LockManager
    @State private var password = ""
    @State private var wrong = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 56)).foregroundColor(Theme.gold)
                Text("影存已鎖定").font(.title2.bold())
                SecureField("輸入密碼", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 260)
                if wrong {
                    Text("密碼錯誤").foregroundColor(Theme.danger).font(.caption)
                }
                Button("解鎖") {
                    wrong = !lock.unlock(password: password)
                }
                .buttonStyle(GoldButtonStyle())
                Button {
                    lock.unlockWithBiometrics()
                } label: {
                    Label("用 Face ID / Touch ID 解鎖", systemImage: "faceid")
                }
            }
            .padding()
        }
        .onAppear { lock.unlockWithBiometrics() }
    }
}

struct SettingsView: View {
    @EnvironmentObject var lock: LockManager
    @State private var newPassword = ""
    @AppStorage("vpnServer") private var vpnServer = ""
    @AppStorage("vpnUsername") private var vpnUsername = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("檔案密碼鎖") {
                    Toggle("啟用密碼鎖", isOn: $lock.lockEnabled)
                    SecureField("設定密碼", text: $newPassword)
                    Button("儲存密碼") {
                        lock.lockPassword = newPassword
                        newPassword = ""
                    }
                    .disabled(newPassword.isEmpty)
                    Button("立即鎖定") { lock.lockNow() }
                        .disabled(!lock.lockEnabled)
                }

                Section("VPN 設定") {
                    TextField("伺服器位址（自備）", text: $vpnServer)
                        .autocapitalization(.none)
                    TextField("帳號", text: $vpnUsername)
                        .autocapitalization(.none)
                    Text("說明：本 App 不內建 VPN 伺服器。VPN 功能需自備伺服器（如家中 NAS 或自架 WireGuard／IKEv2），填入位址後至 iOS「設定 → 一般 → VPN」新增設定即可使用。此處僅保存你的設定資料，不會假裝已連線。")
                        .font(.caption).foregroundColor(Theme.textSecondary)
                }

                Section("關於") {
                    HStack {
                        Text("影存")
                        Spacer()
                        Text("1.0 免費版，全部功能開放").foregroundColor(Theme.textSecondary)
                    }
                    Text("瀏覽下載、離線播放、播放清單、密碼鎖、影片工具、小窗與雙影片播放，皆為本機功能。")
                        .font(.caption).foregroundColor(Theme.textSecondary)
                }
            }
            .navigationTitle("設定")
            .themedList()
        }
    }
}
