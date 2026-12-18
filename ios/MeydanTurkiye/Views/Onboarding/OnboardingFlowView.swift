import SwiftUI

struct OnboardingFlowView: View {
    @Environment(\.meydanPalette) private var palette
    @EnvironmentObject private var store: MeydanStore

    @State private var signInIdentifier: String = ""
    @State private var signInPassword: String = ""
    @State private var showPassword: Bool = false
    @State private var selectedBirthDate: Date = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()

    private let interestTopics = [
        "Gündem", "Teknoloji", "Spor", "Kültür & Sanat",
        "Ekonomi", "Müzik", "Bilim", "Sinema",
        "Oyun", "Seyahat", "Fotoğrafçılık", "Yazılım"
    ]

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topHeader

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        switch store.onboardingStep {
                        case .landing:
                            landingContent
                        case .signIn:
                            signInContent
                        case .phoneEntry:
                            phoneEntryContent
                        case .emailEntry, .otpVerify:
                            emailEntryContent
                        case .birthDate:
                            birthDateContent
                        case .nameEntry:
                            nameEntryContent
                        case .usernameEntry:
                            usernameEntryContent
                        case .findFriends, .interests:
                            interestsContent
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                }
            }
        }
        .onAppear {
            var comps = DateComponents()
            comps.year = store.onboardingDraft.birthYear
            comps.month = store.onboardingDraft.birthMonth
            comps.day = store.onboardingDraft.birthDay
            if let d = Calendar.current.date(from: comps) {
                selectedBirthDate = d
            }
        }
    }

    private var topHeader: some View {
        HStack {
            if store.onboardingStep != .landing {
                Button {
                    store.authError = nil
                    goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(palette.card)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(palette.border, lineWidth: 1))
                }
            } else {
                Spacer().frame(width: 40, height: 40)
            }

            Spacer()
            MeydanLogo(size: 32, showBadgeBackground: true)
            Spacer()
            Spacer().frame(width: 40, height: 40)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private func goBack() {
        switch store.onboardingStep {
        case .landing: break
        case .signIn, .emailEntry, .phoneEntry:
            store.onboardingStep = .landing
        case .otpVerify, .birthDate:
            store.onboardingStep = .emailEntry
        case .nameEntry:
            store.onboardingStep = .birthDate
        case .usernameEntry:
            store.onboardingStep = .nameEntry
        case .findFriends, .interests:
            store.onboardingStep = .usernameEntry
        }
    }

    // MARK: - Steps

    private var landingContent: some View {
        VStack(alignment: .leading, spacing: 28) {
            Spacer().frame(height: 24)

            VStack(alignment: .leading, spacing: 14) {
                MeydanLogo(size: 56, showBadgeBackground: true)

                Text("Şu anda dünyadaki olup bitenleri Meydan'da gör.")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Türkiye'nin ve dünyanın nabzını canlı sohbetler, topluluklar ve anlık paylaşımlarla yakala.")
                    .font(.system(size: 15.5))
                    .foregroundStyle(palette.textSecondary)
            }

            LiquidGlassCard(elevated: true, padding: 18) {
                VStack(spacing: 14) {
                    LiquidCapsuleButton(title: "Hesap oluştur", icon: "person.badge.plus") {
                        store.authError = nil
                        store.onboardingStep = .emailEntry
                    }

                    LiquidOutlinedCapsuleButton(title: "Giriş yap", icon: "arrow.right.circle") {
                        store.authError = nil
                        store.onboardingStep = .signIn
                    }
                }
            }

            Text("Kaydolarak Kullanım Şartlarını ve Gizlilik Politikasını kabul etmiş olursun.")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private var signInContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Meydan'a giriş yap")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            Text("E-posta adresin veya kullanıcı adın ile devam et.")
                .font(.system(size: 14.5))
                .foregroundStyle(palette.textSecondary)

            LiquidGlassCard(elevated: true) {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("E-posta veya Kullanıcı Adı")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                        TextField("ornek@eposta.com veya kullaniciadi", text: $signInIdentifier)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.emailAddress)
                            .padding(12)
                            .background(palette.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Şifre")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                        HStack {
                            if showPassword {
                                TextField("Şifreniz", text: $signInPassword)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            } else {
                                SecureField("Şifreniz", text: $signInPassword)
                            }
                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                        .padding(12)
                        .background(palette.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if let err = store.authError, !err.isEmpty {
                        Text(err)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(MeydanColors.crimson)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    LiquidCapsuleButton(
                        title: "Giriş yap",
                        isEnabled: !signInIdentifier.trimmingCharacters(in: .whitespaces).isEmpty && !signInPassword.isEmpty,
                        isLoading: store.authLoading
                    ) {
                        Task {
                            await store.signIn(emailOrUsername: signInIdentifier, password: signInPassword)
                        }
                    }
                }
            }
        }
    }

    private var phoneEntryContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Telefon numaran")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            LiquidGlassCard {
                VStack(spacing: 14) {
                    TextField("+90 5XX XXX XX XX", text: $store.onboardingDraft.phone)
                        .keyboardType(.phonePad)
                        .padding(12)
                        .background(palette.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    LiquidCapsuleButton(title: "E-posta ile devam et") {
                        store.onboardingStep = .emailEntry
                    }
                }
            }
        }
    }

    private var emailEntryContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Hesabını oluştur")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            Text("Giriş yapacağın e-posta adresini ve güçlü bir şifre belirle.")
                .font(.system(size: 14.5))
                .foregroundStyle(palette.textSecondary)

            LiquidGlassCard(elevated: true) {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("E-posta")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                        TextField("adiniz@ornek.com", text: $store.onboardingDraft.email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(12)
                            .background(palette.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Şifre (en az 6 karakter)")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.textSecondary)
                        SecureField("Güçlü şifre", text: $store.onboardingDraft.password)
                            .padding(12)
                            .background(palette.secondarySurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    LiquidCapsuleButton(
                        title: "İleri",
                        isEnabled: store.onboardingDraft.email.contains("@") && store.onboardingDraft.password.count >= 6
                    ) {
                        store.onboardingStep = .birthDate
                    }
                }
            }
        }
    }

    private var birthDateContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Doğum tarihin nedir?")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            Text("Bu bilgi herkese açık olarak gösterilmez.")
                .font(.system(size: 14))
                .foregroundStyle(palette.textSecondary)

            LiquidGlassCard {
                VStack(spacing: 12) {
                    DatePicker(
                        "Doğum Tarihi",
                        selection: $selectedBirthDate,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "tr_TR"))
                    .frame(maxWidth: .infinity)

                    LiquidCapsuleButton(title: "İleri") {
                        let comps = Calendar.current.dateComponents([.year, .month, .day], from: selectedBirthDate)
                        store.onboardingDraft.birthYear = comps.year ?? 2000
                        store.onboardingDraft.birthMonth = comps.month ?? 1
                        store.onboardingDraft.birthDay = comps.day ?? 1
                        store.onboardingStep = .nameEntry
                    }
                }
            }
        }
    }

    private var nameEntryContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Adın nedir?")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            LiquidGlassCard {
                VStack(spacing: 14) {
                    TextField("Görünen adın", text: $store.onboardingDraft.fullName)
                        .padding(12)
                        .background(palette.secondarySurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    LiquidCapsuleButton(
                        title: "İleri",
                        isEnabled: !store.onboardingDraft.fullName.trimmingCharacters(in: .whitespaces).isEmpty
                    ) {
                        store.onboardingStep = .usernameEntry
                    }
                }
            }
        }
    }

    private var usernameEntryContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Kullanıcı adını seç")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            Text("İnsanlar seni @kullaniciadi ile bulabilecek.")
                .font(.system(size: 14))
                .foregroundStyle(palette.textSecondary)

            LiquidGlassCard {
                VStack(spacing: 14) {
                    HStack {
                        Text("@")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(palette.accent)
                        TextField("kullaniciadi", text: $store.onboardingDraft.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .padding(12)
                    .background(palette.secondarySurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    LiquidCapsuleButton(
                        title: "İleri",
                        isEnabled: store.onboardingDraft.username.trimmingCharacters(in: .whitespaces).count >= 3
                    ) {
                        store.onboardingStep = .interests
                    }
                }
            }
        }
    }

    private var interestsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Neler ilgini çekiyor?")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(palette.textPrimary)

            Text("Akışını kişiselleştirmek için birkaç konu seç.")
                .font(.system(size: 14))
                .foregroundStyle(palette.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 10)], spacing: 10) {
                ForEach(interestTopics, id: \.self) { topic in
                    let selected = store.onboardingDraft.selectedInterests.contains(topic)
                    Button {
                        if selected {
                            store.onboardingDraft.selectedInterests.remove(topic)
                        } else {
                            store.onboardingDraft.selectedInterests.insert(topic)
                        }
                    } label: {
                        Text(topic)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(selected ? .white : palette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(selected ? palette.accent : palette.card)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(selected ? palette.accent : palette.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            if let err = store.authError, !err.isEmpty {
                Text(err)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(MeydanColors.crimson)
            }

            LiquidCapsuleButton(title: "Meydan'ı Başlat", isLoading: store.authLoading) {
                Task { await store.completeOnboardingSignUp() }
            }
            .padding(.top, 8)
        }
    }
}
