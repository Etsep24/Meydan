import SwiftUI

struct AdminPanelView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void
    let onOpenProfile: (String) -> Void

    @State private var selectedTab = 0
    @State private var searchQuery = ""
    @State private var announcementText = ""
    @State private var postToDelete: Post? = nil

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Yönetim Paneli", onBack: onBack)

            if !currentUser.isMeydanAdmin {
                Spacer()
                LiquidGlassCard {
                    Text("Bu alana yalnızca @meydantr resmi yöneticileri erişebilir.")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.textSecondary)
                }
                .padding()
                Spacer()
            } else {
                metricsHeader

                LiquidSlidingTabs(tabs: ["Gönderiler", "Kullanıcılar", "Araçlar"], selectedIndex: selectedTab) { idx in
                    selectedTab = idx
                }

                if selectedTab != 2 {
                    LiquidSearchBar(query: $searchQuery, placeholder: selectedTab == 0 ? "Gönderi veya @kullanıcı ara" : "Kullanıcı ara")
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                }

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        if selectedTab == 0 {
                            postsModerationTab
                        } else if selectedTab == 1 {
                            usersModerationTab
                        } else {
                            toolsTab
                        }
                        Spacer().frame(height: 50)
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .alert("Gönderiyi Sil", isPresented: Binding(
            get: { postToDelete != nil },
            set: { if !$0 { postToDelete = nil } }
        )) {
            Button("Vazgeç", role: .cancel) { postToDelete = nil }
            Button("Kalıcı Olarak Sil", role: .destructive) {
                if let target = postToDelete {
                    Task { await store.deletePost(target) }
                }
                postToDelete = nil
            }
        } message: {
            Text("@\(postToDelete?.authorUsername ?? "") kullanıcısının gönderisi tüm platformdan silinecek.")
        }
    }

    private var metricsHeader: some View {
        HStack(spacing: 8) {
            metricTile("Üye", value: "\(store.profiles.count)")
            metricTile("Gönderi", value: "\(store.posts.filter { !$0.isReply }.count)")
            metricTile("Onaylı", value: "\(store.profiles.filter(\.isVerified).count)")
            metricTile("Sabit", value: "\(store.posts.filter(\.isPinned).count)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    private func metricTile(_ label: String, value: String) -> some View {
        LiquidGlassCard(padding: 10) {
            VStack(spacing: 2) {
                Text(value)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(palette.accent)
                Text(label)
                    .font(.system(size: 11.5))
                    .foregroundStyle(palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var postsModerationTab: some View {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let list = store.posts.filter {
            q.isEmpty || $0.content.lowercased().contains(q) || $0.authorUsername.lowercased().contains(q) || $0.authorName.lowercased().contains(q)
        }
        return ForEach(list) { post in
            LiquidGlassCard(elevated: post.isPinned, padding: 13) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        UserAvatar(name: post.authorName, avatarUrl: post.authorAvatarUrl, size: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 4) {
                                Text(post.authorName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                if post.authorVerified {
                                    VerifiedBadge(badgeColor: post.authorBadgeColor, size: 13)
                                }
                            }
                            Text("@\(post.authorUsername) • \(post.timeAgo)")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.textSecondary)
                        }
                        Spacer()
                        if post.isPinned {
                            Text("SABİT")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.accent)
                                .clipShape(Capsule())
                        }
                    }

                    Text(post.content.isEmpty ? "(Medya)" : post.content)
                        .font(.system(size: 14))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(4)

                    HStack(spacing: 10) {
                        Button {
                            Task { await store.adminTogglePin(post) }
                        } label: {
                            Label(post.isPinned ? "Sabiti Kaldır" : "Üste Sabitle", systemImage: "pin.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(palette.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .background(palette.accent.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            postToDelete = post
                        } label: {
                            Label("Sil", systemImage: "trash.fill")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(MeydanColors.crimson)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .background(MeydanColors.crimson.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 14)
        }
    }

    private var usersModerationTab: some View {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let list = store.profiles.filter {
            q.isEmpty || $0.displayName.lowercased().contains(q) || $0.username.lowercased().contains(q)
        }
        return ForEach(list) { user in
            LiquidGlassCard(padding: 13) {
                VStack(alignment: .leading, spacing: 10) {
                    Button { onOpenProfile(user.id) } label: {
                        HStack(spacing: 10) {
                            UserAvatar(name: user.displayName, avatarUrl: user.avatarUrl, size: 42)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(user.displayName)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                    if user.isVerified {
                                        VerifiedBadge(badgeColor: user.badgeColor, size: 14)
                                    }
                                    if user.isMeydanAdmin {
                                        Text("ADMIN")
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(palette.accent)
                                            .clipShape(Capsule())
                                    }
                                }
                                Text("@\(user.username)")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            modActionChip(
                                title: user.isVerified && user.badgeColor != "gold" ? "Mavi Tiki Kaldır" : "Mavi Tik Ver",
                                active: user.isVerified && user.badgeColor != "gold",
                                color: MeydanColors.blue
                            ) {
                                let grant = !(user.isVerified && user.badgeColor != "gold")
                                Task {
                                    await store.adminUpdateUserModeration(
                                        targetUser: user,
                                        isVerified: grant,
                                        badgeColor: grant ? "blue" : "none",
                                        isAdmin: user.isAdmin,
                                        isSuspended: user.isSuspended
                                    )
                                }
                            }

                            modActionChip(
                                title: user.isVerified && user.badgeColor == "gold" ? "Altın Tiki Kaldır" : "Altın Tik Ver",
                                active: user.isVerified && user.badgeColor == "gold",
                                color: MeydanColors.gold
                            ) {
                                let grant = !(user.isVerified && user.badgeColor == "gold")
                                Task {
                                    await store.adminUpdateUserModeration(
                                        targetUser: user,
                                        isVerified: grant,
                                        badgeColor: grant ? "gold" : "none",
                                        isAdmin: user.isAdmin,
                                        isSuspended: user.isSuspended
                                    )
                                }
                            }

                            modActionChip(
                                title: user.isAdmin ? "Yöneticiyi Al" : "Yönetici Yap",
                                active: user.isAdmin,
                                color: palette.accent
                            ) {
                                Task {
                                    await store.adminUpdateUserModeration(
                                        targetUser: user,
                                        isVerified: user.isVerified,
                                        badgeColor: user.badgeColor,
                                        isAdmin: !user.isAdmin,
                                        isSuspended: user.isSuspended
                                    )
                                }
                            }

                            if user.id != currentUser.id {
                                modActionChip(
                                    title: user.isSuspended ? "Engeli Kaldır" : "Askıya Al",
                                    active: user.isSuspended,
                                    color: MeydanColors.crimson
                                ) {
                                    Task {
                                        await store.adminUpdateUserModeration(
                                            targetUser: user,
                                            isVerified: user.isVerified,
                                            badgeColor: user.badgeColor,
                                            isAdmin: user.isAdmin,
                                            isSuspended: !user.isSuspended
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
        }
    }

    private func modActionChip(title: String, active: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(active ? .white : color)
                .padding(.horizontal, 11)
                .frame(height: 32)
                .background(active ? color : color.opacity(0.12))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var toolsTab: some View {
        VStack(spacing: 12) {
            LiquidGlassCard(elevated: true) {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Resmi Duyuru Yayınla", systemImage: "megaphone.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(palette.accent)

                    Text("Bu duyuru tüm kullanıcıların akışında en üstte sabit olarak görünür.")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.textSecondary)

                    TextField("Resmi duyuru metnini yazın...", text: $announcementText, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(12)
                        .background(palette.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    LiquidCapsuleButton(
                        title: "Yayınla ve Sabitle",
                        icon: "pin.fill",
                        isEnabled: !announcementText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                        isLoading: store.isPublishingPost
                    ) {
                        let text = announcementText.trimmingCharacters(in: .whitespacesAndNewlines)
                        announcementText = ""
                        Task {
                            _ = await store.createPost(content: text, isPinned: true)
                        }
                    }
                }
            }
            .padding(.horizontal, 14)

            if !store.communities.isEmpty {
                LiquidGlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Topluluk Yönetimi")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(palette.textPrimary)

                        ForEach(store.communities) { comm in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(comm.name).font(.system(size: 14, weight: .semibold))
                                    Text(comm.category).font(.system(size: 12)).foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                                Button {
                                    Task { await store.adminDeleteCommunity(comm.id) }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(MeydanColors.crimson)
                                        .frame(width: 34, height: 34)
                                }
                            }
                            if comm.id != store.communities.last?.id {
                                Divider().overlay(palette.border)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
            }
        }
    }
}
