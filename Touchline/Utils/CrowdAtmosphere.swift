//
//  CrowdAtmosphere.swift
//  Touchline
//
//  Real stadium crowd sound for live matches, built from recordings released
//  into the public domain (CC0) on Freesound; see Sounds/CREDITS.md. A crowd
//  bed loops under the match, chosen by the size of the home stadium, and the
//  home supporters react to what happens: a roar for a home goal, a groan for
//  an away goal, an "ooh" for the woodwork, boos for bookings against them,
//  applause for a save, and singing when their side is on top.
//

import AVFoundation
import Foundation

public final class CrowdAtmosphere {
    public static let shared = CrowdAtmosphere()

    enum Clip: String, CaseIterable {
        case bedSmall = "crowd_bed_small"
        case bedMedium = "crowd_bed_medium"
        case bedLarge = "crowd_bed_large"
        case goal1 = "crowd_goal_1"
        case goal2 = "crowd_goal_2"
        case goal3 = "crowd_goal_3"
        case ooh1 = "crowd_ooh_1"
        case ooh2 = "crowd_ooh_2"
        case groan = "crowd_groan"
        case boo = "crowd_boo"
        case cheer = "crowd_cheer"
        case applause = "crowd_applause"
        case chant = "crowd_chant"
        case whistle = "referee_whistle"
        // The second set: more roars, songs, drums, whistling, clapping,
        // the ball being struck, the long whistle and a title party.
        case roarExcited = "crowd_roar_excited"
        case roar2 = "crowd_roar_2"
        case sing2 = "crowd_sing_2"
        case drums1 = "stadium_drums_1"
        case drums2 = "stadium_drums_2"
        case fanWhistling = "crowd_whistling"
        case clapRhythm = "crowd_clap_rhythm"
        case ballKick = "ball_kick"
        case whistleLong = "referee_whistle_long"
        case titleParty = "crowd_title_party"
    }

    /// When the stands last did something of their own (a song, drums,
    /// clapping), so they don't do it every minute.
    private var lastTerraceMoment = Date.distantPast

    /// Settings keys (Settings, Crowd Sound).
    public static let enabledKey = "tlCrowdSoundEnabled"
    public static let volumeKey = "tlCrowdVolume"

    private var bed: AVAudioPlayer?
    private var reactions: [AVAudioPlayer] = []
    /// Ready-made players for each reaction clip, reused instead of decoding
    /// a fresh one for every kick, whistle and cheer (that stalled the main
    /// thread several times a second at Very Fast).
    private var pool: [Clip: [AVAudioPlayer]] = [:]
    /// When each clip last started, so the same sound doesn't stack up.
    private var lastStarted: [Clip: Date] = [:]
    private var cache: [Clip: Data] = [:]
    private var intensity: Float = 0.4
    private var lastChant = Date.distantPast
    /// Every scheduled reaction captures this value.  Leaving the live-match
    /// screen invalidates it, so a delayed goal or whistle cannot restart
    /// audio after the player has gone back to the hub.
    private var matchGeneration = 0

    private init() {
        UserDefaults.standard.register(defaults: [Self.enabledKey: true, Self.volumeKey: 0.8])
    }

