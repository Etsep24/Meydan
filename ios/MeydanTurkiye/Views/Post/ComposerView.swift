import SwiftUI
import PhotosUI

struct ComposerView: View {
    @Environment(\.meydanPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    var replyTo: Post? = nil
    var quotedPost: Post? = nil

    @State private var text = ""
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedVideoItem: PhotosPickerItem? = nil
    @State private var mediaData: Data? = nil
    @State private var isVideo = false
    @State private var replyAudience = "everyone"
    @State private var selectedMusic: MusicTrack? = nil
    @State private var pinAsOfficial = false

    @State private var showMusicSheet = false
    @State private var musicQuery = ""
    @State private var musicResults: [MusicTrack] = []
    @State private var isSearchingMusic = false

    var body: some View {
        let remaining = 280 - text.count
        let canPost = (!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || mediaData != nil || selectedMusic != nil) && remaining >= 0 && !store.isPublishingPost

        VStack(spacing: 0) {
            LiquidTopBar(
                leading: {
                    Button { dismiss() } label: {
                        Text("İptal")
                            .font(.system(size: 15.5, weight: .medium))
                            .foregroundStyle(palette.textPrimary)
                    }
                },
                center: {
                    Text(replyTo != nil ? "Yanıtla" : (quotedPost != nil ? "Alıntıla" : "Yeni Gönderi"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                },
                actions: {
                    Button {
                        Task {
                            let ok = await store.createPost(
                                content: text,
                                mediaData: mediaData,
                                isVideo: isVideo,
                                replyTo: replyTo,
                                quotedPost: quotedPost,
                                replyAudience: replyAudience,
                                music: selectedMusic,
                                isPinned: currentUser.isMeydanAdmin && pinAsOfficial
                            )
                            if ok { dismiss() }
                        }
                    } label: {
                        if store.isPublishingPost {
                            ProgressView().tint(.white)
                                .frame(width: 84, height: 36)
                                .background(palette.accent)
                                .clipShape(Capsule())
                        } else {
                            Text(replyTo != nil ? "Yanıtla" : "Paylaş")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .frame(height: 36)
                                .background(canPost ? palette.accent : palette.accent.opacity(0.4))
                                .clipShape(Capsule())
                        }
                    }
                    .disabled(!canPost)
                }
            )

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if let replyTo {
                        Text("@\(replyTo.authorUsername) adlı kişiye yanıt veriyorsun")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 16)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        UserAvatar(name: currentUser.displayName, avatarUrl: currentUser.avatarUrl, size: 44)

                        TextField(
                            replyTo != nil ? "Yanıtını yaz..." : "Neler oluyor?",
                            text: $text,
                            axis: .vertical
                        )
                        .font(.system(size: 17))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(5...14)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    if let mediaData {
                        ZStack(alignment: .topTrailing) {
                            if isVideo {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.black)
                                    .frame(height: 180)
                                    .overlay(
                                        VStack(spacing: 8) {
                                            Image(systemName: "video.fill")
                                                .font(.system(size: 32))
                                                .foregroundStyle(.white)
                                            Text("Video seçildi (\(mediaData.count / 1024) KB)")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(.white)
                                        }
                                    )
                            } else if let img = UIImage(data: mediaData) {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 210)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }

                            Button {
                                self.mediaData = nil
                                self.isVideo = false
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundStyle(.white)
                                    .padding(8)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if let track = selectedMusic {
                        LiquidGlassCard(padding: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "music.note")
                                    .foregroundStyle(palette.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text(track.artist)
                                        .font(.system(size: 12))
                                        .foregroundStyle(palette.textSecondary)
                                }
                                Spacer()
                                Button {
                                    selectedMusic = nil
                                } label: {
                                    Image(systemName: "xmark")
                                        .foregroundStyle(palette.textSecondary)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if let quotedPost {
                        LiquidGlassCard(padding: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(quotedPost.authorName) • @\(quotedPost.authorUsername)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                Text(quotedPost.content)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(palette.textSecondary)
                                    .lineLimit(3)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if currentUser.isMeydanAdmin && replyTo == nil {
                        Toggle(isOn: $pinAsOfficial) {
                            Label("Resmi Duyuru olarak sabitle", systemImage: "pin.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.accent)
                        }
                        .padding(.horizontal, 18)
                    }
                }
            }

            Divider().overlay(palette.border)

            HStack(spacing: 14) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 19))
                        .foregroundStyle(palette.accent)
                }

                PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                    Image(systemName: "video")
                        .font(.system(size: 19))
                        .foregroundStyle(palette.accent)
                }

                Button {
                    showMusicSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "music.note")
                        Text("Müzik")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(palette.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(palette.accent.opacity(0.12))
                    .clipShape(Capsule())
                }

                Menu {
                    Button("Herkes yanıtlayabilir") { replyAudience = "everyone" }
                    Button("Yalnızca takipçiler") { replyAudience = "followers" }
                    Button("Yalnızca bahsedilenler") { replyAudience = "mentioned" }
                } label: {
                    Image(systemName: "globe.europe.africa")
                        .font(.system(size: 18))
                        .foregroundStyle(palette.textSecondary)
                }

                Spacer()

                Text("\(remaining)")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(remaining < 20 ? MeydanColors.crimson : palette.textSecondary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(palette.card)
        }
        .background(palette.background)
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    mediaData = data
                    isVideo = false
                }
                selectedPhotoItem = nil
            }
        }
        .onChange(of: selectedVideoItem) { _, item in
            guard let item else { return }
            Task {
                if let transferred = try? await item.loadTransferable(type: VideoFileTransferable.self),
                   let data = try? Data(contentsOf: transferred.url) {
                    mediaData = data
                    isVideo = true
                }
                selectedVideoItem = nil
            }
        }
        .sheet(isPresented: $showMusicSheet) {
            NavigationStack {
                VStack(spacing: 12) {
                    HStack {
                        LiquidSearchBar(query: $musicQuery, placeholder: "Şarkı veya sanatçı ara...")
                        Button("Ara") {
                            Task {
                                isSearchingMusic = true
                                musicResults = await store.searchMusic(query: musicQuery)
                                isSearchingMusic = false
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(.horizontal)

                    if isSearchingMusic {
                        ProgressView().padding(.top, 24)
                    } else {
                        List(musicResults) { track in
                            Button {
                                selectedMusic = track
                                showMusicSheet = false
                            } label: {
                                HStack(spacing: 12) {
                                    AsyncImage(url: URL(string: track.coverUrl ?? "")) { phase in
                                        switch phase {
                                        case .success(let img): img.resizable().scaledToFill()
                                        default: Color.gray.opacity(0.2)
                                        }
                                    }
                                    .frame(width: 44, height: 44)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(track.title).font(.headline)
                                        Text(track.artist).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    Spacer()
                }
                .navigationTitle("Müzik Ekle")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Kapat") { showMusicSheet = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
