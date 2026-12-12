//
//  PressConferenceView.swift
//  Touchline
//
//  The press room after a big match: a sponsor board of club crests behind
//  the desk, microphones in front, camera flashes, two reporters' questions,
//  and the back page the answers make.
//

import SwiftUI

struct PressConferenceView: View {
    @Environment(GameState.self) private var gameState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let fixture: Fixture

    /// One answered question: what was asked, what you said, what followed.
    private struct Exchange: Identifiable {
        let id: String
        let number: Int
        let question: String
        let says: String
        let reaction: String
        let tone: PressTone
    }

    private enum Focus: Hashable { case room, question(Int), backPage }

    @State private var questions: [PressQuestionItem] = []
    @State private var exchanges: [Exchange] = []
    @State private var loaded = false
    @State private var flash = false
    @AccessibilityFocusState private var focus: Focus?

    private var club: Club? { gameState.userClub }
    private var current: Int { exchanges.count }
    private var finished: Bool { loaded && current >= questions.count }

    /// The tone you used most; ties go to your first answer.
    private var overallTone: PressTone {
        let counts = Dictionary(grouping: exchanges.map(\.tone), by: { $0 }).mapValues(\.count)
        let best = counts.values.max() ?? 0
        return exchanges.first(where: { counts[$0.tone] == best })?.tone ?? .deflect
    }

