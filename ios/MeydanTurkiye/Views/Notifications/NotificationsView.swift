import SwiftUI

struct NotificationsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onOpenDrawer: () -> Void
    let onNavigate: (AppRoute) -> Void

    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            LiquidTopBar(
                leading: {
                    Button(action: onOpenDrawer) {
                        UserAvatar(name: currentUser.displayName, avatarUrl: currentUser.avatarUrl, size: 36)
                    }
                    .buttonStyle(.plain)
                },
                center: {
                    Text("Bildirimler")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                },
                actions: {
                    Button {
                        Task { await store.markAllNotificationsRead() }
                    } label: {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 38, height: 38)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }
            )

            LiquidSlidingTabs(tabs: ["Tümü", "Bahsedenler", "Onaylanmış"], selectedIndex: selectedTab) { idx in
                selectedTab = idx
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    let list = filteredNotifications
                    if list.isEmpty {
                        LiquidGlassCard(elevated: true) {
                            VStack(spacing: 10) {
                                Image(systemName: "bell.slash")
                                    .font(.system(size: 30))
                                    .foregroundStyle(palette.accent)
                                Text("Henüz bildirim yok")
                                    .font(.system(size: 16.5, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("Etkileşimler, yanıtlar ve takipler burada görünecek.")
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(palette.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 18)
                    } else {
                        ForEach(list) { item in
                            Button {
                                if let postId = item.targetPostId, !postId.isEmpty {
                                    onNavigate(.postDetail(postId: postId))
                                } else if let uid = item.targetUserId, !uid.isEmpty {
                                    onNavigate(.profile(userId: uid))
                                }
                            } label: {
                                LiquidGlassCard(elevated: !item.isRead, padding: 14) {
                                    HStack(alignment: .top, spacing: 12) {
                                        iconForType(item.type)
                                            .frame(width: 28, height: 28)

                                        UserAvatar(name: item.actorName, avatarUrl: item.actorAvatarUrl, size: 40)

                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 4) {
                                                Text(item.actorName)
                                                    .font(.system(size: 14.5, weight: .bold))
                                                    .foregroundStyle(palette.textPrimary)
                                                if item.actorVerified {
                                                    VerifiedBadge(size: 13)
                                                }
                                                Text("• \(item.timeAgo)")
                                                    .font(.system(size: 12))
                                                    .foregroundStyle(palette.textSecondary)
                                            }
                                            Text(item.message)
                                                .font(.system(size: 13.5))
                                                .foregroundStyle(palette.textPrimary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        Spacer()
                                    }
                                }
                                .padding(.horizontal, 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer().frame(height: 110)
                }
                .padding(.top, 8)
            }
            .refreshable {
                await store.refreshAll()
            }
        }
        .background(palette.background)
    }

    private var filteredNotifications: [NotificationItem] {
        store.notifications.filter { item in
            guard item.type != "call_invite" else { return false }
            if store.settings.chatOnlyNotifications && item.type != "message" && item.type != "reply" {
                return false
            }
            if selectedTab == 1 {
                return item.type == "reply" || item.type == "mention"
            } else if selectedTab == 2 {
                return item.actorVerified
            }
            return true
        }
    }

    private func iconForType(_ type: String) -> some View {
        let (name, color): (String, Color) = {
            switch type {
            case "like": return ("heart.fill", MeydanColors.crimson)
            case "repost": return ("arrow.2.squarepath", MeydanColors.emerald)
            case "follow": return ("person.fill.badge.plus", palette.accent)
            case "message": return ("bubble.left.fill", palette.accent)
            default: return ("bubble.right.fill", palette.accent)
            }
        }()
        return Image(systemName: name)
            .font(.system(size: 17))
            .foregroundStyle(color)
    }
}
