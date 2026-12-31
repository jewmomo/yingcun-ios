# 影存（iOS）

功能對應「Float－影片保存」的自製 iOS App，全部功能免費開放。程式碼、圖示、文案皆自行撰寫，未複製原 App。

## 功能

- 瀏覽器：WKWebView 邊瀏覽邊偵測頁面中的影片／音樂連結，列出可下載項目與解析度標籤
- 下載管理：背景下載、進度、取消
- 檔案庫：影片／音樂／圖片列表、分類篩選、匯入檔案、左滑刪除與密碼鎖標記
- 播放：AVPlayer、後台播放、小窗播放（PiP）、雙影片同時播放
- 播放清單：新增清單、把檔案加入清單
- 檔案密碼鎖：本地密碼＋Face ID／Touch ID 解鎖
- 影片工具：壓縮（中／低畫質）、影片轉音樂、消除音訊、剪切區間
- VPN 設定頁：保存自備伺服器位址與帳號；本 App 不內建 VPN 伺服器，需自備伺服器並至 iOS 系統設定新增 VPN，不會假裝已連線

## 如何取得 IPA（GitHub Actions 編譯）

本專案用 XcodeGen 產生 Xcode 專案，並附 GitHub Actions workflow，在 macOS runner 上編譯出**未簽章 IPA**，供你用自己的 Apple ID 短期簽章安裝。

1. 在 GitHub 建立一個新的 repository（公開或私人皆可；私人 repo 的 Actions 有免費額度）
2. 把本資料夾全部內容推上去：
   ```bash
   cd yingcun-ios
   git init
   git add .
   git commit -m "影存 iOS"
   git branch -M main
   git remote add origin https://github.com/<你的帳號>/<repo>.git
   git push -u origin main
   ```
3. 到 repo 的 **Actions** 分頁，選「Build unsigned IPA」，按 **Run workflow**（push 到 main 也會自動跑）
4. 等編譯完成（約數分鐘），點進該次執行，在下方 **Artifacts** 下載 `YingCun-unsigned-ipa`，解壓得到 `YingCun-unsigned.ipa`

## 用 AltStore／SideStore 簽章安裝（免費 Apple ID，7 天）

未簽章 IPA 不能直接安裝，必須用你自己的 Apple ID 簽章。免費帳號簽的 App **7 天到期**，到期前用 AltStore 重新整理（refresh）即可續期；免費帳號同時最多安裝 3 個自簽 App。

### AltStore（需電腦輔助一次）

1. 電腦（Windows 需先裝 iTunes 與 iCloud 的非 Microsoft Store 版；Mac 直接用 Finder）到 altstore.io 下載 AltServer 並安裝
2. iPhone 用傳輸線連電腦，AltServer 選單選 Install AltStore，輸入你的 Apple ID
3. iPhone 上：設定 → 一般 → VPN 與裝置管理 → 信任你的開發者憑證
4. 把 `YingCun-unsigned.ipa` 傳到 iPhone（AirDrop 或檔案 App），在 AltStore 的 My Apps 按「+」選 IPA 安裝
5. 之後 AltServer 在同一 Wi-Fi 開著時，AltStore 會自動續簽；或手動按 Refresh All

### SideStore（免電腦，第一次需配對檔）

1. 依 sidestore.io 說明安裝 SideStore 並匯入配對檔（pairing file）
2. 在 SideStore 內選 `YingCun-unsigned.ipa`，用你的 Apple ID 簽章安裝
3. 7 天內在 SideStore 按重新整理續期

## 本機編譯（有 Mac 時）

```bash
brew install xcodegen
xcodegen generate
open YingCun.xcodeproj
```

在 Xcode 選你的開發團隊（免費 Apple ID 即可）後直接 Run 到 iPhone。

## 注意事項

- 媒體偵測靠掃描網頁中的 video／audio 標籤與直連檔案；使用串流加密（DRM）或分段串流（HLS .m3u8）的網站，偵測到的可能是播放清單而非完整檔案，下載結果依網站而定
- 下載他人受版權保護的內容前，請確認你有權保存
- VPN 需自備伺服器，本 App 不提供伺服器
- 密碼鎖為本地保護，密碼存在裝置上，請勿忘記
