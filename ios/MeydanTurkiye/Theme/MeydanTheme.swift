import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

enum MeydanColors {
    static let blue = Color(hex: 0x007AFF)
    static let emerald = Color(hex: 0x00B87C)
    static let purple = Color(hex: 0x7C4DFF)
    static let orange = Color(hex: 0xFF6B00)
    static let crimson = Color(hex: 0xFF3B30)
    static let gold = Color(hex: 0xF5A623)

    static let lightBackground = Color(hex: 0xF5F5F7)
    static let lightCard = Color.white
    static let lightBorder = Color(hex: 0xE5E5EA)
    static let lightTextPrimary = Color(hex: 0x1C1C1E)
    static let lightTextSecondary = Color(hex: 0x636366)

    static let darkBackground = Color.black
    static let darkCard = Color(hex: 0x1C1C1E)
    static let darkBorder = Color(hex: 0x2C2C2E)
    static let darkTextPrimary = Color(hex: 0xF5F5F7)
    static let darkTextSecondary = Color(hex: 0xAEAEB2)
}

struct MeydanPalette {
    let isDark: Bool
    let accent: Color
    let cornerRadius: CGFloat
    let fontScale: CGFloat

    var background: Color { isDark ? MeydanColors.darkBackground : MeydanColors.lightBackground }
    var card: Color { isDark ? MeydanColors.darkCard : MeydanColors.lightCard }
    var elevatedCard: Color { isDark ? Color(hex: 0x242426) : MeydanColors.lightCard }
    var border: Color { isDark ? MeydanColors.darkBorder : MeydanColors.lightBorder }
    var textPrimary: Color { isDark ? MeydanColors.darkTextPrimary : MeydanColors.lightTextPrimary }
    var textSecondary: Color { isDark ? MeydanColors.darkTextSecondary : MeydanColors.lightTextSecondary }
    var secondarySurface: Color { isDark ? Color(hex: 0x2C2C2E).opacity(0.6) : MeydanColors.lightBackground }
}

private struct MeydanPaletteKey: EnvironmentKey {
    static let defaultValue = MeydanPalette(
        isDark: false,
        accent: MeydanColors.blue,
        cornerRadius: 16,
        fontScale: 1.0
    )
}

extension EnvironmentValues {
    var meydanPalette: MeydanPalette {
        get { self[MeydanPaletteKey.self] }
        set { self[MeydanPaletteKey.self] = newValue }
    }
}

struct AppStrings {
    let navHome: String
    let navExplore: String
    let navCommunities: String
    let navNotifications: String
    let navChat: String
    let tabForYou: String
    let tabFollowing: String
    let tabPeople: String
    let emptyPostsTitle: String
    let emptyPostsDesc: String
    let emptyInboxTitle: String
    let emptyInboxDesc: String
    let settingsTitle: String

    static func forLanguage(_ language: String) -> AppStrings {
        if language.caseInsensitiveCompare("İngilizce") == .orderedSame ||
            language.caseInsensitiveCompare("English") == .orderedSame {
            return AppStrings(
                navHome: "Home",
                navExplore: "Explore",
                navCommunities: "Groups",
                navNotifications: "Alerts",
                navChat: "Chat",
                tabForYou: "For you",
                tabFollowing: "Following",
                tabPeople: "People",
                emptyPostsTitle: "No posts yet",
                emptyPostsDesc: "Follow people or share the first post to fill your feed.",
                emptyInboxTitle: "Your inbox is empty",
                emptyInboxDesc: "Tap a profile or the + button to start a new conversation.",
                settingsTitle: "Settings"
            )
        }
        return AppStrings(
            navHome: "Ana Sayfa",
            navExplore: "Keşfet",
            navCommunities: "Topluluk",
            navNotifications: "Bildirim",
            navChat: "Sohbet",
            tabForYou: "Sana özel",
            tabFollowing: "Takip edilenler",
            tabPeople: "Kişiler",
            emptyPostsTitle: "Henüz gönderi yok",
            emptyPostsDesc: "Akışını doldurmak için kişileri takip et veya ilk paylaşımı sen yap.",
            emptyInboxTitle: "Gelen kutunuz boş",
            emptyInboxDesc: "Yeni bir sohbet başlatmak için aşağıdaki + butonuna veya profillere dokun.",
            settingsTitle: "Ayarlar"
        )
    }
}

struct LiquidGlassCard<Content: View>: View {
    @Environment(\.meydanPalette) private var palette
    var elevated: Bool = false
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(elevated ? palette.elevatedCard : palette.card)
            .clipShape(RoundedRectangle(cornerRadius: palette.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: palette.cornerRadius, style: .continuous)
                    .stroke(palette.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(palette.isDark ? 0.25 : 0.04), radius: elevated ? 10 : 4, y: 2)
    }
}

struct LiquidCapsuleButton: View {
    @Environment(\.meydanPalette) private var palette
    let title: String
    var icon: String? = nil
    var containerColor: Color? = nil
    var isEnabled: Bool = true
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        let bg = containerColor ?? palette.accent
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.85)
                } else if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(isEnabled ? bg : bg.opacity(0.4))
            .clipShape(Capsule())
        }
        .disabled(!isEnabled || isLoading)
    }
}

struct LiquidOutlinedCapsuleButton: View {
    @Environment(\.meydanPalette) private var palette
    let title: String
    var icon: String? = nil
    var textColor: Color? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(textColor ?? palette.textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(palette.card)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        }
    }
}

struct LiquidSlidingTabs: View {
    @Environment(\.meydanPalette) private var palette
    let tabs: [String]
    let selectedIndex: Int
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, tab in
                let isSelected = index == selectedIndex
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        onSelect(index)
                    }
                } label: {
                    Text(tab)
                        .font(.system(size: 13.5, weight: isSelected ? .bold : .medium))
                        .foregroundStyle(isSelected ? .white : palette.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(isSelected ? palette.accent : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(palette.card.opacity(0.92))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
    }
}

struct LiquidTopBar<Leading: View, Center: View, Actions: View>: View {
    @Environment(\.meydanPalette) private var palette
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var center: () -> Center
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        HStack(spacing: 10) {
            leading()
            Spacer(minLength: 4)
            center()
            Spacer(minLength: 4)
            actions()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .background(palette.card.opacity(0.75))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(palette.isDark ? 0.28 : 0.05), radius: 8, y: 2)
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 6)
    }
}

struct LiquidBackTopBar<Actions: View>: View {
    @Environment(\.meydanPalette) private var palette
    let title: String
    let onBack: () -> Void
    @ViewBuilder var actions: () -> Actions

    init(title: String, onBack: @escaping () -> Void, @ViewBuilder actions: @escaping () -> Actions = { EmptyView() }) {
        self.title = title
        self.onBack = onBack
        self.actions = actions
    }

    var body: some View {
        LiquidTopBar(
            leading: {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(palette.secondarySurface)
                        .clipShape(Circle())
                }
            },
            center: {
                Text(title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
            },
            actions: actions
        )
    }
}

struct LiquidSearchBar: View {
    @Environment(\.meydanPalette) private var palette
    @Binding var query: String
    var placeholder: String = "Ara"

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.textSecondary)
            TextField(placeholder, text: $query)
                .font(.system(size: 14.5))
                .foregroundStyle(palette.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(palette.textSecondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(palette.secondarySurface)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }
}
