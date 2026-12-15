//
//  CareerSetupViews.swift
//  Touchline
//
//  Starting a career: who you are, then the club you join or found. Each
//  screen is one step, and the decision sits beside what it means: the
//  board's brief, the budget and the squad you inherit are on the card you
//  choose from.
//

import SwiftUI

// MARK: - Shared pieces

/// "STEP 1 OF 2", a big title and one line of explanation.
struct SetupStepHeader: View {
    var step: Int? = nil
    var total: Int = 2
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let step {
                Text("STEP \(step) OF \(total)")
                    .font(.gfLabel(11))
                    .foregroundStyle(Color.gfBanner)
            }
            Text(title)
                .font(.gfDisplay(28))
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step.map { "Step \($0) of \(total). \(title). \(subtitle)" } ?? "\(title). \(subtitle)")
        .accessibilityAddTraits(.isHeader)
    }
}

/// A labelled text field on a soft surface.
struct SetupTextField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.gfLabel(10))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(title, text: $text)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.07)))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.primary.opacity(0.08), lineWidth: 1))
                .accessibilityLabel(title)
        }
    }
}

/// A choice drawn as a card: outlined in coral when chosen.
struct SetupOptionCard<Content: View>: View {
    let selected: Bool
    let action: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        Button(action: action) {
            content()
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(selected ? Color(hex: "E4573D").opacity(0.16) : Color.primary.opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? Color(hex: "E4573D") : Color.primary.opacity(0.08), lineWidth: selected ? 2 : 1))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// A capsule filter: a country or a division.
struct SetupChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.gfLabel(13))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(Capsule().fill(selected ? Color(hex: "E4573D") : Color.primary.opacity(0.08)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

/// One fact in a two-column grid: caption, value, optional detail.
struct SetupFact: View {
    let title: String
    let value: String
    var detail: String? = nil
    var spokenValue: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased())
                .font(.gfLabel(10))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let detail {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(spokenValue ?? value)\(detail.map { ". \($0)" } ?? "")")
    }
}

/// Plain words for a reputation number.
enum StatureWords {
    static func club(_ rep: Int) -> String {
        switch rep {
        case 88...: return "Global giant"
        case 80..<88: return "Elite club"
        case 72..<80: return "Major club"
        case 64..<72: return "Established club"
        case 55..<64: return "Respected club"
        case 45..<55: return "Regional club"
        case 35..<45: return "Local club"
        default: return "Small club"
        }
    }

    static func manager(_ rep: Int) -> String {
        switch rep {
        case 85...: return "World class"
        case 70..<85: return "Highly regarded"
        case 55..<70: return "Well known"
        case 40..<55: return "Promising"
        case 25..<40: return "Newcomer"
        default: return "Unknown"
        }
    }

    static func ordinal(_ n: Int) -> String {
        let suffix: String
        if (11...13).contains(n % 100) { suffix = "th" } else {
            switch n % 10 {
            case 1: suffix = "st"
            case 2: suffix = "nd"
            case 3: suffix = "rd"
            default: suffix = "th"
            }
        }
        return "\(n)\(suffix)"
    }
}

// MARK: - Manager Creation (step 1)

public struct ManagerCreationView: View {
    @Environment(GameState.self) private var gameState

    @State private var firstName = "Sam"
    @State private var lastName = "Carter"
    @State private var nationality: ManagerNationality = .england
    @State private var age = 38
    @State private var background: ManagerBackground = .journeyman
    @State private var loaded = false

    private var previewProfile: ManagerProfile {
        let attrs = background.attributes
        return ManagerProfile(
            firstName: firstName.trimmingCharacters(in: .whitespaces).isEmpty ? "New" : firstName.trimmingCharacters(in: .whitespaces),
            lastName: lastName.trimmingCharacters(in: .whitespaces).isEmpty ? "Manager" : lastName.trimmingCharacters(in: .whitespaces),
            nationality: nationality.rawValue,
            age: age,
            faceSeed: ManagerProfile.generateSeed(first: firstName, last: lastName),
            tactical: attrs.tactical,
            attacking: attrs.attacking,
            defending: attrs.defending,
            youthDevelopment: attrs.youth,
            reputation: reputationForMode
        )
    }

    /// Reputation the manager starts with, seeded by the chosen career mode.
    private var reputationForMode: Int {
        switch gameState.gameMode {
        case .createClub: return 10
        case .manageClub: return 40
        }
    }

    private var canContinue: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
            && !lastName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                SetupStepHeader(step: 1, total: 2,
                                title: "Who are you?",
                                subtitle: "Your name, where you are from, and the coach you were before this job. Your background sets your starting coaching strengths; they grow as you gain experience.")

                identityCard
                backgroundCard

                Button(action: launch) {
                    Label(gameState.gameMode == .createClub ? "Next: Found Your Club" : "Next: Choose Your Club",
                          systemImage: "arrow.right")
                }
                .buttonStyle(.gfPrimary)
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.5)
                .accessibilityHint(canContinue ? "Saves your manager and moves to choosing a club" : "Enter a first and last name first")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .stadiumBackground()
        .navigationTitle("New Career")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Menu") { gameState.currentScreen = .mainMenu }
                    .accessibilityLabel("Back to the main menu")
            }
        }
        .onAppear(perform: loadExisting)
    }

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                FaceView(seed: previewProfile.faceSeed, size: 64, style: .full)
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(previewProfile.fullName)
                        .font(.title3.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(nationality.rawValue) · Age \(age)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Reputation: \(StatureWords.manager(reputationForMode))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: 10) {
                SetupTextField(title: "First name", text: $firstName)
                SetupTextField(title: "Last name", text: $lastName)
            }

            HStack {
                Text("Nationality")
                    .font(.subheadline)
                Spacer()
                Picker("Nationality", selection: $nationality) {
                    ForEach(ManagerNationality.allCases) { nat in
                        Text(nat.rawValue).tag(nat)
                    }
                }
                .pickerStyle(.menu)
            }

            Stepper(value: $age, in: 30...70) {
                Text("Age \(age)").font(.subheadline)
            }
            .accessibilityLabel("Age")
            .accessibilityValue("\(age)")
        }
        .gfCard()
    }

    private var backgroundCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GFSectionHeader(title: "Coaching Background", icon: "figure.run")
            ForEach(ManagerBackground.allCases) { bg in
                let chosen = bg == background
                let a = bg.attributes
                SetupOptionCard(selected: chosen, action: {
                    withAnimation(.snappy(duration: 0.2)) { background = bg }
                }) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(bg.rawValue)
                                .font(.subheadline.weight(.bold))
                            Spacer()
                            if chosen {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color(hex: "E4573D"))
                                    .accessibilityHidden(true)
                            }
                        }
                        Text(bg.summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if chosen {
                            VStack(spacing: 5) {
                                attributeBar("Tactics", a.tactical)
                                attributeBar("Attack", a.attacking)
                                attributeBar("Defence", a.defending)
                                attributeBar("Youth", a.youth)
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .accessibilityLabel("\(bg.rawValue). \(bg.summary) Tactics \(a.tactical), attacking \(a.attacking), defending \(a.defending), youth development \(a.youth), out of 99.")
            }
        }
        .gfCard()
    }

    private func attributeBar(_ title: String, _ value: Int) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .frame(width: 58, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.1))
                    Capsule()
                        .fill(value >= 70 ? Color.gfMint : (value >= 58 ? Color(hex: "2EC4B6") : Color.secondary))
                        .frame(width: geo.size.width * CGFloat(value) / 99)
                }
            }
            .frame(height: 6)
            Text("\(value)")
                .font(.caption2.weight(.bold).monospacedDigit())
                .frame(width: 24, alignment: .trailing)
        }
        .accessibilityHidden(true)
    }

    /// Coming back from the club picker keeps what was typed.
    private func loadExisting() {
        guard !loaded else { return }
        loaded = true
        let m = gameState.manager
        firstName = m.firstName
        lastName = m.lastName
        nationality = m.nationalityEnum ?? .england
        age = min(70, max(30, m.age))
        background = ManagerBackground.allCases.first {
            let a = $0.attributes
            return a.tactical == m.tactical && a.attacking == m.attacking && a.defending == m.defending && a.youth == m.youthDevelopment
        } ?? .journeyman
    }

    private func launch() {
        guard canContinue else { return }
        gameState.manager = previewProfile
        switch gameState.gameMode {
        case .createClub:
            gameState.currentScreen = .clubCreation
        case .manageClub:
            gameState.currentScreen = .clubSelect
        }
    }
}

