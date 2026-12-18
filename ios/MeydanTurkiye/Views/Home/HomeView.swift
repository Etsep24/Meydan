import SwiftUI

struct HomeView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onOpenDrawer: () -> Void
    let onNavigate: (AppRoute) -> Void
    let onReply: (Post) -> Void
    let onRepost: (Post) -> Void
    let onShare: (Post) -> Void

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
                    MeydanLogo(size: 28)
                },
                actions: {
                    Button {
                        onNavigate(.findFriends)
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 38, height: 38)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }
            )

            LiquidSlidingTabs(
                tabs: [strings.tabForYou, strings.tabFollowing, strings.tabPeople],
                selectedIndex: store.selectedFeedFilter
            ) { idx in
                store.selectedFeedFilter = idx
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    if !store.dismissedProfilePrompt && currentUser.bio.isEmpty && store.selectedFeedFilter != 2 {
                        profilePromptCard
                    }

                    if let err = store.feedError, !err.isEmpty, store.posts.isEmpty {
                        LiquidGlassCard(elevated: true) {
                            VStack(spacing: 10) {
                                Text(err)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(MeydanColors.crimson)
                                LiquidCapsuleButton(title: "Yeniden Dene") {
                                    Task { await store.refreshAll() }
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }

                    if store.selectedFeedFilter == 2 {
                        peopleSuggestionsSection
                    } else {
                        let displayedPosts = filteredPosts
                        if store.isFeedLoading && displayedPosts.isEmpty {
                            ProgressView()
                                .padding(.top, 50)
                        } else if displayedPosts.isEmpty {
                            emptyFeedCard(strings: strings)
                        } else {
                            ForEach(displayedPosts) { post in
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

                    Spacer().frame(height: 110)
                }
            }
            .refreshable {
                await store.refreshAll()
            }
        }
        .background(palette.background)
    }

    private var filteredPosts: [Post] {
        let base = store.posts.filter { !$0.isReply }
        if store.selectedFeedFilter == 1 {
            let followedIds = Set(store.profiles.filter(\.isFollowedByMe).map(\.id))
            return base.filter { $0.isPinned || $0.authorId == currentUser.id || followedIds.contains($0.authorId) }
        }
        return base
    }

    private var profilePromptCard: some View {
        LiquidGlassCard(elevated: true, padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Profilini tamamla")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                    Spacer()
                    Button {
                        withAnimation { store.dismissedProfilePrompt = true }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.textSecondary)
                            .frame(width: 28, height: 28)
                    }
                }
                Text("Biyografi ve fotoğraf ekleyerek Meydan'da kendini tanıt.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(palette.textSecondary)
                LiquidCapsuleButton(title: "Profili Düzenle", icon: "pencil") {
                    onNavigate(.editProfile)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    private func emptyFeedCard(strings: AppStrings) -> some View {
        LiquidGlassCard(elevated: true) {
            VStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 32))
                    .foregroundStyle(palette.accent)
                Text(strings.emptyPostsTitle)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                Text(strings.emptyPostsDesc)
                    .font(.system(size: 13.5))
                    .foregroundStyle(palette.textSecondary)
                    .multilineTextAlignment(.center)
                LiquidCapsuleButton(title: "Kişi Bul") {
                    onNavigate(.findFriends)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 14)
        .padding(.top, 20)
    }

    private var peopleSuggestionsSection: some View {
        let others = store.profiles.filter { $0.id != currentUser.id }
        return VStack(spacing: 10) {
            if others.isEmpty {
                LiquidGlassCard {
                    Text("Henüz başka kullanıcı görünmüyor.")
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
            } else {
                ForEach(others) { user in
                    LiquidGlassCard(padding: 14) {
                        HStack(spacing: 12) {
                            Button { onNavigate(.profile(userId: user.id)) } label: {
                                UserAvatar(name: user.displayName, avatarUrl: user.avatarUrl, size: 46)
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 4) {
                                    Text(user.displayName)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    if user.isVerified {
                                        VerifiedBadge(badgeColor: user.badgeColor, size: 14)
                                    }
                                }
                                Text("@\(user.username)")
                                    .font(.system(size: 13))
                                    .foregroundStyle(palette.textSecondary)
                                if !user.bio.isEmpty {
                                    Text(user.bio)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(2)
                                }
                            }

                            Spacer()

                            Button {
                                Task { await store.toggleFollow(user.id) }
                            } label: {
                                Text(user.isFollowedByMe ? "Takip" : "Takip et")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(user.isFollowedByMe ? palette.textPrimary : .white)
                                    .padding(.horizontal, 14)
                                    .frame(height: 34)
                                    .background(user.isFollowedByMe ? palette.secondarySurface : palette.accent)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }
        }
        .padding(.top, 8)
    }
}