    var body: some View {
        VStack(spacing: 16) {
            pressRoom
            ForEach(exchanges) { exchange in
                replyCard(exchange)
            }
            if loaded, current < questions.count {
                questionCard(number: current + 1, item: questions[current])
                    .id(questions[current].id)
            } else if finished, !exchanges.isEmpty {
                backPage
            } else if loaded {
                Text("The press have had their answers.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            guard !loaded else { return }
            // Built once, so the questions never change while you answer.
            questions = gameState.pressConferenceQuestions(for: fixture)
            loaded = true
        }
        .task {
            // Put VoiceOver on the first question once the screen settles.
            try? await Task.sleep(for: .milliseconds(500))
            focus = questions.isEmpty ? .room : .question(0)
        }
        .task {
            // A few camera flashes as the manager sits down.
            guard !reduceMotion else { return }
            for _ in 0..<4 {
                try? await Task.sleep(for: .milliseconds(Int.random(in: 300...900)))
                withAnimation(.easeOut(duration: 0.08)) { flash = true }
                try? await Task.sleep(for: .milliseconds(90))
                withAnimation(.easeIn(duration: 0.25)) { flash = false }
            }
        }
    }

    /// Records an answer and moves VoiceOver straight to the next question,
    /// whose heading reads the reaction first. One double tap per answer.
    private func answer(_ choice: PressAnswer, to item: PressQuestionItem, number: Int) {
        guard number == current + 1, current < questions.count else { return }
        let reaction = gameState.applyPressAnswer(choice, fixtureId: fixture.id)
        exchanges.append(Exchange(id: item.id, number: number, question: item.text,
                                  says: choice.says, reaction: reaction, tone: choice.tone))
        if exchanges.count >= questions.count {
            gameState.publishBackPage(for: fixture, tone: overallTone, quote: exchanges.first?.says)
            try? SaveManager.shared.autoSave(gameState: gameState)
        }
        let next: Focus = exchanges.count >= questions.count ? .backPage : .question(exchanges.count)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            focus = next
        }
    }

    // MARK: - The room

    /// The sponsor board, the desk and the microphones.
    private var pressRoom: some View {
        ZStack(alignment: .bottom) {
            // The board: the club's crest and name, tiled.
            LinearGradient(colors: [Color(hex: club?.primaryColor ?? "#1F3A93"), Color.black.opacity(0.9)],
                           startPoint: .top, endPoint: .bottom)
            boardPattern
                .opacity(0.35)
            // The desk.
            VStack(spacing: 0) {
                Spacer()
                HStack(alignment: .bottom, spacing: 26) {
                    microphone(Color(hex: "E4573D"))
                    microphone(Color.white)
                    microphone(Color(hex: "2EC4B6"))
                }
                .padding(.bottom, -4)
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: [Color(hex: "2A2A2A"), Color(hex: "111111")], startPoint: .top, endPoint: .bottom))
                    .frame(height: 34)
                    .overlay(
                        Text("PRESS CONFERENCE")
                            .font(.gfLabel(13))
                            .tracking(4)
                            .foregroundStyle(.white.opacity(0.85))
                    )
            }
            .padding(.horizontal, 24)
            // The flashes.
            Color.white.opacity(flash ? 0.55 : 0)
                .allowsHitTesting(false)
        }
        .frame(height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.15), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The press room. \(club?.name ?? "The club") board behind the desk, three microphones in front of you. \(questions.count) questions from the press.")
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($focus, equals: .room)
    }

    /// Club crests and names in a sponsor-board grid.
    private var boardPattern: some View {
        GeometryReader { geo in
            let columns = 4
            let size = geo.size.width / CGFloat(columns)
            VStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<columns, id: \.self) { col in
                            Group {
                                if (row + col).isMultiple(of: 2), let club {
                                    CrestView(club: club, size: 26)
                                } else {
                                    Text((club?.shortName ?? "TL").uppercased())
                                        .font(.gfLabel(12))
                                        .foregroundStyle(.white)
                                }
                            }
                            .frame(width: size, height: 40)
                        }
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// A microphone on its stand.
    private func microphone(_ colour: Color) -> some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(hex: "333333")).frame(width: 16, height: 26)
                .overlay(Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1))
            Rectangle().fill(colour).frame(width: 20, height: 7)
            Rectangle().fill(Color(hex: "555555")).frame(width: 3, height: 26)
        }
        .accessibilityHidden(true)
    }

    // MARK: - Questions and answers

    private func questionCard(number: Int, item: PressQuestionItem) -> some View {
        let reporter = gameState.pressReporter(for: fixture, question: number)
        let lastReaction = exchanges.last.map { "Reaction: \($0.reaction) " } ?? ""
        return VStack(alignment: .leading, spacing: 12) {
            // Reporter and question, read as one heading.
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.white.opacity(0.8))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reporter.name).font(.subheadline.weight(.bold))
                        Text(reporter.outlet).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("Q\(number) of \(questions.count)")
                        .font(.gfLabel(13))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.15)))
                }
                Text("“\(item.text)”")
                    .font(.body.weight(.semibold))
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.1)))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(lastReaction)Question \(number) of \(questions.count), from \(reporter.name), \(reporter.outlet). \(item.text)")
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused($focus, equals: .question(number - 1))

            ForEach(item.answers) { choice in
                Button {
                    answer(choice, to: item, number: number)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(choice.tone.rawValue, systemImage: choice.tone.icon)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(toneColour(choice.tone))
                        Text("“\(choice.says)”")
                            .font(.subheadline)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(toneColour(choice.tone).opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(toneColour(choice.tone).opacity(0.7), lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(choice.tone.rawValue). \(choice.says)")
            }
        }
        .padding(16)
        .gfCard()
    }

    private func toneColour(_ tone: PressTone) -> Color {
        switch tone {
        case .praise: return Color(hex: "7FD99A")
        case .demand: return Color(hex: "F2727F")
        case .deflect: return Color(hex: "9DB4FF")
        }
    }

    private func replyCard(_ exchange: Exchange) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Q\(exchange.number): \(exchange.question)")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "quote.bubble.fill").foregroundStyle(toneColour(exchange.tone))
                Text("“\(exchange.says)”").font(.subheadline.weight(.semibold))
            }
            Text(exchange.reaction).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .gfCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Question \(exchange.number): \(exchange.question) You said: \(exchange.says) \(exchange.reaction)")
    }

    /// Tomorrow's back page, as a newspaper.
    private var backPage: some View {
        let headline = gameState.backPageHeadline(for: fixture, tone: overallTone)
        let quote = exchanges.first?.says ?? ""
        return VStack(spacing: 8) {
            Text("THE BACK PAGE")
                .font(.system(size: 13, weight: .black, design: .serif))
                .tracking(3)
                .foregroundStyle(Color(hex: "B00020"))
            Rectangle().fill(Color.black).frame(height: 2)
            Text(headline)
                .font(.system(size: 24, weight: .black, design: .serif))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
            Rectangle().fill(Color.black.opacity(0.6)).frame(height: 1)
            if !quote.isEmpty {
                Text("“\(quote)”")
                    .font(.system(size: 14, weight: .semibold, design: .serif))
                    .italic()
                    .foregroundStyle(.black.opacity(0.85))
                    .multilineTextAlignment(.center)
            }
            Text("Tomorrow's papers lead on your press conference.")
                .font(.system(size: 12, design: .serif))
                .foregroundStyle(.black.opacity(0.7))
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: "F4EFE4")))
        .rotationEffect(.degrees(reduceMotion ? 0 : -1.5))
        .shadow(color: .black.opacity(0.4), radius: 10, y: 6)
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reaction: \(exchanges.last?.reaction ?? "") Tomorrow's back page: \(headline). \(quote)")
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($focus, equals: .backPage)
    }
}