// MARK: - Club Select (step 2)

/// What a club offers a new manager, worked out once per row.
struct ClubPickInfo {
    let squadRating: Int
    let star: Player?
    let goal: String
    let goalPosition: Int?
    let divisionSize: Int
}

public struct ClubSelectView: View {
    @Environment(GameState.self) private var gameState

    @State private var searchText = ""
    @State private var country: LeagueCountry = .england
    @State private var tier: LeagueTier = .eng1
    @State private var preview: Club?
    @State private var didPickDefaults = false
    /// Men's or women's football.
    @State private var womens = false

    private var searching: Bool { !searchText.trimmingCharacters(in: .whitespaces).isEmpty }

    private var hasWomensFootball: Bool { gameState.clubs.contains { $0.isWomen } }

    private var countries: [LeagueCountry] {
        let present = Set(gameState.clubs.map { $0.leagueTier.country })
        return LeagueCountry.allCases.filter { present.contains($0) && $0.isWomen == womens }
    }

    private func tiers(of country: LeagueCountry) -> [LeagueTier] {
        LeagueTier.pyramid(for: country).filter { t in gameState.clubs.contains { $0.leagueTier == t } }
    }

    private var shownClubs: [Club] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            return Array(gameState.clubs
                .filter { $0.name.localizedCaseInsensitiveContains(query) || $0.city.localizedCaseInsensitiveContains(query) }
                .sorted { $0.reputation > $1.reputation }
                .prefix(60))
        }
        return gameState.clubs
            .filter { $0.leagueTier == tier }
            .sorted { $0.reputation > $1.reputation }
    }

    public var body: some View {
        let clubs = shownClubs
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                SetupStepHeader(step: 2, total: 2,
                                title: "Choose your club",
                                subtitle: "Every club is open to you. Big clubs bring big budgets and a board that expects trophies; smaller clubs give you time to build.")

                if !searching {
                    if hasWomensFootball {
                        filterRow(title: "Football") {
                            SetupChip(title: "Men's", selected: !womens) { switchGame(women: false) }
                            SetupChip(title: "Women's", selected: womens) { switchGame(women: true) }
                        }
                    }
                    filterRow(title: "Country") {
                        ForEach(countries) { c in
                            SetupChip(title: c.displayName, selected: c == country) {
                                country = c
                                tier = tiers(of: c).first ?? tier
                            }
                        }
                    }
                    filterRow(title: "Division") {
                        ForEach(tiers(of: country)) { t in
                            SetupChip(title: t.displayName, selected: t == tier) { tier = t }
                        }
                    }
                }

                Text(searching
                     ? "\(clubs.count) \(clubs.count == 1 ? "club matches" : "clubs match")"
                     : "\(clubs.count) clubs · biggest first")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)

                ForEach(clubs) { club in
                    let info = pickInfo(for: club)
                    ClubPickRow(club: club, info: info, showDivision: searching) { preview = club }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .stadiumBackground()
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search any club or city")
        .navigationTitle("New Career")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Back") { gameState.currentScreen = .managerCreation }
                    .accessibilityLabel("Back to your manager details")
            }
        }
        .sheet(item: $preview) { club in
            ClubJobBriefView(club: club, info: pickInfo(for: club)) { take(club) }
        }
        .onAppear {
            guard !didPickDefaults else { return }
            didPickDefaults = true
            if !countries.contains(country), let first = countries.first { country = first }
            if !tiers(of: country).contains(tier), let first = tiers(of: country).first { tier = first }
        }
    }

    private func switchGame(women: Bool) {
        womens = women
        if let first = countries.first {
            country = first
            tier = tiers(of: first).first ?? tier
        }
    }

    private func filterRow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.gfLabel(10))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { content() }
                    .padding(.vertical, 2)
            }
        }
    }

    private func pickInfo(for club: Club) -> ClubPickInfo {
        let best = club.players.sorted { $0.overall > $1.overall }
        let xi = best.prefix(11)
        let rating = xi.isEmpty ? 0 : xi.map(\.overall).reduce(0, +) / xi.count
        let target = gameState.boardTarget(for: club)
        let size = gameState.leagues.first { $0.tier == club.leagueTier }?.clubIds.count ?? 0
        return ClubPickInfo(squadRating: rating, star: best.first,
                            goal: target?.goal ?? "Steady progress",
                            goalPosition: target?.position, divisionSize: size)
    }

    private func take(_ club: Club) {
        guard gameState.takeOverExistingClub(clubId: club.id) != nil else { return }
        preview = nil
        try? SaveManager.shared.autoSave(gameState: gameState)
        gameState.currentScreen = .dashboard
    }
}

