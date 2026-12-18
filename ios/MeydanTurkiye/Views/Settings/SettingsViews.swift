import SwiftUI

struct SettingsMainView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void
    let onNavigate: (AppRoute) -> Void

    var body: some View {
        let strings = AppStrings.forLanguage(store.settings.appLanguage)

        VStack(spacing: 0) {
            LiquidBackTopBar(title: strings.settingsTitle, onBack: onBack)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if currentUser.isMeydanAdmin {
                        Button { onNavigate(.adminPanel) } label: {
                            LiquidGlassCard(elevated: true) {
                                HStack(spacing: 12) {
                                    Image(systemName: "shield.checkmark.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(palette.accent)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Yönetim Paneli (@meydantr)")
                                            .font(.system(size: 15.5, weight: .bold))
                                            .foregroundStyle(palette.textPrimary)
                                        Text("Gönderi sil/sabitle, mavi & altın tik, topluluklar")
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(palette.textSecondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 14)
                    }

                    LiquidGlassCard(padding: 6) {
                        VStack(spacing: 0) {
                            settingsRow("Hesabın", subtitle: "Profil bilgileri ve şifre", icon: "person.circle") {
                                onNavigate(.settingsAccount)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Güvenlik", subtitle: "İki aşamalı doğrulama", icon: "lock.shield") {
                                onNavigate(.settingsSecurity)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Görünüm", subtitle: "Tema, vurgu rengi ve gezinme çubuğu", icon: "paintbrush") {
                                onNavigate(.settingsAppearance)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Erişilebilirlik ve Medya", subtitle: "Otomatik oynatma ve veri tasarrufu", icon: "accessibility") {
                                onNavigate(.settingsAccessibility)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Bildirimler", subtitle: "Anlık bildirim tercihleri", icon: "bell") {
                                onNavigate(.settingsNotifications)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Sohbet Ayarları", subtitle: "Mesaj ve yedekleme tercihleri", icon: "bubble.left.and.bubble.right") {
                                onNavigate(.settingsChat)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Keşfet Ayarları", subtitle: "Konum ve akıllı hikayeler", icon: "globe") {
                                onNavigate(.settingsExplore)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Diller", subtitle: store.settings.appLanguage, icon: "character.bubble") {
                                onNavigate(.settingsLanguages)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Depolama", subtitle: "Önbellek yönetimi", icon: "internaldrive") {
                                onNavigate(.settingsStorage)
                            }
                            Divider().overlay(palette.border)
                            settingsRow("Geliştirici API (Meydan ile Giriş)", subtitle: "OAuth Client ID ve Gizli Anahtarlar", icon: "chevron.left.forwardslash.chevron.right") {
                                onNavigate(.settingsDeveloperApi)
                            }
                        }
                    }
                    .padding(.horizontal, 14)

                    LiquidOutlinedCapsuleButton(title: "Çıkış Yap", icon: "rectangle.portrait.and.arrow.right", textColor: MeydanColors.crimson) {
                        store.signOut()
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 8)
                }
                .padding(.vertical, 12)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }

    private func settingsRow(_ title: String, subtitle: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(palette.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct AccountSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    let currentUser: UserProfile
    let onBack: () -> Void
    let onDeactivate: () -> Void

    @State private var newPassword = ""

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Hesabın", onBack: onBack)
            ScrollView {
                VStack(spacing: 12) {
                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            infoLine("Kullanıcı Adı", "@\(currentUser.username)")
                            Divider().overlay(palette.border)
                            infoLine("E-posta", currentUser.email.isEmpty ? "Belirtilmedi" : currentUser.email)
                            Divider().overlay(palette.border)
                            infoLine("Doğum Tarihi", currentUser.birthDate.isEmpty ? "Belirtilmedi" : currentUser.birthDate)
                        }
                    }
                    .padding(.horizontal, 14)

                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Şifre Değiştir")
                                .font(.system(size: 15.5, weight: .bold))
                            SecureField("Yeni şifre (en az 6 karakter)", text: $newPassword)
                                .padding(12)
                                .background(palette.secondarySurface)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            LiquidCapsuleButton(title: "Şifreyi Güncelle", isEnabled: newPassword.count >= 6) {
                                let pw = newPassword
                                newPassword = ""
                                Task { await store.changePassword(newPassword: pw) }
                            }
                        }
                    }
                    .padding(.horizontal, 14)

                    LiquidOutlinedCapsuleButton(title: "Hesabı Devre Dışı Bırak", textColor: MeydanColors.crimson, action: onDeactivate)
                        .padding(.horizontal, 14)
                }
                .padding(.vertical, 12)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }

    private func infoLine(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 14)).foregroundStyle(palette.textSecondary)
            Spacer()
            Text(value).font(.system(size: 14, weight: .semibold)).foregroundStyle(palette.textPrimary)
        }
        .padding(.vertical, 4)
    }
}

