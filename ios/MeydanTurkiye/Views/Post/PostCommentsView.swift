import SwiftUI
import AVKit
import PhotosUI

struct PostCommentsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let postId: String
    let currentUser: UserProfile
    let onBack: () -> Void
    let onOpenProfile: (String) -> Void
    let onOpenPost: (String) -> Void

    @State private var replyText = ""
    @State private var sortByLikes = false
    @State private var showQuotesSheet = false
    @State private var selectedReplyPhoto: PhotosPickerItem? = nil
    @State private var replyPhotoData: Data? = nil
    @State private var player: AVPlayer? = nil

    private var post: Post? {
        store.posts.first(where: { $0.id == postId })
    }

    private var replies: [Post] {
        let base = store.posts.filter { $0.isReply && $0.replyToPostId == postId }
        return sortByLikes ? base.sorted { $0.likeCount > $1.likeCount } : base
    }

    private var quotes: [Post] {
        store.posts.filter { $0.repostedPostId == postId && $0.postType == "quote" }
    }

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Gönderi", onBack: onBack) {
                if let post {
                    Menu {
                        if currentUser.isMeydanAdmin {
                            Button {
                                Task { await store.adminTogglePin(post) }
                            } label: {
                                Label(post.isPinned ? "Sabitlemeyi kaldır" : "Üste sabitle", systemImage: "pin")
                            }
                        }
                        if post.authorId == currentUser.id || currentUser.isMeydanAdmin {
                            Button(role: .destructive) {
                                Task {
                                    await store.deletePost(post)
                                    onBack()
                                }
                            } label: {
                                Label("Gönderiyi sil", systemImage: "trash")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 36, height: 36)
                    }
                }
            }

            if let post {
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        LiquidGlassCard(elevated: true) {
                            VStack(alignment: .leading, spacing: 12) {
                                Button { onOpenProfile(post.authorId) } label: {
                                    HStack(spacing: 10) {
                                        UserAvatar(name: post.authorName, avatarUrl: post.authorAvatarUrl, size: 46)
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 4) {
                                                Text(post.authorName)
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundStyle(palette.textPrimary)
                                                if post.authorVerified {
                                                    VerifiedBadge(badgeColor: post.authorBadgeColor, size: 15)
                                                }
                                            }
                                            Text("@\(post.authorUsername)")
                                                .font(.system(size: 13.5))
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                        Spacer()
                                    }
                                }
                                .buttonStyle(.plain)

                                if !post.content.isEmpty {
                                    Text(post.content)
                                        .font(.system(size: 17))
                                        .foregroundStyle(palette.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                if let mediaUrl = post.mediaUrl, !mediaUrl.isEmpty, let url = URL(string: mediaUrl) {
                                    if post.isVideo {
                                        VideoPlayer(player: player)
                                            .frame(height: 240)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                            .onAppear {
                                                if player == nil { player = AVPlayer(url: url) }
                                            }
                                            .onDisappear { player?.pause() }
                                    } else {
                                        Button { store.expandedMediaPost = post } label: {
                                            AsyncImage(url: url) { phase in
                                                switch phase {
                                                case .success(let img): img.resizable().scaledToFill()
                                                default: Rectangle().fill(palette.secondarySurface).overlay(ProgressView())
                                                }
                                            }
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 240)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }

                                PostMusicBadge(post: post)

                                Text(post.timeAgo)
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(palette.textSecondary)

                                Divider().overlay(palette.border)

                                HStack(spacing: 16) {
                                    statPill(count: post.repostCount, label: "Yeniden Paylaşım")
                                    Button { showQuotesSheet = true } label: {
                                        statPill(count: quotes.count, label: "Alıntı")
                                    }.buttonStyle(.plain)
                                    statPill(count: post.likeCount, label: "Beğeni")
                                }

                                Divider().overlay(palette.border)

                                HStack {
                                    Button {
                                        Task { await store.toggleRepost(post) }
                                    } label: {
                                        Image(systemName: "arrow.2.squarepath")
                                            .foregroundStyle(post.isReposted ? MeydanColors.emerald : palette.textSecondary)
                                    }
                                    Spacer()
                                    Button {
                                        Task { await store.toggleLike(post) }
                                    } label: {
                                        Image(systemName: post.isLiked ? "heart.fill" : "heart")
                                            .foregroundStyle(post.isLiked ? MeydanColors.crimson : palette.textSecondary)
                                    }
                                    Spacer()
                                    Button {
                                        Task { await store.toggleBookmark(post) }
                                    } label: {
                                        Image(systemName: post.isBookmarked ? "bookmark.fill" : "bookmark")
                                            .foregroundStyle(post.isBookmarked ? palette.accent : palette.textSecondary)
                                    }
                                }
                                .font(.system(size: 18))
                                .padding(.horizontal, 18)
                            }
                        }
                        .padding(.horizontal, 14)

                        HStack {
                            Text("Yorumlar (\(replies.count))")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(palette.textPrimary)
                            Spacer()
                            Menu {
                                Button("En yeniler") { sortByLikes = false }
                                Button("En beğenilenler") { sortByLikes = true }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(sortByLikes ? "En beğenilenler" : "En yeniler")
                                    Image(systemName: "chevron.down")
                                }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.accent)
                            }
                        }
                        .padding(.horizontal, 16)

                        if replies.isEmpty {
                            LiquidGlassCard {
                                Text("Henüz yanıt yok. İlk yorumu sen yaz!")
                                    .font(.system(size: 14))
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .padding(.horizontal, 14)
                        } else {
                            ForEach(replies) { reply in
                                PostCard(
                                    post: reply,
                                    currentUser: currentUser,
                                    showContext: false,
                                    onAuthorTap: onOpenProfile,
                                    onPostTap: { p in onOpenPost(p.id) },
                                    onReplyTap: { p in store.activePostForSheet = p },
                                    onRepostTap: { p in Task { await store.toggleRepost(p) } },
                                    onLikeTap: { p in Task { await store.toggleLike(p) } },
                                    onBookmarkTap: { p in Task { await store.toggleBookmark(p) } },
                                    onShareTap: { _ in store.showToast("Bağlantı kopyalandı.") },
                                    onMediaTap: { p in store.expandedMediaPost = p },
                                    onDeleteTap: { p in Task { await store.deletePost(p) } },
                                    onTogglePinTap: { p in Task { await store.adminTogglePin(p) } }
                                )
                            }
                        }
                    }
                    .padding(.vertical, 10)
                }

                inlineReplyBar(post: post)
            } else {
                Spacer()
                Text("Gönderi bulunamadı.")
                    .foregroundStyle(palette.textSecondary)
                Spacer()
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showQuotesSheet) {
            NavigationStack {
                List(quotes) { q in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(q.authorName) @\(q.authorUsername)").font(.headline)
                        Text(q.content).font(.body)
                    }
                }
                .navigationTitle("Alıntılar")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { showQuotesSheet = false }
                    }
                }
            }
            .presentationDetents([.medium])
        }
        .onChange(of: selectedReplyPhoto) { _, item in
            guard let item else { return }
            Task {
                replyPhotoData = try? await item.loadTransferable(type: Data.self)
            }
        }
    }

    private func statPill(count: Int, label: String) -> some View {
        HStack(spacing: 4) {
            Text("\(count)")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(palette.textPrimary)
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(palette.textSecondary)
        }
    }

    private func inlineReplyBar(post: Post) -> some View {
        VStack(spacing: 6) {
            if let data = replyPhotoData, let img = UIImage(data: data) {
                HStack {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    Button { replyPhotoData = nil } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                }
                .padding(.horizontal, 14)
            }
            HStack(spacing: 8) {
                PhotosPicker(selection: $selectedReplyPhoto, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 18))
                        .foregroundStyle(palette.accent)
                        .frame(width: 38, height: 38)
                        .background(palette.secondarySurface)
                        .clipShape(Circle())
                }

                TextField("Yanıtını gönder", text: $replyText)
                    .font(.system(size: 14.5))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(palette.secondarySurface)
                    .clipShape(Capsule())

                Button {
                    let trimmed = replyText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty || replyPhotoData != nil else { return }
                    let imgData = replyPhotoData
                    replyText = ""
                    replyPhotoData = nil
                    Task {
                        _ = await store.createPost(content: trimmed, mediaData: imgData, replyTo: post)
                    }
                } label: {
                    Text("Yanıtla")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(palette.accent)
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().frame(height: 0.7).foregroundStyle(palette.border)
        }
    }
}