/// A club in the picker: crest, name, stature and budget, the board's
/// target, and how strong the squad is.
struct ClubPickRow: View {
    let club: Club
    let info: ClubPickInfo
    var showDivision: Bool = false
    let action: () -> Void

    private var currency: Currency { Currency.of(club.leagueTier.country) }

    var body: some View {
        let budget = Player.formatCurrency(club.finances.transferBudget, in: currency)
        let subtitle = showDivision
            ? "\(club.leagueTier.displayName) · \(club.leagueTier.country.displayName)"
            : "\(StatureWords.club(club.reputation)) · \(budget) to spend"
        Button(action: action) {
            HStack(spacing: 12) {
                CrestView(club: club, size: 44)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(club.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    GFPill(text: info.goal, color: goalColor, icon: "target")
                }
                Spacer(minLength: 6)
                VStack(spacing: 3) {
                    RatingBadge(rating: info.squadRating, size: 36)
                        .accessibilityHidden(true)
                    Text("SQUAD")
                        .font(.gfLabel(9))
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .gfCard()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(club.name). \(showDivision ? "\(club.leagueTier.displayName), \(club.leagueTier.country.displayName)" : StatureWords.club(club.reputation)). Squad rated \(info.squadRating). Transfer budget \(Player.spokenCurrency(club.finances.transferBudget, in: currency)). The board expects: \(info.goal).")
        .accessibilityHint("Opens the job brief")
        .accessibilityAddTraits(.isButton)
    }

    private var goalColor: Color {
        let g = info.goal.lowercased()
        if g.contains("win") || g.contains("title") { return Color(hex: "FF8A65") }
        if g.contains("europe") || g.contains("play-off") || g.contains("promotion") { return Color.gfBanner }
        if g.contains("relegation") || g.contains("bottom") { return Color(hex: "2EC4B6") }
        return Color.gfMint
    }
}

/// The job, laid out before you sign: the board's target, the money and
/// the squad you would inherit.
struct ClubJobBriefView: View {
    let club: Club
    let info: ClubPickInfo
    let onAccept: () -> Void
    @Environment(\.dismiss) private var dismiss

    init(club: Club, info: ClubPickInfo, onAccept: @escaping () -> Void) {
        self.club = club
        self.info = info
        self.onAccept = onAccept
    }

    private var currency: Currency { Currency.of(club.leagueTier.country) }
    private func money(_ v: Int) -> String { Player.formatCurrency(v, in: currency) }
    private func spoken(_ v: Int) -> String { Player.spokenCurrency(v, in: currency) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    banner
                    briefCard
                    factsGrid
                    Button(action: onAccept) {
                        Label("Take the Job", systemImage: "signature")
                    }
                    .buttonStyle(.gfPrimary)
                    .accessibilityHint("Become manager of \(club.name) and start your career")
                    Button("Keep Looking") { dismiss() }
                        .buttonStyle(.gfOutline)
                }
                .padding(16)
            }
            .stadiumBackground()
            .navigationTitle("Job Brief")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var banner: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Color(hex: club.primaryColor)
                Color(hex: club.secondaryColor)
            }
            .frame(height: 6)
            VStack(spacing: 6) {
                CrestView(club: club, size: 72)
                    .accessibilityHidden(true)
                Text(club.name)
                    .font(.gfDisplay(24))
                    .multilineTextAlignment(.center)
                Text("\(club.leagueTier.displayName) · \(club.leagueTier.country.displayName)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(club.stadium) · \(club.stadiumCapacity.formatted()) seats")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.primary.opacity(0.06)))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var briefCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            GFSectionHeader(title: "The Board's Brief", icon: "target")
            Text(info.goal)
                .font(.gfDisplay(22))
            Text(briefDetail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .gfCard()
        .accessibilityElement(children: .combine)
    }

