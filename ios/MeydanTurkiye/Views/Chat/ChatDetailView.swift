import SwiftUI
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct VideoFileTransferable: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            let copy = FileManager.default.temporaryDirectory
                .appendingPathComponent("meydan_\(UUID().uuidString).mp4")
            try? FileManager.default.removeItem(at: copy)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return Self(url: copy)
        }
    }
}

struct ChatDetailView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let conversationId: String
    let peerId: String
    let onBack: () -> Void
    let onOpenProfile: (String) -> Void

    @State private var messageText = ""
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedVideoItem: PhotosPickerItem? = nil
    @State private var playingVideoURL: URL? = nil

    private var peer: UserProfile {
        store.profileById(peerId)
            ?? store.conversations.first(where: { $0.id == conversationId })?.peerProfile
            ?? UserProfile(id: peerId, displayName: "Kullanıcı", username: "kullanici")
    }

    private var deterministicId: String {
        let meId = store.currentUser?.id ?? ""
        return meId.isEmpty ? conversationId : SupabaseService.deterministicConversationId(meId, peerId)
    }

    private var messages: [ChatMessage] {
        store.messagesByConversation[deterministicId]
            ?? store.messagesByConversation[conversationId]
            ?? []
    }

    var body: some View {
        VStack(spacing: 0) {
            LiquidTopBar(
                leading: {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 38, height: 38)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                },
                center: {
                    Button { onOpenProfile(peer.id) } label: {
                        HStack(spacing: 8) {
                            UserAvatar(name: peer.displayName, avatarUrl: peer.avatarUrl, size: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 4) {
                                    Text(peer.displayName)
                                        .font(.system(size: 14.5, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    if peer.isVerified {
                                        VerifiedBadge(badgeColor: peer.badgeColor, size: 13)
                                    }
                                }
                                Text("@\(peer.username)")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                },
                actions: {
                    HStack(spacing: 6) {
                        Button {
                            store.startCall(peer: peer, isVideo: false)
                        } label: {
                            Image(systemName: "phone.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(palette.accent)
                                .frame(width: 36, height: 36)
                                .background(palette.secondarySurface)
                                .clipShape(Circle())
                        }
                        Button {
                            store.startCall(peer: peer, isVideo: true)
                        } label: {
                            Image(systemName: "video.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(palette.accent)
                                .frame(width: 36, height: 36)
                                .background(palette.secondarySurface)
                                .clipShape(Circle())
                        }
                    }
                }
            )

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        if messages.isEmpty {
                            LiquidGlassCard {
                                VStack(spacing: 8) {
                                    UserAvatar(name: peer.displayName, avatarUrl: peer.avatarUrl, size: 54)
                                    Text("\(peer.displayName) ile sohbete başla")
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundStyle(palette.textPrimary)
                                    Text("Mesajlar, fotoğraflar ve videolar gerçek zamanlı olarak senkronize edilir.")
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.textSecondary)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 24)
                        } else {
                            ForEach(messages) { msg in
                                messageBubble(msg)
                                    .id(msg.id)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            composerBar
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .task {
            await store.loadMessages(conversationId: deterministicId, peerId: peerId)
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_500_000_000)
                await store.loadMessages(conversationId: deterministicId, peerId: peerId)
            }
        }
        .onChange(of: selectedPhotoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    _ = await store.sendMessage(
                        conversationId: deterministicId,
                        peerId: peerId,
                        text: "",
                        attachmentType: "image",
                        attachmentData: data
                    )
                }
                selectedPhotoItem = nil
            }
        }
        .onChange(of: selectedVideoItem) { _, item in
            guard let item else { return }
            Task {
                if let transferred = try? await item.loadTransferable(type: VideoFileTransferable.self),
                   let data = try? Data(contentsOf: transferred.url) {
                    if data.count > 45 * 1024 * 1024 {
                        store.showToast("Video dosyası 45 MB sınırını aşıyor.")
                    } else {
                        _ = await store.sendMessage(
                            conversationId: deterministicId,
                            peerId: peerId,
                            text: "",
                            attachmentType: "video",
                            attachmentData: data
                        )
                    }
                }
                selectedVideoItem = nil
            }
        }
        .sheet(item: Binding(
            get: { playingVideoURL.map { IdentifiableURL(url: $0) } },
            set: { playingVideoURL = $0?.url }
        )) { item in
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                VideoPlayer(player: AVPlayer(url: item.url))
                    .ignoresSafeArea()
                Button {
                    playingVideoURL = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.white)
                        .padding()
                }
            }
        }
    }

    private func messageBubble(_ msg: ChatMessage) -> some View {
        let isMine = msg.senderId == store.currentUser?.id
        return HStack {
            if isMine { Spacer(minLength: 54) }

            VStack(alignment: isMine ? .trailing : .leading, spacing: 5) {
                if let urlStr = msg.attachmentUrl, !urlStr.isEmpty, let url = URL(string: urlStr) {
                    if msg.attachmentType == "video" {
                        Button {
                            playingVideoURL = url
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.black)
                                    .frame(width: 210, height: 145)
                                VStack(spacing: 6) {
                                    Image(systemName: "play.circle.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.white)
                                    Text("Videoyu Oynat")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.88))
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let img):
                                img.resizable().scaledToFill()
                            default:
                                Rectangle().fill(palette.secondarySurface).overlay(ProgressView())
                            }
                        }
                        .frame(maxWidth: 220, maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                if !msg.content.isEmpty {
                    Text(msg.content)
                        .font(.system(size: 15))
                        .foregroundStyle(isMine ? .white : palette.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isMine ? palette.accent : palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(isMine ? Color.clear : palette.border, lineWidth: 1)
                        )
                }

                Text(msg.createdAtLabel)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textSecondary)
            }

            if !isMine { Spacer(minLength: 54) }
        }
        .padding(.horizontal, 14)
    }

    private var composerBar: some View {
        HStack(spacing: 8) {
            Menu {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Fotoğraf Gönder", systemImage: "photo")
                }
                PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                    Label("Video Gönder", systemImage: "video")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(palette.secondarySurface)
                    .clipShape(Circle())
            }

            TextField("Mesaj yaz...", text: $messageText, axis: .vertical)
                .font(.system(size: 15))
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(palette.secondarySurface)
                .clipShape(Capsule())

            Button {
                let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                messageText = ""
                Task {
                    _ = await store.sendMessage(conversationId: deterministicId, peerId: peerId, text: text)
                }
            } label: {
                if store.isSendingMessage {
                    ProgressView()
                        .tint(.white)
                        .frame(width: 40, height: 40)
                        .background(palette.accent)
                        .clipShape(Circle())
                } else {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? palette.accent.opacity(0.45) : palette.accent)
                        .clipShape(Circle())
                }
            }
            .disabled(store.isSendingMessage || messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().frame(height: 0.7).foregroundStyle(palette.border)
        }
    }
}

private struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}
