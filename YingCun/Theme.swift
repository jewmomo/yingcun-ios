import SwiftUI
import UIKit

/// 整齊簡潔向量風格：與工程助手一致的深藍底＋金色點綴。
enum Theme {
    static let background = Color(red: 0.043, green: 0.078, blue: 0.141)   // 深藍 #0B1424
    static let surface = Color(red: 0.078, green: 0.118, blue: 0.196)      // 卡片 #141E32
    static let surfaceRaised = Color(red: 0.110, green: 0.157, blue: 0.251)
    static let gold = Color(red: 0.961, green: 0.702, blue: 0.004)         // 金 #F5B301
    static let goldSoft = Color(red: 0.961, green: 0.702, blue: 0.004).opacity(0.14)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.62)
    static let border = Color.white.opacity(0.10)
    static let danger = Color(red: 0.918, green: 0.302, blue: 0.302)

    static let corner: CGFloat = 14
    static let spacing: CGFloat = 12

    /// 統一導覽列／分頁列外觀：深藍底、細分隔線、金色選取。
    static func applyAppearance() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(background)
        nav.shadowColor = UIColor(border)
        nav.titleTextAttributes = [.foregroundColor: UIColor.white]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(gold)

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(background)
        tab.shadowColor = UIColor(border)
        tab.stackedLayoutAppearance.selected.iconColor = UIColor(gold)
        tab.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor(gold)]
        tab.stackedLayoutAppearance.normal.iconColor = UIColor(textSecondary)
        tab.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor(textSecondary)]
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }
}

/// 卡片：細邊框、圓角、統一內距。
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Theme.spacing)
            .background(Theme.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }

    /// 列表／表單統一深藍底，隱藏系統預設底色。
    func themedList() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Theme.background)
    }
}

/// 主要按鈕：金底深藍字、圓角膠囊。
struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(Theme.background)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Theme.gold.opacity(configuration.isPressed ? 0.75 : 1))
            .clipShape(Capsule())
    }
}

/// 次要按鈕：細邊框、金字。
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundColor(Theme.gold)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Theme.goldSoft.opacity(configuration.isPressed ? 0.6 : 1))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Theme.gold.opacity(0.45), lineWidth: 1))
    }
}

/// 統一線寬的 SF Symbol 圖示（向量感）。
struct ThemeIcon: View {
    let name: String
    var size: CGFloat = 20
    var color: Color = Theme.gold

    var body: some View {
        Image(systemName: name)
            .font(.system(size: size, weight: .regular))
            .symbolRenderingMode(.monochrome)
            .foregroundColor(color)
            .frame(width: size + 8, height: size + 8)
    }
}
