//
//  TouchlineApp.swift
//  Touchline
//
//  Created for Touchline - iOS Football Manager Game.
//  Application entrypoint initializing the root GameState environment
//  and handling background state autosaving.
//

import SwiftUI

@main
struct TouchlineApp: App {
    
    @State private var gameState: GameState
    /// The career is loading in the background (the splash shows).
    @State private var loading = false
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        // The crowd recordings are loaded up front, so the first live match
        // has its crowd from kick-off.
        CrowdAtmosphere.shared.warmUp()
        // Native segmented controls match the capsule tabs: navy track,
        // white selected segment, condensed capitals.
        let seg = UISegmentedControl.appearance()
        seg.selectedSegmentTintColor = .white
        seg.backgroundColor = UIColor(red: 0.063, green: 0.188, blue: 0.212, alpha: 0.95)
        let font = UIFont.systemFont(ofSize: 12, weight: .heavy)
        seg.setTitleTextAttributes([.foregroundColor: UIColor.white, .font: font], for: .normal)
        seg.setTitleTextAttributes([.foregroundColor: UIColor(red: 0.027, green: 0.09, blue: 0.1, alpha: 1), .font: font], for: .selected)
        // Crash-test start states (only with a -uitest- launch argument).
        if let harness = UITestHarness.makeState() {
            _gameState = State(initialValue: harness)
            return
        }
        // The app opens at once on an empty state; the career (or a new
        // world) loads in the background behind the splash. Loading it here,
        // before the first frame, left a blank screen for seconds and risked
        // iOS ending a slow launch.
        _gameState = State(initialValue: GameState())
        _loading = State(initialValue: true)
    }

    /// Reads the autosave (or builds a new world) off the main thread.
    nonisolated private static func loadWorld() -> GameState {
        do {
            let savedState = try SaveManager.shared.loadAutoSave()
            // Always land on the main menu when the app opens, so the user
            // deliberately chooses "Continue Career" rather than being dropped
            // mid-screen. The career state itself is preserved.
            savedState.currentScreen = .mainMenu
            savedState.isMatchInProgress = false
            savedState.compactArchivedResults()
            savedState.seedRivalriesIfNeeded()
            savedState.ensureGoalkeepersEverywhere()
            return savedState
        } catch SaveManagerError.fileNotFound(_) {
            return GameState.makeFreshWorld()
        } catch {
            // The autosave exists but could not be read (for example it was
            // written by an incompatible build). Move it aside instead of letting
            // the next background autosave silently overwrite the career.
            SaveManager.shared.quarantineUnreadableSave(.autoSave)
            return GameState.makeFreshWorld()
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(gameState)
                    .accessibilityHidden(loading)
                if loading {
                    LaunchSplash()
                        .transition(.opacity)
                        .accessibilityAddTraits(.isModal)
                }
            }
            .task {
                guard loading else { return }
                let world = await Task.detached(priority: .userInitiated) { Self.loadWorld() }.value
                gameState.replaceContents(with: world, keepPreferences: false)
                withAnimation(.easeOut(duration: 0.25)) { loading = false }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Save once when the app is backgrounded. `.inactive` also fires for
            // transient interruptions (Control Centre, notifications), and
            // encoding the whole world twice in a row there caused visible hitches.
            guard newPhase == .background else { return }
            // A freshly bootstrapped world is not a career; never let it
            // overwrite a real autosave.
            guard gameState.hasStartedCareer else { return }
            // Synchronous: the write must finish before iOS suspends the app.
            try? SaveManager.shared.autoSaveNow(gameState: gameState)
        }
    }
}

/// Shown while the career loads: the Touchline mark on the night sky.
struct LaunchSplash: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "0B2A2F"), Color(hex: "051113")], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: "1B4D52"), Color(hex: "07171A")],
                                             startPoint: .topTrailing, endPoint: .bottomLeading))
                        .frame(width: 88, height: 88)
                    VStack(spacing: 0) {
                        Rectangle().fill(Color.white).frame(width: 48, height: 10)
                        Rectangle().fill(Color.white).frame(width: 10, height: 42)
                    }
                    .offset(y: -18)
                    Rectangle().fill(Color(hex: "E4573D")).frame(width: 88, height: 6)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .accessibilityHidden(true)
                Text("TOUCHLINE")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .tracking(4)
                    .foregroundStyle(.white)
                ProgressView().tint(.white)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Touchline. Loading your career.")
    }
}
