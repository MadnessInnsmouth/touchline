//
//  BackgroundWork.swift
//  Touchline
//
//  Heavy steps (Continue to the next match, simulating a match and the rest
//  of its round, skipping to full time) run on a copy of the game off the
//  main thread. The screen keeps drawing and VoiceOver keeps working; a
//  small "working" card blocks taps until the copy is swapped back in.
//

import Foundation

extension GameState {

    /// Runs `work` on a background copy of the game, then makes the copy the
    /// live game. Does nothing if another step is already running.
    @MainActor
    public func performInBackground(_ label: String = "Working…", _ work: @escaping (GameState) -> Void) async {
        guard workingLabel == nil else { return }
        workingLabel = label
        let copy = makeSnapshot()
        copy.liveMatch = liveMatch
        copy.savesDisabled = true
        await Task.detached(priority: .userInitiated) { work(copy) }.value
        copy.savesDisabled = false
        let review = copy.showingSeasonReview
        replaceContents(with: copy)
        liveMatch = copy.liveMatch
        showingSeasonReview = review
        workingLabel = nil
        try? SaveManager.shared.autoSave(gameState: self)
    }
}