    private var briefDetail: String {
        let warning = "Fall well short and, if the board has lost faith, you can be sacked in the summer."
        guard let pos = info.goalPosition else { return warning }
        if pos == 1 { return "Anything less than first place will disappoint. \(warning)" }
        let size = info.divisionSize > 0 ? " of \(info.divisionSize)" : ""
        return "Finish \(StatureWords.ordinal(pos))\(size) or higher. Beat the target and the board adds to your transfer budget. \(warning)"
    }

    private var factsGrid: some View {
        let turnover = ClubFinances.annualTurnover(reputation: club.reputation, tier: club.leagueTier, capacity: club.stadiumCapacity)
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            SetupFact(title: "Squad strength", value: "\(info.squadRating)",
                      detail: "Average of the best eleven")
            SetupFact(title: "Best player",
                      value: info.star?.fullName ?? "None",
                      detail: info.star.map { "\($0.overall) rated · \($0.primaryPosition.rawValue) · age \($0.age)" })
            SetupFact(title: "Transfer budget", value: money(club.finances.transferBudget),
                      detail: "To spend this window", spokenValue: spoken(club.finances.transferBudget))
            SetupFact(title: "Wage budget", value: "\(money(club.finances.wageBudget))/wk",
                      detail: "Current bill \(money(club.finances.currentWageBill))/wk",
                      spokenValue: "\(spoken(club.finances.wageBudget)) a week")
            SetupFact(title: "Club revenue", value: money(turnover),
                      detail: "A year, all sources", spokenValue: spoken(turnover))
            SetupFact(title: "Stature", value: StatureWords.club(club.reputation),
                      detail: "Reputation \(club.reputation) of 100")
            SetupFact(title: "Squad size", value: "\(club.players.count) players",
                      detail: "\(club.academyProspects.count) in the academy")
            SetupFact(title: "Facilities", value: "Training \(club.trainingFacilityLevel)/5",
                      detail: "Academy \(club.youthAcademyLevel)/5 · Medical \(club.medicalFacilityLevel)/5")
        }
    }
}