struct DeactivateSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let currentUser: UserProfile
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Hesabı Devre Dışı Bırak", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("@\(currentUser.username) hesabını devre dışı bırak")
                            .font(.system(size: 16, weight: .bold))
                        Text("Oturumun kapatılacak ve profilin cihazdan kaldırılacaktır.")
                            .font(.system(size: 14))
                            .foregroundStyle(palette.textSecondary)
                        LiquidCapsuleButton(title: "Oturumu Kapat ve Çık", containerColor: MeydanColors.crimson) {
                            store.signOut()
                        }
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct SecuritySettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Güvenlik", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Toggle("SMS ile İki Aşamalı Doğrulama", isOn: Binding(
                            get: { store.settings.twoFactorSms },
                            set: { v in store.updateSettings { $0.twoFactorSms = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Kimlik Doğrulama Uygulaması", isOn: Binding(
                            get: { store.settings.twoFactorApp },
                            set: { v in store.updateSettings { $0.twoFactorApp = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Şifre Sıfırlama Koruması", isOn: Binding(
                            get: { store.settings.passwordResetProtection },
                            set: { v in store.updateSettings { $0.passwordResetProtection = v } }
                        ))
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct AppearanceSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Görünüm", onBack: onBack)
            ScrollView {
                VStack(spacing: 12) {
                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Tema Modu").font(.system(size: 15, weight: .bold))
                            Picker("Tema", selection: Binding(
                                get: { store.settings.themeMode },
                                set: { v in store.updateSettings { $0.themeMode = v } }
                            )) {
                                ForEach(ThemeMode.allCases) { Text($0.label).tag($0) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }

                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Vurgu Rengi").font(.system(size: 15, weight: .bold))
                            HStack(spacing: 12) {
                                ForEach(AccentColorOption.allCases) { opt in
                                    Button {
                                        store.updateSettings { $0.accentColor = opt }
                                    } label: {
                                        Circle()
                                            .fill(opt.color)
                                            .frame(width: 34, height: 34)
                                            .overlay(
                                                Circle().stroke(Color.white, lineWidth: store.settings.accentColor == opt ? 3 : 0)
                                            )
                                            .shadow(radius: store.settings.accentColor == opt ? 4 : 0)
                                    }
                                }
                            }
                        }
                    }

                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Alt Gezinme Çubuğu").font(.system(size: 15, weight: .bold))
                            Picker("Stil", selection: Binding(
                                get: { store.settings.navbarStyle },
                                set: { v in store.updateSettings { $0.navbarStyle = v } }
                            )) {
                                ForEach(NavbarStyle.allCases) { Text($0.label).tag($0) }
                            }
                            .pickerStyle(.segmented)

                            Picker("Etiket", selection: Binding(
                                get: { store.settings.navbarLabelMode },
                                set: { v in store.updateSettings { $0.navbarLabelMode = v } }
                            )) {
                                ForEach(NavbarLabelMode.allCases) { Text($0.label).tag($0) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct AccessibilitySettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Erişilebilirlik ve Medya", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Toggle("Hareketi Azalt", isOn: Binding(
                            get: { store.settings.reduceMotion },
                            set: { v in store.updateSettings { $0.reduceMotion = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Veri Tasarrufu", isOn: Binding(
                            get: { store.settings.dataSaver },
                            set: { v in store.updateSettings { $0.dataSaver = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Akışta Bağlam Göster", isOn: Binding(
                            get: { store.settings.showContextInTimeline },
                            set: { v in store.updateSettings { $0.showContextInTimeline = v } }
                        ))
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct NotificationsSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Bildirim Tercihleri", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    Toggle("Yalnızca Sohbet ve Yanıt Bildirimleri", isOn: Binding(
                        get: { store.settings.chatOnlyNotifications },
                        set: { v in store.updateSettings { $0.chatOnlyNotifications = v } }
                    ))
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct ChatSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Sohbet Ayarları", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Toggle("Tüm Sohbetleri Önbellekle", isOn: Binding(
                            get: { store.settings.downloadAllChats },
                            set: { v in store.updateSettings { $0.downloadAllChats = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Sohbet Tanılama Kayıtları", isOn: Binding(
                            get: { store.settings.chatDebugLogs },
                            set: { v in store.updateSettings { $0.chatDebugLogs = v } }
                        ))
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct ExploreSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Keşfet Ayarları", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Toggle("Yerel Gündemi Göster", isOn: Binding(
                            get: { store.settings.showLocalContentInExplore },
                            set: { v in store.updateSettings { $0.showLocalContentInExplore = v } }
                        ))
                        Divider().overlay(palette.border)
                        Toggle("Akıllı Hikayeleri Göster", isOn: Binding(
                            get: { store.settings.showSmartStoriesInExplore },
                            set: { v in store.updateSettings { $0.showSmartStoriesInExplore = v } }
                        ))
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct LanguagesSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Diller", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 8) {
                        ForEach(["Türkçe", "İngilizce"], id: \.self) { lang in
                            Button {
                                store.updateSettings { $0.appLanguage = lang }
                            } label: {
                                HStack {
                                    Text(lang).foregroundStyle(palette.textPrimary)
                                    Spacer()
                                    if store.settings.appLanguage == lang {
                                        Image(systemName: "checkmark").foregroundStyle(palette.accent)
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct StorageSettingsView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Depolama", onBack: onBack)
            ScrollView {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        HStack {
                            Text("Medya ve Ağ Önbelleği")
                            Spacer()
                            Text("Temiz")
                                .foregroundStyle(palette.textSecondary)
                        }
                        LiquidCapsuleButton(title: "Önbelleği Temizle") {
                            URLCache.shared.removeAllCachedResponses()
                            store.showToast("Önbellek temizlendi.")
                        }
                    }
                }
                .padding(14)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
    }
}

struct DeveloperPortalView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore
    let onBack: () -> Void

    @State private var appName = ""
    @State private var siteUrl = "https://"
    @State private var redirectUri = "myapp://oauth/callback"

    var body: some View {
        VStack(spacing: 0) {
            LiquidBackTopBar(title: "Geliştirici API", onBack: onBack)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    LiquidGlassCard(elevated: true) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Yeni OAuth Uygulaması")
                                .font(.system(size: 16, weight: .bold))
                            TextField("Uygulama adı", text: $appName)
                                .padding(10)
                                .background(palette.secondarySurface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            TextField("Site URL", text: $siteUrl)
                                .textInputAutocapitalization(.never)
                                .padding(10)
                                .background(palette.secondarySurface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            TextField("Redirect URI", text: $redirectUri)
                                .textInputAutocapitalization(.never)
                                .padding(10)
                                .background(palette.secondarySurface)
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            LiquidCapsuleButton(
                                title: "API Anahtarı Oluştur",
                                isEnabled: !appName.trimmingCharacters(in: .whitespaces).isEmpty
                            ) {
                                let name = appName.trimmingCharacters(in: .whitespacesAndNewlines)
                                appName = ""
                                Task {
                                    await store.createDeveloperOAuthClient(appName: name, siteUrl: siteUrl, redirectUri: redirectUri)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 14)

                    if store.isDeveloperClientsLoading {
                        ProgressView().padding()
                    } else {
                        ForEach(store.developerOAuthClients) { client in
                            LiquidGlassCard {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(client.appName)
                                            .font(.system(size: 15.5, weight: .bold))
                                        Spacer()
                                        Button {
                                            Task { await store.deleteDeveloperOAuthClient(client.id) }
                                        } label: {
                                            Image(systemName: "trash").foregroundStyle(MeydanColors.crimson)
                                        }
                                    }
                                    Text("Client ID: \(client.clientId)")
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(palette.textSecondary)
                                        .textSelection(.enabled)
                                    if !client.clientSecret.isEmpty {
                                        Text("Secret: \(client.clientSecret)")
                                            .font(.system(size: 12, design: .monospaced))
                                            .foregroundStyle(palette.accent)
                                            .textSelection(.enabled)
                                    }
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }
                }
                .padding(.vertical, 12)
            }
        }
        .background(palette.background)
        .navigationBarBackButtonHidden(true)
        .task {
            await store.loadDeveloperOAuthClients()
        }
    }
}