    private var enabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }
    private var masterVolume: Float { Float(UserDefaults.standard.double(forKey: Self.volumeKey)) }

    private func data(_ clip: Clip) -> Data? {
        if let d = cache[clip] { return d }
        guard let url = Bundle.main.url(forResource: clip.rawValue, withExtension: "m4a"),
              let d = try? Data(contentsOf: url) else { return nil }
        cache[clip] = d
        return d
    }

    private func player(_ clip: Clip) -> AVAudioPlayer? {
        guard let d = data(clip), let p = try? AVAudioPlayer(data: d) else { return nil }
        p.prepareToPlay()
        return p
    }

    // MARK: - Match control

    /// Starts the crowd for a match at a stadium of the given size.
    /// A European night, a cup tie or a derby: a louder, busier crowd.
    private var bigOccasion = false

    public func startMatch(capacity: Int, bigOccasion: Bool = false) {
        stopMatch()
        self.bigOccasion = bigOccasion
        matchGeneration += 1
        guard enabled else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let clip: Clip = capacity >= 50_000 ? .bedLarge : capacity >= 18_000 ? .bedMedium : .bedSmall
        guard let p = player(clip) else { return }
        p.numberOfLoops = -1
        intensity = bigOccasion ? 0.6 : 0.4
        p.volume = 0
        p.play()
        p.setVolume(bedVolume, fadeDuration: 1.5)
        bed = p
        play(.whistle, volume: 0.9)
    }

    /// Called every minute of a live match: if the crowd is not running
    /// (the first match of a session could start silent, when the screen
    /// appeared and disappeared once as it opened), bring it in.
    public func ensureRunning(capacity: Int) {
        guard enabled else { return }
        if let bed, bed.isPlaying { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let clip: Clip = capacity >= 50_000 ? .bedLarge : capacity >= 18_000 ? .bedMedium : .bedSmall
        guard let p = player(clip) else { return }
        p.numberOfLoops = -1
        p.volume = 0
        p.play()
        p.setVolume(bedVolume, fadeDuration: 1.0)
        bed = p
    }

    /// Loads the crowd recordings ahead of the first match, so the crowd is
    /// there from kick-off.
    public func warmUp() {
        DispatchQueue.global(qos: .utility).async {
            for clip in Clip.allCases {
                guard let url = Bundle.main.url(forResource: clip.rawValue, withExtension: "m4a"),
                      let d = try? Data(contentsOf: url) else { continue }
                DispatchQueue.main.async { [weak self] in self?.cache[clip] = d }
            }
        }
    }

    public func pause() { bed?.pause(); reactions.forEach { $0.pause() } }
    public func resume() { if enabled { bed?.play() } }

    public func stopMatch() {
        matchGeneration += 1
        bed?.setVolume(0, fadeDuration: 0.6)
        let old = bed
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { old?.stop() }
        bed = nil
        reactions.forEach { $0.stop() }
        reactions.removeAll()
    }

    /// The full-time whistle, then the crowd fades. The verdict on the result
    /// is played by the full-time screen, for live and simulated matches alike.
    public func fullTime() {
        play(.whistleLong, volume: 1)
        let bed = self.bed
        bed?.setVolume(0, fadeDuration: 3)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { bed?.stop() }
        self.bed = nil
    }

    /// The supporters' verdict on your result: a roar for a win, boos for a
    /// defeat, polite applause for a draw. Works without a live crowd running,
    /// so simulated matches get it too.
    public func resultVerdict(outcome: String) {
        guard enabled else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        switch outcome {
        case "W":
            play([.goal1, .goal3].randomElement()!, volume: 0.9, delay: 0.3)
            play(.applause, volume: 0.7, delay: 3.5)
        case "L":
            play(.boo, volume: 1, delay: 0.3)
        default:
            play(.applause, volume: 0.6, delay: 0.3)
        }
    }

    /// Lets the crowd settle between incidents.
    public func tickMinute(homeLeading: Bool, homeTrailing: Bool = false, minute: Int = 0) {
        intensity = max(0.3, intensity * 0.94)
        bed?.setVolume(bedVolume, fadeDuration: 0.4)
        guard enabled, bed != nil else { return }
        if homeLeading, Date().timeIntervalSince(lastChant) > 40, Int.random(in: 0..<10) == 0 {
            lastChant = Date()
            play([.chant, .sing2].randomElement()!, volume: 0.65)
            return
        }
        // The stands do things of their own now and then: drums and songs
        // through the game, clapping to drive the side on, and whistles for
        // the referee to blow up when they're holding on late.
        // Big occasions: the stands are busier.
        let gap: Double = bigOccasion ? 15 : 25
        let odds = bigOccasion ? 8 : 14
        guard Date().timeIntervalSince(lastTerraceMoment) > gap, Int.random(in: 0..<odds) == 0 else { return }
        lastTerraceMoment = Date()
        if minute >= 80 && homeLeading {
            play(.fanWhistling, volume: 0.6)
        } else if minute >= 70 && homeTrailing {
            play(.clapRhythm, volume: 0.65)
        } else {
            play([.drums1, .drums2, .sing2, .clapRhythm].randomElement()!, volume: 0.5)
        }
    }

    /// A title, promotion or trophy: the whole ground celebrates.
    public func celebration() {
        guard enabled else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        play(.titleParty, volume: 1, delay: 0.2)
        play(.roarExcited, volume: 0.7, delay: 0.4)
    }

    private var bedVolume: Float { min(1, (0.35 + intensity * 0.6) * masterVolume) }

    private func lift(_ amount: Float) {
        intensity = min(1, max(0.25, intensity + amount))
        bed?.setVolume(bedVolume, fadeDuration: 0.3)
    }

    /// How the home crowd reacts to an event.
    public func react(to event: MatchEvent) {
        guard enabled, bed != nil else { return }
        let home = event.isHomeTeam
        switch event.type {
        case .goal, .penalty:
            if home {
                play([.goal1, .goal2, .goal3, .roarExcited, .roar2].randomElement()!, volume: 1)
                lift(0.6)
            } else {
                play(.groan, volume: 1)
                lift(-0.2)
            }
        case .ownGoal:
            // Credited to the side that benefits.
            play(home ? .groan : .goal1, volume: 1)
            lift(home ? -0.2 : 0.6)
        case .woodwork:
            play(.ballKick, volume: 0.6)
            play([.ooh1, .ooh2].randomElement()!, volume: 1, delay: 0.2)
            lift(0.3)
        case .chance, .chanceMissed:
            play(.ballKick, volume: 0.5)
            if home { play([.ooh1, .ooh2].randomElement()!, volume: 0.75, delay: 0.2); lift(0.15) }
        case .shotOnTarget:
            // The keeper saves: the home end groans or applauds its keeper.
            play(.ballKick, volume: 0.55)
            play(home ? .ooh1 : .applause, volume: 0.8, delay: 0.2)
            lift(0.2)
        case .freeKick:
            play(.whistle, volume: 0.7)
            play(.ballKick, volume: 0.55, delay: 0.6)
        case .corner:
            // The home end claps the corner in.
            if home { play(.clapRhythm, volume: 0.5) }
        case .yellowCard:
            play(.whistle, volume: 0.7)
            play(home ? .boo : .cheer, volume: home ? 0.85 : 0.5, delay: 0.3)
            lift(0.1)
        case .redCard, .secondYellow:
            play(.whistle, volume: 0.8)
            play(home ? .boo : [.cheer, .fanWhistling].randomElement()!, volume: 1, delay: 0.3)
            lift(0.3)
        case .penaltyMissed:
            play(home ? .groan : .cheer, volume: 1)
            lift(0.3)
        case .injury:
            play(.applause, volume: 0.45)
        case .substitution:
            if home { play(.applause, volume: 0.4) }
        case .halfTime:
            play(.whistleLong, volume: 1)
            play(.applause, volume: 0.6, delay: 0.7)
        case .kickOff:
            play(.whistle, volume: 0.9)
        default:
            break
        }
    }

    /// An idle player for the clip from the pool, or a new one (up to three
    /// of each clip at once).
    private func pooledPlayer(_ clip: Clip) -> AVAudioPlayer? {
        var players = pool[clip] ?? []
        if let idle = players.first(where: { !$0.isPlaying }) {
            idle.currentTime = 0
            return idle
        }
        guard players.count < 3, let fresh = player(clip) else { return nil }
        players.append(fresh)
        pool[clip] = players
        return fresh
    }

    private func play(_ clip: Clip, volume: Float, delay: TimeInterval = 0) {
        guard enabled else { return }
        let generation = matchGeneration
        let work = { [weak self] in
            guard let self, generation == self.matchGeneration else { return }
            // The same sound twice within a moment adds nothing but noise.
            let now = Date()
            if let last = self.lastStarted[clip], now.timeIntervalSince(last) < 0.4 { return }
            // Never more than five reactions at once: the big moments still get through.
            self.reactions.removeAll { !$0.isPlaying }
            let big: Set<Clip> = [.goal1, .goal2, .goal3, .roarExcited, .roar2, .groan, .whistleLong, .titleParty]
            if self.reactions.count >= 5 && !big.contains(clip) { return }
            guard let p = self.pooledPlayer(clip) else { return }
            self.lastStarted[clip] = now
            p.volume = min(1, volume * self.masterVolume)
            p.play()
            self.reactions.append(p)
        }
        if delay > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work) } else { work() }
    }
}
