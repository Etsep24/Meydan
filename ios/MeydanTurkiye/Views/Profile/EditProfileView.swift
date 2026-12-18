import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void

    @State private var displayName: String = ""
    @State private var bio: String = ""
    @State private var location: String = ""
    @State private var website: String = ""
    @State private var jobTitle: String = ""
    @State private var birthDateText: String = ""

    @State private var showDatePicker = false
    @State private var pickerDate = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()

    @State private var avatarPhotoItem: PhotosPickerItem? = nil
    @State private var coverPhotoItem: PhotosPickerItem? = nil
    @State private var avatarData: Data? = nil
    @State private var coverData: Data? = nil

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Profili Düzenle", onBack: onBack) {
                Button {
                    Task {
                        let ok = await store.updateProfile(
                            displayName: displayName,
                            bio: bio,
                            location: location,
                            website: website,
                            birthDate: birthDateText,
                            jobTitle: jobTitle,
                            avatarData: avatarData,
                            coverData: coverData
                        )
                        if ok { onBack() }
                    }
                } label: {
                    if store.isUpdatingProfile {
                        ProgressView().tint(.white)
                            .frame(width: 72, height: 34)
                            .background(palette.accent)
                            .clipShape(Capsule())
                    } else {
                        Text("Kaydet")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(palette.accent)
                            .clipShape(Capsule())
                    }
                }
                .disabled(store.isUpdatingProfile)
            }

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    ZStack(alignment: .bottomLeading) {
                        PhotosPicker(selection: $coverPhotoItem, matching: .images) {
                            ZStack {
                                if let coverData, let img = UIImage(data: coverData) {
                                    Image(uiImage: img).resizable().scaledToFill()
                                } else if let cover = currentUser.coverUrl, let url = URL(string: cover), !cover.isEmpty {
                                    AsyncImage(url: url) { phase in
                                        switch phase {
                                        case .success(let img): img.resizable().scaledToFill()
                                        default: palette.accent.opacity(0.6)
                                        }
                                    }
                                } else {
                                    LinearGradient(colors: [palette.accent, MeydanColors.emerald], startPoint: .topLeading, endPoint: .bottomTrailing)
                                }
                                Color.black.opacity(0.25)
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 130)
                            .clipped()
                        }

                        PhotosPicker(selection: $avatarPhotoItem, matching: .images) {
                            ZStack {
                                if let avatarData, let img = UIImage(data: avatarData) {
                                    Image(uiImage: img).resizable().scaledToFill()
                                        .frame(width: 76, height: 76)
                                        .clipShape(Circle())
                                } else {
                                    UserAvatar(name: displayName, avatarUrl: currentUser.avatarUrl, size: 76)
                                }
                                Circle().fill(Color.black.opacity(0.32)).frame(width: 76, height: 76)
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(.white)
                            }
                            .overlay(Circle().stroke(palette.background, lineWidth: 3))
                        }
                        .offset(x: 16, y: 34)
                    }
                    .padding(.bottom, 34)

                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            labeledField("İsim", text: $displayName, placeholder: "Görünen adın")
                            labeledField("Kişisel Bilgiler", text: $bio, placeholder: "Kendinden bahset...", multiline: true)
                            labeledField("Konum", text: $location, placeholder: "Türkiye")
                            labeledField("İnternet Sitesi", text: $website, placeholder: "https://...")
                            labeledField("İş", text: $jobTitle, placeholder: "Meslek veya unvan")

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Doğum tarihi")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(palette.textSecondary)
                                HStack {
                                    Button {
                                        showDatePicker = true
                                    } label: {
                                        Text(birthDateText.isEmpty ? "Doğum tarihi seç" : birthDateText)
                                            .font(.system(size: 15))
                                            .foregroundStyle(birthDateText.isEmpty ? palette.textSecondary : palette.textPrimary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)

                                    if !birthDateText.isEmpty {
                                        Button("Temizle") {
                                            birthDateText = ""
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(MeydanColors.crimson)
                                    }
                                }
                                .padding(12)
                                .background(palette.secondarySurface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .padding(.bottom, 40)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            displayName = currentUser.displayName
            bio = currentUser.bio
            location = currentUser.location
            website = currentUser.website
            jobTitle = currentUser.jobTitle
            birthDateText = currentUser.birthDate
        }
        .onChange(of: avatarPhotoItem) { _, item in
            guard let item else { return }
            Task { avatarData = try? await item.loadTransferable(type: Data.self) }
        }
        .onChange(of: coverPhotoItem) { _, item in
            guard let item else { return }
            Task { coverData = try? await item.loadTransferable(type: Data.self) }
        }
        .sheet(isPresented: $showDatePicker) {
            NavigationStack {
                VStack {
                    DatePicker("Doğum Tarihi", selection: $pickerDate, in: ...Date(), displayedComponents: .date)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "tr_TR"))
                }
                .navigationTitle("Doğum Tarihi")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("İptal") { showDatePicker = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Seç") {
                            let fmt = DateFormatter()
                            fmt.locale = Locale(identifier: "en_US_POSIX")
                            fmt.dateFormat = "yyyy-MM-dd"
                            birthDateText = fmt.string(from: pickerDate)
                            showDatePicker = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func labeledField(_ label: String, text: Binding<String>, placeholder: String, multiline: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.textSecondary)
            TextField(placeholder, text: text, axis: multiline ? .vertical : .horizontal)
                .font(.system(size: 15))
                .lineLimit(multiline ? 2...5 : 1...1)
                .padding(12)
                .background(palette.secondarySurface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
