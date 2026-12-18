import SwiftUI

struct CommunitiesView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onOpenDrawer: () -> Void
    let onNavigate: (AppRoute) -> Void

    @State private var selectedTab = 0
    @State private var selectedCategory = "Tümü"
    @State private var showCreateSheet = false
    @State private var newName = ""
    @State private var newCategory = "Teknoloji"
    @State private var newDesc = ""

    private let categories = ["Tümü", "Teknoloji", "Gündem", "Spor", "Kültür", "Müzik", "Oyun"]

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
                    Text("Topluluklar")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                },
                actions: {
                    Button { showCreateSheet = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(palette.textPrimary)
                            .frame(width: 38, height: 38)
                            .background(palette.secondarySurface)
                            .clipShape(Circle())
                    }
                }
            )

            LiquidSlidingTabs(tabs: ["Anasayfa", "Keşfet"], selectedIndex: selectedTab) { idx in
                selectedTab = idx
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(categories, id: \.self) { cat in
                        let active = selectedCategory == cat
                        Button { selectedCategory = cat } label: {
                            Text(cat)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(active ? .white : palette.textPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(active ? palette.accent : palette.card)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(active ? palette.accent : palette.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    let list = filteredCommunities
                    if list.isEmpty {
                        LiquidGlassCard {
                            VStack(spacing: 10) {
                                Image(systemName: "person.3.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(palette.accent)
                                Text(selectedTab == 0 ? "Henüz bir topluluğa katılmadın" : "Topluluk bulunamadı")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(palette.textPrimary)
                                LiquidCapsuleButton(title: "Topluluk Oluştur") {
                                    showCreateSheet = true
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 14)
                    } else {
                        ForEach(list) { comm in
                            LiquidGlassCard(elevated: true) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(comm.name)
                                                .font(.system(size: 16.5, weight: .bold))
                                                .foregroundStyle(palette.textPrimary)
                                            Text("\(comm.category) • \(comm.memberCount) üye")
                                                .font(.system(size: 12.5))
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                        Spacer()
                                        Button {
                                            store.toggleCommunityJoin(comm.id)
                                        } label: {
                                            Text(comm.isJoined ? "Katıldın" : "Katıl")
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(comm.isJoined ? palette.textPrimary : .white)
                                                .padding(.horizontal, 14)
                                                .frame(height: 34)
                                                .background(comm.isJoined ? palette.secondarySurface : palette.accent)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    if !comm.description.isEmpty {
                                        Text(comm.description)
                                            .font(.system(size: 13.5))
                                            .foregroundStyle(palette.textPrimary)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }

                    Spacer().frame(height: 110)
                }
            }
        }
        .background(palette.background)
        .sheet(isPresented: $showCreateSheet) {
            NavigationStack {
                Form {
                    Section("Topluluk Bilgileri") {
                        TextField("Topluluk adı", text: $newName)
                        Picker("Kategori", selection: $newCategory) {
                            ForEach(categories.filter { $0 != "Tümü" }, id: \.self) { Text($0).tag($0) }
                        }
                        TextField("Açıklama", text: $newDesc, axis: .vertical)
                    }
                }
                .navigationTitle("Topluluk Oluştur")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("İptal") { showCreateSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Oluştur") {
                            let title = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !title.isEmpty else { return }
                            Task {
                                await store.createCommunity(name: title, category: newCategory, description: newDesc)
                                newName = ""
                                newDesc = ""
                                showCreateSheet = false
                            }
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private var filteredCommunities: [CommunityItem] {
        store.communities.filter { comm in
            let matchesTab = (selectedTab == 1) || comm.isJoined
            let matchesCat = (selectedCategory == "Tümü") || comm.category.caseInsensitiveCompare(selectedCategory) == .orderedSame
            return matchesTab && matchesCat
        }
    }
}
