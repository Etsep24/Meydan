import SwiftUI

struct SideDrawerView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onClose: () -> Void
    let onSelectDestination: (DrawerDestination) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button {
                        onClose()
                        onSelectDestination(.profile)
                    } label: {
                        UserAvatar(name: currentUser.displayName, avatarUrl: currentUser.avatarUrl, size: 54)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }

                HStack(spacing: 5) {
                    Text(currentUser.displayName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                    if currentUser.isVerified {
                        VerifiedBadge(badgeColor: currentUser.badgeColor, size: 17)
                    }
                }

                Text("@\(currentUser.username)")
                    .font(.system(size: 13.5))
                    .foregroundStyle(palette.textSecondary)

                if currentUser.isMeydanAdmin {
                    HStack(spacing: 5) {
                        Image(systemName: "shield.checkmark.fill")
                            .font(.system(size: 11.5))
                        Text("Resmi Yönetici")
                            .font(.system(size: 11.5, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.accent)
                    .clipShape(Capsule())
                }

                HStack(spacing: 14) {
                    Text("**\(currentUser.followingCount)** Takip edilen")
                    Text("**\(currentUser.followersCount)** Takipçi")
                }
                .font(.system(size: 13))
                .foregroundStyle(palette.textSecondary)
                .padding(.top, 2)
            }
            .padding(20)

            Divider().overlay(palette.border)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 4) {
                    drawerItem("Profil", icon: "person.fill") { onSelectDestination(.profile) }

                    if currentUser.isMeydanAdmin {
                        drawerItem("Yönetim Paneli", icon: "shield.lefthalf.filled", badge: "ADMIN") {
                            onSelectDestination(.adminPanel)
                        }
                    }

                    drawerItem("Topluluklar", icon: "person.2.fill") { onSelectDestination(.communities) }
                    drawerItem("Yer İşaretleri", icon: "bookmark.fill") { onSelectDestination(.bookmarks) }
                    drawerItem("Listeler", icon: "list.bullet.rectangle.portrait") { onSelectDestination(.lists) }
                    drawerItem("İçerik Üretici Stüdyosu", icon: "chart.line.uptrend.xyaxis") { onSelectDestination(.creatorStudio) }
                    drawerItem("Ayarlar ve Gizlilik", icon: "gearshape.fill") { onSelectDestination(.settings) }
                    drawerItem("Yardım Merkezi", icon: "questionmark.circle") { onSelectDestination(.helpCenter) }
                }
                .padding(12)
            }

            Divider().overlay(palette.border)

            HStack {
                Button {
                    store.toggleQuickDarkMode()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: palette.isDark ? "sun.max.fill" : "moon.fill")
                            .font(.system(size: 16))
                        Text(palette.isDark ? "Açık Tema" : "Koyu Tema")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(palette.textPrimary)
                    .padding(.vertical, 8)
                }

                Spacer()

                Button {
                    onClose()
                    store.signOut()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Çıkış Yap")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(MeydanColors.crimson)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(MeydanColors.crimson.opacity(0.1))
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(maxWidth: 310, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .background(palette.card.opacity(0.9))
        .overlay(alignment: .trailing) {
            Rectangle().frame(width: 1).foregroundStyle(palette.border)
        }
    }

    private func drawerItem(_ title: String, icon: String, badge: String? = nil, action: @escaping () -> Void) -> some View {
        Button {
            onClose()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(badge != nil ? palette.accent : palette.textPrimary)
                    .frame(width: 26)
                Text(title)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if let badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(palette.accent)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