// MARK: - Club Creation (owner careers)

public struct ClubCreationView: View {
    @Environment(GameState.self) private var gameState

    @State private var clubName = "Harbour Town"
    @State private var stadiumName = "Quayside Park"
    @State private var cityName = "Bristol"
    @State private var primaryColor = "#1F7A6E"
    @State private var secondaryColor = "#FFFFFF"
    @State private var selectedReplaceClubId: UUID?
    @State private var ownerName = "Sam Carter"
    @State private var clubVision: ClubVision = .sustainable
    @State private var creationError: String?

    private struct Swatch: Hashable {
        let hex: String
        let name: String
    }

    private static let palette: [Swatch] = [
        ("#1F7A6E", "Teal"), ("#C8102E", "Red"), ("#7A263A", "Claret"), ("#E4573D", "Coral"),
        ("#F47A20", "Orange"), ("#FDB913", "Amber"), ("#00A650", "Green"), ("#6CABDD", "Sky blue"),
        ("#003399", "Royal blue"), ("#132257", "Navy"), ("#5B2C83", "Purple"), ("#241F20", "Black"),
        ("#FFFFFF", "White")
    ].map { Swatch(hex: $0.0, name: $0.1) }

    private var leagueTwoClubs: [Club] {
        gameState.clubs.filter { $0.leagueTier == .leagueTwo }.sorted { $0.name < $1.name }
    }

