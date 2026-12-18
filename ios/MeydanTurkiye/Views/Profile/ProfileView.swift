import SwiftUI

struct ProfileView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let userId: String
    let currentUser: UserProfile
    let onBack: () -> Void
    let onNavigate: (AppRoute) -> Void
    let onReply: (Post) -> Void
    let onRepost: (Post) -> Void
    let onShare: (Post) -> Void

    @State private var selectedTab = 0

    private var profile: UserProfile {
        if userId == currentUser.id { return currentUser }
        return store.profileById(userId) ?? UserProfile(id: userId, displayName: "Kullanıcı", username: "kullanici")
    }

    private var isMine: Bool { profile.id == currentUser.id }

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: profile.displayName, onBack: onBack) {
                if isMine {
                    Button { onNavigate(.settingsMain) } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 36, height: 36)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .bottomLeading) {
                        Group {
                            if let cover = profile.coverUrl, let url = URL(string: cover), !cover.isEmpty {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let img): img.resizable().scaledToFill()
                                    default: bannerGradient
                                    }
                                }
                            } else {
                                bannerGradient
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 135)
                        .clipped()

                        UserAvatar(name: profile.displayName, avatarUrl: profile.avatarUrl, size: 78)
                            .overlay(Circle().stroke(palette.background, lineWidth: 3.5))
                            .offset(x: 16, y: 36)
                    }

                    HStack {
                        Spacer()
                        if isMine {
                            HStack(spacing: 8) {
                                if profile.isMeydanAdmin {
                                    Button { onNavigate(.adminPanel) } label: {
                                        Label("Yönetim Paneli", systemImage: "shield.checkmark.fill")
                                            .font(.system(size: 12.5, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .frame(height: 36)
                                            .background(palette.accent)
                                            .clipShape(Capsule())
                                    }
                                }
                                Button { onNavigate(.editProfile) } label: {
                                    Text("Profili Düzenle")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(palette.textPrimary)
                                        .padding(.horizontal, 14)
                                        .frame(height: 36)
                                        .background(palette.card)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
                                }
                            }
                        } else {
                            HStack(spacing: 8) {
                                Button {
                                    Task {
                                        let conv = await store.startOrOpenConversation(peer: profile)
                                        onNavigate(.chatDetail(conversationId: conv.id, peerId: profile.id))
                                    }
                                } label: {
                                    Image(systemName: "envelope.fill")
                                        .foregroundStyle(palette.textPrimary)
                                        .frame(width: 36, height: 36)
                                        .background(palette.card)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(palette.border, lineWidth: 1))
                                }
                                Button {
                                    store.startCall(peer: profile, isVideo: false)
                                } label: {
                                    Image(systemName: "phone.fill")
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 36, height: 36)
                                        .background(palette.card)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(palette.border, lineWidth: 1))
                                }
                                Button {
                                    store.startCall(peer: profile, isVideo: true)
                                } label: {
                                    Image(systemName: "video.fill")
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 36, height: 36)
                                        .background(palette.card)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(palette.border, lineWidth: 1))
                                }
                                Button {
                                    Task { await store.toggleFollow(profile.id) }
                                } label: {
                                    Text(profile.isFollowedByMe ? "Takip ediliyor" : "Takip et")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(profile.isFollowedByMe ? palette.textPrimary : .white)
                                        .padding(.horizontal, 16)
                                        .frame(height: 36)
                                        .background(profile.isFollowedByMe ? palette.card : palette.accent)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(profile.isFollowedByMe ? palette.border : Color.clear, lineWidth: 1))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(profile.displayName)
                                .font(.system(size: 21, weight: .bold))
                                .foregroundStyle(palette.textPrimary)
                            if profile.isVerified {
                                VerifiedBadge(badgeColor: profile.badgeColor, size: 19)
                            }
                        }

                        Text("@\(profile.username)")
                            .font(.system(size: 14))
                            .foregroundStyle(palette.textSecondary)

                        if profile.isMeydanAdmin {
                            HStack(spacing: 5) {
                                Image(systemName: "checkmark.seal.fill")
                                Text("Resmi Hesap • Yönetici")
                            }
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(palette.accent.opacity(0.12))
                            .clipShape(Capsule())
                        }

                        if !profile.bio.isEmpty {
                            Text(profile.bio)
                                .font(.system(size: 14.5))
                                .foregroundStyle(palette.textPrimary)
                                .padding(.top, 4)
                        }

                        HStack(spacing: 12) {
                            if !profile.location.isEmpty {
                                Label(profile.location, systemImage: "mappin.and.ellipse")
                            }
                            if !profile.website.isEmpty {
                                Label(profile.website, systemImage: "link")
                            }
                            if !profile.jobTitle.isEmpty {
                                Label(profile.jobTitle, systemImage: "briefcase")
                            }
                        }
                        .font(.system(size: 12.5))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.top, 2)

                        HStack(spacing: 16) {
                            Text("**\(profile.followingCount)** Takip edilen")
                            Text("**\(profile.followersCount)** Takipçi")
                        }
                        .font(.system(size: 13.5))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                    LiquidSlidingTabs(tabs: ["Gönderiler", "Yanıtlar", "Medya", "Beğeniler"], selectedIndex: selectedTab) { idx in
                        selectedTab = idx
                    }

                    let filtered = filteredProfilePosts
                    if filtered.isEmpty {
                        LiquidGlassCard {
                            Text("Bu sekmede henüz içerik yok.")
                                .font(.system(size: 14))
                                .foregroundStyle(palette.textSecondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 10)
                    } else {
                        ForEach(filtered) { post in
                            PostCard(
                                post: post,
                                currentUser: currentUser,
                                showContext: true,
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

                    Spacer().frame(height: 60)
                }
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }

    private var bannerGradient: some View {
        LinearGradient(
            colors: [palette.accent, MeydanColors.emerald.opacity(0.8)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var filteredProfilePosts: [Post] {
        switch selectedTab {
        case 1:
            return store.posts.filter { $0.authorId == profile.id && $0.isReply }
        case 2:
            return store.posts.filter { $0.authorId == profile.id && !($0.mediaUrl ?? "").isEmpty }
        case 3:
            return store.posts.filter { $0.isLiked && (isMine || $0.authorId == profile.id) }
        default:
            return store.posts.filter { $0.authorId == profile.id && !$0.isReply }
        }
    }
}
