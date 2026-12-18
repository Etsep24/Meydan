import SwiftUI

struct ChatInboxView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onOpenDrawer: () -> Void
    let onOpenChat: (String, String) -> Void
    let onOpenSettings: () -> Void

    @State private var searchQuery = ""
    @State private var showArchived = false

    var body: some View {
        let strings = AppStrings.forLanguage(store.settings.appLanguage)

        VStack(spacing: 0) {
            LiquidTopBar(
                leading: {
                    Button(action: onOpenDrawer) {
                        UserAvatar(name: currentUser.displayName, avatarUrl: currentUser.avatarUrl, size: 36)
                    }
                    .buttonStyle(.plain)
                },
                center: {
                    Text("Sohbet")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                },
                actions: {
                    HStack(spacing: 6) {
                        Button {
                            withAnimation { showArchived.toggle() }
                        } label: {
                            Image(systemName: showArchived ? "tray.full.fill" : "archivebox")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(showArchived ? palette.accent : palette.textPrimary)
                                .frame(width: 36, height: 36)
                                .background(palette.secondarySurface)
                                .clipShape(Circle())
                        }
                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(palette.textPrimary)
                                .frame(width: 36, height: 36)
                                .background(palette.secondarySurface)
                                .clipShape(Circle())
                        }
                    }
                }
            )

            LiquidSearchBar(query: $searchQuery, placeholder: "Mesaj veya kişi ara")
                .padding(.horizontal, 14)
                .padding(.vertical, 6)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    let list = filteredConversations
                    if store.isConversationsLoading && list.isEmpty {
                        ProgressView().padding(.top, 40)
                    } else if list.isEmpty {
                        LiquidGlassCard(elevated: true) {
                            VStack(spacing: 8) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.system(size: 32))
                                    .foregroundStyle(palette.accent)
                                Text(showArchived ? "Arşivlenmiş sohbet yok" : strings.emptyInboxTitle)
                                    .font(.system(size: 16.5, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                Text(strings.emptyInboxDesc)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(palette.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 10)
                    } else {
                        ForEach(list) { conv in
                            Button {
                                onOpenChat(conv.id, conv.peerProfile.id)
                            } label: {
                                LiquidGlassCard(elevated: true, padding: 13) {
                                    HStack(spacing: 12) {
                                        UserAvatar(name: conv.peerProfile.displayName, avatarUrl: conv.peerProfile.avatarUrl, size: 48)

                                        VStack(alignment: .leading, spacing: 4) {
                                            HStack(spacing: 4) {
                                                Text(conv.peerProfile.displayName)
                                                    .font(.system(size: 15.5, weight: .bold))
                                                    .foregroundStyle(palette.textPrimary)
                                                    .lineLimit(1)
                                                if conv.peerProfile.isVerified {
                                                    VerifiedBadge(badgeColor: conv.peerProfile.badgeColor, size: 14)
                                                }
                                                Text("@\(conv.peerProfile.username)")
                                                    .font(.system(size: 12.5))
                                                    .foregroundStyle(palette.textSecondary)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(conv.lastMessageTime)
                                                    .font(.system(size: 11.5))
                                                    .foregroundStyle(palette.textSecondary)
                                            }
                                            Text(conv.lastMessage.isEmpty ? "Sohbeti açmak için dokun" : conv.lastMessage)
                                                .font(.system(size: 13.5))
                                                .foregroundStyle(palette.textSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                }
                                .padding(.horizontal, 14)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    Task { await store.toggleArchiveConversation(conv) }
                                } label: {
                                    Label(conv.isArchived ? "Arşivden çıkar" : "Arşivle", systemImage: "archivebox")
                                }
                            }
                        }
                    }

                    let suggestedPeers = availablePeers
                    if !suggestedPeers.isEmpty {
                        Text("Sohbet Başlatabileceğin Kişiler")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.top, 12)

                        ForEach(suggestedPeers) { peer in
                            LiquidGlassCard(padding: 12) {
                                HStack(spacing: 12) {
                                    UserAvatar(name: peer.displayName, avatarUrl: peer.avatarUrl, size: 44)
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 4) {
                                            Text(peer.displayName)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundStyle(palette.textPrimary)
                                            if peer.isVerified {
                                                VerifiedBadge(badgeColor: peer.badgeColor, size: 13.5)
                                            }
                                        }
                                        Text("@\(peer.username)")
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer()
                                    Button {
                                        Task {
                                            let conv = await store.startOrOpenConversation(peer: peer)
                                            onOpenChat(conv.id, peer.id)
                                        }
                                    } label: {
                                        Text("Mesaj yaz")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 14)
                                            .frame(height: 34)
                                            .background(palette.accent)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }

                    Spacer().frame(height: 110)
                }
                .padding(.top, 6)
            }
            .refreshable {
                await store.refreshConversations()
            }
        }
        .background(palette.background)
        .task {
            await store.refreshConversations()
        }
    }

    private var filteredConversations: [Conversation] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.conversations.filter { conv in
            conv.isArchived == showArchived && (
                q.isEmpty ||
                conv.peerProfile.displayName.lowercased().contains(q) ||
                conv.peerProfile.username.lowercased().contains(q) ||
                conv.lastMessage.lowercased().contains(q)
            )
        }
    }

    private var availablePeers: [UserProfile] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.profiles.filter { p in
            p.id != currentUser.id && (
                q.isEmpty ||
                p.displayName.lowercased().contains(q) ||
                p.username.lowercased().contains(q)
            )
        }
    }
}