    private var shortCode: String {
        let letters = String(clubName.filter { $0.isLetter }.uppercased().prefix(3))
        return letters.count == 3 ? letters : "CLB"
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                SetupStepHeader(title: gameState.gameMode == .createClub ? "Found your club" : "Create your club",
                                subtitle: gameState.gameMode == .createClub
                                    ? "You are the owner. You hire the manager, set the budgets and build the club; the manager picks the team and the tactics."
                                    : "Name your club, pick its colours and choose the League Two place it takes.")

                identityCard
                if gameState.gameMode == .createClub { ownerCard }
                startCard

                Button(action: launch) {
                    Label(gameState.gameMode == .createClub ? "Launch Owner Career" : "Launch Club", systemImage: "flag.checkered")
                }
                .buttonStyle(.gfPrimary)
                .disabled(!validIdentity || selectedReplaceClubId == nil)
                .opacity(validIdentity && selectedReplaceClubId != nil ? 1 : 0.5)
                .accessibilityHint("Founds the club and opens your career hub")
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .stadiumBackground()
        .navigationTitle("New Career")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Menu") { gameState.currentScreen = .mainMenu }
                    .accessibilityLabel("Back to the main menu")
            }
        }
        .onAppear {
            if selectedReplaceClubId == nil {
                selectedReplaceClubId = leagueTwoClubs.first?.id
            }
        }
        .alert("Check Club Details", isPresented: Binding(get: { creationError != nil }, set: { if !$0 { creationError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(creationError ?? "")
        }
    }

    private var identityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                CrestView(shortName: shortCode, primaryColor: Color(hex: primaryColor),
                          secondaryColor: Color(hex: secondaryColor), size: 64,
                          seedKey: clubName)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(clubName.isEmpty ? "Your Club" : clubName)
                        .font(.title3.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(stadiumName.isEmpty ? "Stadium" : stadiumName) · \(cityName.isEmpty ? "City" : cityName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            SetupTextField(title: "Club name", text: $clubName)
            HStack(spacing: 10) {
                SetupTextField(title: "Stadium", text: $stadiumName)
                SetupTextField(title: "Home city", text: $cityName)
            }
            swatchRow("Main colour", selection: $primaryColor)
            swatchRow("Second colour", selection: $secondaryColor)
        }
        .gfCard()
    }

    private var ownerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GFSectionHeader(title: "You, the Owner", icon: "building.columns.fill")
            SetupTextField(title: "Owner name", text: $ownerName)
            Text("CLUB VISION")
                .font(.gfLabel(10))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
                .accessibilityAddTraits(.isHeader)
            ForEach(ClubVision.allCases) { vision in
                SetupOptionCard(selected: vision == clubVision, action: { clubVision = vision }) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(vision.rawValue).font(.subheadline.weight(.bold))
                        Text(vision.summary).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityLabel("\(vision.rawValue). \(vision.summary)")
            }
        }
        .gfCard()
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GFSectionHeader(title: "Where You Start", icon: "flag.fill")
            Text("New clubs enter League Two, England's fourth tier, in place of an existing club. You take its fixtures and its place in the table; its players become free agents, and you start with a fresh squad of 22.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("Replace")
                    .font(.subheadline)
                Spacer()
                Picker("Club to replace", selection: $selectedReplaceClubId) {
                    Text("Choose a club").tag(nil as UUID?)
                    ForEach(leagueTwoClubs) { club in
                        Text(club.name).tag(club.id as UUID?)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityLabel("League Two club to replace")
            }
        }
        .gfCard()
    }

    private func swatchRow(_ title: String, selection: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.gfLabel(10))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Self.palette, id: \.hex) { swatch in
                        let chosen = selection.wrappedValue.uppercased() == swatch.hex
                        Button { selection.wrappedValue = swatch.hex } label: {
                            Circle()
                                .fill(Color(hex: swatch.hex))
                                .frame(width: 32, height: 32)
                                .overlay(Circle().stroke(Color.primary.opacity(0.25), lineWidth: 1))
                                .padding(3)
                                .overlay(Circle().stroke(Color(hex: "E4573D"), lineWidth: chosen ? 3 : 0))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(title): \(swatch.name)")
                        .accessibilityAddTraits(chosen ? [.isSelected] : [])
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 2)
            }
        }
    }

    private func launch() {
        guard validIdentity else {
            creationError = "Give the club a name, a stadium and a home city."
            return
        }
        guard let targetId = selectedReplaceClubId else {
            creationError = "Choose the League Two club whose place you take."
            return
        }
        if gameState.gameMode == .createClub {
            let name = ownerName.trimmingCharacters(in: .whitespaces)
            gameState.owner = OwnerProfile(name: name.isEmpty ? "Club Owner" : name, vision: clubVision)
        }
        guard gameState.createCustomClub(
            name: clubName.trimmingCharacters(in: .whitespaces),
            // Used only internally; screens always show the full name.
            shortName: shortCode,
            stadium: stadiumName.trimmingCharacters(in: .whitespaces),
            stadiumCapacity: 5000,
            city: cityName.trimmingCharacters(in: .whitespaces),
            primaryColor: primaryColor,
            secondaryColor: secondaryColor,
            replaceClubId: targetId
        ) != nil else {
            creationError = "That club is no longer available. Please choose another."
            return
        }
        try? SaveManager.shared.autoSave(gameState: gameState)
        gameState.currentScreen = .dashboard
    }

    private var validIdentity: Bool {
        !clubName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !stadiumName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !cityName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
