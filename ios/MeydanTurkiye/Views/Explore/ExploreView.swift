import SwiftUI

struct ExploreView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onOpenDrawer: () -> Void
    let onNavigate: (AppRoute) -> Void
    let onReply: (Post) -> Void
    let onRepost: (Post) -> Void
    let onShare: (Post) -> Void

    @State private var query: String = ""
    @State private var selectedTab: Int = 0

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
                    LiquidSearchBar(query: $query, placeholder: "Meydan'da Ara")
                },
                actions: {
                    Button {
                        onNavigate(.settingsExplore)
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 38, height: 38)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }
            )

            LiquidSlidingTabs(
                tabs: ["Keşfet", "Videolar", "Haberler", "Spor"],
                selectedIndex: selectedTab
            ) { idx in
                selectedTab = idx
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        searchResultsSection
                    } else {
                        if store.settings.showLocalContentInExplore {
                            HStack(spacing: 6) {
                                Image(systemName: "mappin.and.ellipse")
                                    .font(.system(size: 12.5))
                                Text("Yerel Gündem • \(store.settings.exploreLocation)")
                                    .font(.system(size: 12.5, weight: .semibold))
                                Spacer()
                            }
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 16)
                            .padding(.top, 6)
                        }

                        if store.settings.showSmartStoriesInExplore && selectedTab == 0 {
                            LiquidGlassCard(elevated: true) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Öne Çıkan Akıllı Hikaye")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(palette.accent)
                                    Text(store.posts.first?.content ?? "Türkiye gündemindeki öne çıkan tartışmalar ve güncel paylaşımlar.")
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(3)
                                }
                            }
                            .padding(.horizontal, 14)
                        }

                        if selectedTab == 1 {
                            videosSection
                        } else {
                            trendsSection
                            filteredCategoryPostsSection
                        }
                    }

                    Spacer().frame(height: 110)
                }
                .padding(.top, 6)
            }
            .refreshable {
                await store.refreshAll()
            }
        }
        .background(palette.background)
    }

    private var searchResultsSection: some View {
        let q = query.lowercased()
        let matchedUsers = store.profiles.filter {
            $0.displayName.lowercased().contains(q) || $0.username.lowercased().contains(q)
        }
        let matchedPosts = store.posts.filter {
            !$0.isReply && ($0.content.lowercased().contains(q) || $0.authorName.lowercased().contains(q))
        }

        return VStack(alignment: .leading, spacing: 10) {
            if !matchedUsers.isEmpty {
                Text("Kişiler")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 16)

                ForEach(matchedUsers.prefix(5)) { user in
                    Button { onNavigate(.profile(userId: user.id)) } label: {
                        LiquidGlassCard(padding: 12) {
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
                                    }
                                    Text("@\(user.username)")
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                    .buttonStyle(.plain)
                }
            }

            ForEach(matchedPosts) { post in
                PostCard(
                    post: post,
                    currentUser: currentUser,
                    showContext: store.settings.showContextInTimeline,
                    onAuthorTap: { uid in onNavigate(.profile(userId: uid)) },
                    onPostTap: { p in onNavigate(.postDetail(postId: p.id)) },
                    onReplyTap: onReply,
                    onRepostTap: onRepost,
                    onLikeTap: { p in Task { await store.toggleLike(p) } },
                    onBookmarkTap: { p in Task { await store.toggleBookmark(p) } },
                    onShareTap: onShare,
                    onMediaTap: { p in store.expandedMediaPost = p },
                    onDeleteTap: { p in Task { await store.deletePost(p) } },
                    onTogglePinTap: { p in Task { await store.adminTogglePin(p) } }
                )
            }
        }
    }

    private var trendsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !store.trends.isEmpty {
                ForEach(store.trends.prefix(6)) { trend in
                    Button {
                        query = trend.title
                    } label: {
                        LiquidGlassCard(padding: 14) {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(trend.category)
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(palette.textSecondary)
                                    Text(trend.title)
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text("\(trend.postCount) gönderi")
                                        .font(.system(size: 12))
                                        .foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .foregroundStyle(palette.accent)
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var videosSection: some View {
        let videoPosts = store.posts.filter { $0.isVideo && !($0.mediaUrl ?? "").isEmpty }
        return VStack(spacing: 12) {
            if videoPosts.isEmpty {
                LiquidGlassCard {
                    Text("Henüz paylaşılmış video bulunmuyor.")
                        .font(.system(size: 14.5))
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(.horizontal, 14)
            } else {
                ForEach(videoPosts) { post in
                    PostCard(
                        post: post,
                        currentUser: currentUser,
                        showContext: false,
                        onAuthorTap: { uid in onNavigate(.profile(userId: uid)) },
                        onPostTap: { _ in store.expandedMediaPost = post },
                        onReplyTap: onReply,
                        onRepostTap: onRepost,
                        onLikeTap: { p in Task { await store.toggleLike(p) } },
                        onBookmarkTap: { p in Task { await store.toggleBookmark(p) } },
                        onShareTap: onShare,
                        onMediaTap: { p in store.expandedMediaPost = p },
                        onDeleteTap: { p in Task { await store.deletePost(p) } },
                        onTogglePinTap: { p in Task { await store.adminTogglePin(p) } }
                    )
                }
            }
        }
    }

    private var filteredCategoryPostsSection: some View {
        let posts = store.posts.filter { p in
            guard !p.isReply else { return false }
            if selectedTab == 2 {
                return p.category.localizedCaseInsensitiveContains("Haber") || p.category.localizedCaseInsensitiveContains("Gündem") || p.isPinned
            } else if selectedTab == 3 {
                return p.category.localizedCaseInsensitiveContains("Spor") || p.content.localizedCaseInsensitiveContains("spor")
            }
            return true
        }
        return ForEach(posts) { post in
            PostCard(
                post: post,
                currentUser: currentUser,
                showContext: store.settings.showContextInTimeline,
                onAuthorTap: { uid in onNavigate(.profile(userId: uid)) },
                onPostTap: { p in onNavigate(.postDetail(postId: p.id)) },
                onReplyTap: onReply,
                onRepostTap: onRepost,
                onLikeTap: { p in Task { await store.toggleLike(p) } },
                onBookmarkTap: { p in Task { await store.toggleBookmark(p) } },
                onShareTap: onShare,
                onMediaTap: { p in store.expandedMediaPost = p },
                onDeleteTap: { p in Task { await store.deletePost(p) } },
                onTogglePinTap: { p in Task { await store.adminTogglePin(p) } }
            )
        }
    }
}
