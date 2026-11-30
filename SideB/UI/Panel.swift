import AppKit
import SwiftUI

/// Every row's light: soft under the pointer, Row Light when pressed or playing. `reach` lets it run past the
/// column, so a row's artwork stays lined up with the cover above it.
struct RowLightStyle: ButtonStyle {
    /// Row Light (`row-highlight`).
    static let rowLight = 0.18
    static let hoverLight = 0.1

    static func light(current: Bool, hovering: Bool, pressed: Bool) -> Double {
        current || pressed ? rowLight : hovering ? hoverLight : 0
    }

    var current = false
    var reach: CGFloat = 0
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        // Grown by `reach` for the light, the click and the hover alike, then given back so the layout is the
        // label's own: the whole lit area answers the pointer.
        configuration.label
            .padding(reach)
            .contentShape(Rectangle())
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.white.opacity(Self.light(current: current, hovering: hovering, pressed: configuration.isPressed)))
            }
            .onHover { hovering = $0 }
            .padding(-reach)
            .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

/// The glass panel that drops from the menu bar strip.
struct PanelView: View {
    static let width: CGFloat = 272

    @ObservedObject var nowPlaying: NowPlaying
    @ObservedObject private var player: PodcastPlayer
    @ObservedObject var library: LibraryStore
    @ObservedObject var artwork: ArtworkCache
    let onLibrary: () -> Void
    @State private var hovering = false
    /// What the header showed last time the cover was settled; kept while a new song's cover loads.
    @State private var settledDisplay: NowPlayingDisplay?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Pops the mini player out, or puts it back; nil hides the button.
    let onPopOut: (() -> Void)?
    /// Whether the mini player is out, so the corner button offers to show or hide it.
    let placement: MiniPlacement?
    /// Clicking the cover opens or closes the list window.
    let onCover: (() -> Void)?
    /// Tells the cover's hint whether a Music song plays from an album or a playlist.
    let list: ListModel?
    /// The one-time caption that teaches scrolling over the line.
    let lesson: ScrollLesson?

    init(nowPlaying: NowPlaying, library: LibraryStore, artwork: ArtworkCache, onLibrary: @escaping () -> Void,
         onPopOut: (() -> Void)? = nil, placement: MiniPlacement? = nil, onCover: (() -> Void)? = nil,
         list: ListModel? = nil, lesson: ScrollLesson? = nil) {
        self.onPopOut = onPopOut
        self.placement = placement
        self.onCover = onCover
        self.list = list
        self.lesson = lesson
        self.nowPlaying = nowPlaying
        _player = ObservedObject(wrappedValue: nowPlaying.player)
        self.library = library
        self.artwork = artwork
        self.onLibrary = onLibrary
    }

    /// Between the panel's rows.
    static let rowSpacing: CGFloat = 14
    static let panelPadding: CGFloat = 16
    static let panelCornerRadius: CGFloat = 30
    /// The cover's corners run parallel with the panel's: its radius less the gap between them.
    static let coverCornerRadius: CGFloat = panelCornerRadius - panelPadding
    static let titleSize: CGFloat = 16

    /// Where the cover sits in the panel window's content view (inside the shadow margin), for the list's
    /// popover to point at.
    /// The panel's glass in its window's content view: the window less the clear margin for its shadow.
    static func glassRect(in bounds: NSRect, flipped: Bool, margin: NSEdgeInsets) -> NSRect {
        NSRect(x: bounds.minX + margin.left, y: bounds.minY + (flipped ? margin.top : margin.bottom),
               width: bounds.width - margin.left - margin.right, height: bounds.height - margin.top - margin.bottom)
    }

    static func coverRect(in bounds: NSRect, flipped: Bool, margin: NSEdgeInsets) -> NSRect {
        let side: CGFloat = 240
        let x = bounds.minX + margin.left + panelPadding
        let top = margin.top + panelPadding
        let y = flipped ? bounds.minY + top : bounds.maxY - top - side
        return NSRect(x: x, y: y, width: side, height: side)
    }
    static let subtitleSize: CGFloat = 12
    /// The times under the progress line, at one size however long the episode.
    static let timeFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)

    var body: some View {
        // No GlassEffectContainer: it draws all its glass as one layer, merging separate controls into one.
        VStack(spacing: Self.rowSpacing) {
            if let display = nowPlaying.display {
                header(display)
                playbackRow(display)
                if let lesson { LessonCaption(lesson: lesson, kind: display.kind) }
                if display.kind == .podcast, let failure = player.failure {
                    VStack(spacing: 8) {
                        Text(Self.failureMessage(failure))
                            .font(.system(size: Self.subtitleSize))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        // Play reloads the episode after a failure.
                        Self.pill("Try Again") { player.play() }
                    }
                    .frame(maxWidth: .infinity)
                }
                if display.kind == .podcast, !nowPlaying.chapters.isEmpty { chapterMenu }
                if display.kind == .music, let remote = nowPlaying.music { CommandFailureNote(remote: remote) }
                if nowPlaying.music?.source == .spotify, display.kind == .music, let account = list?.spotify {
                    SpotifySignInNote(account: account)
                }
                if display.kind == .music, let paused = nowPlaying.pausedEpisode { resumeRow(paused) }
                // The podcast queue: under a song it would read as what plays after the song.
                if display.kind == .podcast { upNext }
            } else {
                VStack(spacing: 4) {
                    Text(Self.emptyTitle).font(.system(size: Self.titleSize, weight: .semibold))
                    Text(Self.emptyLine)
                        .font(.system(size: Self.subtitleSize))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Self.pill("Find a Show\u{2026}", action: onLibrary)
                if let remote = nowPlaying.music { MusicAccessNote(remote: remote) }
            }
        }
        .padding(Self.panelPadding)
        .padding(.bottom, 2)
        .onHover { hovering = $0 }
        .frame(width: Self.width)
        .background(WindowGlass(cornerRadius: Self.panelCornerRadius, tint: CoverTint.glassTint(for: coverImage)))
    }

    // MARK: Header

    /// The cover and title change together: a new song keeps the last one's until its cover is in, then both
    /// develop in at once.
    private func header(_ current: NowPlayingDisplay) -> some View {
        let settled = nowPlaying.coverSettled
        let display = settled ? current : (settledDisplay ?? current)
        let identity = settled ? nowPlaying.coverIdentity : nil
        return VStack(alignment: .leading, spacing: 10) {
            // While waiting, a podcast's cover mustn't borrow the last song's artwork.
            let cover = CoverButton(artwork: artwork, display: display,
                                    image: display.kind == .music ? nowPlaying.musicArtwork : nil, identity: identity,
                                    hint: coverHint, spokenHint: spokenCoverHint, action: onCover,
                                    hintOpacity: Self.hintOpacity(hovering: hovering))
                .overlay(alignment: .top) { coverCorners }
            if let list {
                CoverFlip(list: list, nowPlaying: nowPlaying, tint: coverImage.flatMap(CoverTint.backColour(for:)),
                          turnBack: onCover) { cover }
            } else {
                cover
            }
            titles(display)
                .id(display.title + "\u{1F}" + display.subtitle)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .opacity.combined(with: .offset(y: 6)), removal: .opacity))
        }
        .animation(CoverButton.develop, value: display.title + "\u{1F}" + display.subtitle)
        // Label ink: `.primary` renders grey on glass.
        .foregroundStyle(Color(nsColor: .labelColor))
        .onAppear { settledDisplay = current }
        .onChange(of: settled ? current : nil) { _, now in
            if let now { settledDisplay = now }
        }
    }

    private func titles(_ display: NowPlayingDisplay) -> some View {
        ZStack(alignment: .topLeading) {
            // Always room for a two-line title and the line under it, so the playback buttons stay put from song
            // to song and a click on Next can't miss because a title wrapped.
            VStack(spacing: 2) {
                Text(verbatim: "A\nA").font(.system(size: Self.titleSize, weight: .semibold))
                Text(verbatim: "A").font(.system(size: Self.subtitleSize))
            }
            .hidden()
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(display.title)
                    .font(.system(size: Self.titleSize, weight: .semibold))
                    .lineLimit(2)
                    .help(display.title)    // a long title is cut short; the pointer reads it whole
                if !display.subtitle.isEmpty || display.source != nil {
                    HStack(spacing: 5) {
                        if !display.subtitle.isEmpty {
                            Text(display.subtitle)
                                .font(.system(size: Self.subtitleSize))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .help(display.subtitle)
                        }
                        if let source = display.source {
                            SourceMark(source: source)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The cover's picture, once it's in: the glass and the back of the cover take their colour from it.
    private var coverImage: NSImage? {
        guard let display = nowPlaying.display else { return nil }
        return (display.kind == .music ? nowPlaying.musicArtwork : nil) ?? artwork.image(for: display.artworkURL)
    }

    private var coverHint: String {
        ListContent.hint(mode: nowPlaying.mode, source: nowPlaying.music?.source,
                         contextKind: nowPlaying.music?.contextKind)
    }

    private var spokenCoverHint: String {
        ListContent.spokenHint(mode: nowPlaying.mode, source: nowPlaying.music?.source,
                               contextKind: nowPlaying.music?.contextKind)
    }

    /// Library and Show Mini Player sit faintly in the cover's top corners, and come up fully under the pointer.
    /// The cover's hint rests quieter than full, so the art keeps its corner, but louder than the corner buttons,
    /// because turning the cover is the thing to find. It comes up with them under the pointer.
    static func hintOpacity(hovering: Bool) -> Double {
        hovering ? 1 : 0.6
    }

    static func cornerOpacity(hovering: Bool) -> Double {
        hovering ? 1 : 0.35
    }

    private var coverCorners: some View {
        HStack {
            CornerButton(label: "Library", action: onLibrary) {
                LibraryGlyph().fill(Color(nsColor: .labelColor)).frame(width: 13, height: 12)
            }
            Spacer(minLength: 0)
            if let onPopOut {
                if let placement {
                    PopOutCorner(placement: placement, action: onPopOut)
                } else {
                    CornerButton(label: MiniPlacement.title(isOut: false), action: onPopOut) { PopOutArrow(back: false) }
                }
            }
        }
        .padding(10)
        .opacity(Self.cornerOpacity(hovering: hovering))
        .animation(.easeOut(duration: 0.15), value: hovering)
    }

    // MARK: Progress and times

    /// The times sit under the ends of the progress line.
    /// The progress line with the times under it, then back, play/pause and forward (and a podcast's speed).
    private func playbackRow(_ display: NowPlayingDisplay) -> some View {
        VStack(spacing: 10) {
            VStack(spacing: 2) {
                ProgressLine(nowPlaying: nowPlaying)
                ZStack {
                    HStack {
                        if let volume = nowPlaying.volumeShown {
                            // Option + scroll sets the volume, said here for a second; the line stays on the time.
                            Text("Volume \(volume)%")
                                .contentTransition(.numericText(value: Double(volume)))
                        } else {
                            Text(TimeFormat.clock(nowPlaying.displayPosition))
                        }
                        Spacer(minLength: 8)
                        if let duration = display.duration {
                            Text(TimeFormat.remaining(max(0, duration - nowPlaying.displayPosition)))
                        }
                    }
                    .lineLimit(1)
                    .font(Font(Self.timeFont))
                    .foregroundStyle(.secondary)
                    // A podcast's speed sits between the times, clear of the buttons below.
                    if display.kind == .podcast, player.episode != nil {
                        Button { nowPlaying.cycleRate() } label: {
                            Text(Self.rateLabel(player.rate))
                                .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .help("Playback speed")
                        .accessibilityLabel("Speed \(Self.rateLabel(player.rate))")
                    }
                }
            }
            TransportControls(nowPlaying: nowPlaying)
        }
    }

    // MARK: Pills and the Resume row

    /// While music has the controls, the waiting podcast is one click away.
    private func resumeRow(_ episode: Episode) -> some View {
        // A side option, so it has no container until the pointer is on it, like the Up Next rows under it.
        Button { nowPlaying.resumePodcast() } label: {
            HStack(spacing: 8) {
                ArtworkView(cache: artwork, url: episode.show?.artworkURL, seed: episode.show?.title ?? episode.title,
                            size: 28, cornerRadius: 6)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Resume podcast")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(nsColor: .labelColor))
                    Text(Self.resumeDetail(show: episode.show?.title, episode: episode.title))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .truncationMode(.tail)
                }
                .lineLimit(1)
                Spacer(minLength: 6)
                // Its key, faint, so it can be found without the list in the menu.
                Text(verbatim: "R")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 16, height: 16)
                    .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(RowLightStyle(reach: 5))
        .help(episode.title)    // the row cuts a long title short; the pointer reads it whole
        .accessibilityLabel("Resume podcast: \(episode.title)")
        .accessibilityHint("Or press R")
    }

    /// The show comes first, so what's cut short is the episode's title and not what the row is about.
    static func resumeDetail(show: String?, episode: String) -> String {
        guard let show, !show.isEmpty else { return episode }
        return "\(show) \u{00B7} \(episode)"
    }

    /// The chapter pill names the chapter playing; before the first one starts, it just says "Chapters".
    static func chapterMenuTitle(current: Chapter?) -> String {
        current?.title ?? "Chapters"
    }

    private var chapterMenu: some View {
        Menu {
            ForEach(Array(nowPlaying.chapters.enumerated()), id: \.offset) { _, chapter in
                Button("\(TimeFormat.clock(chapter.start))  \(chapter.title)") { nowPlaying.jump(to: chapter.start) }
            }
        } label: {
            Text(Self.chapterMenuTitle(current: nowPlaying.currentChapter))
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .contentShape(Capsule())
                .glassEffect(.regular.interactive(), in: Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Chapters")
    }

    static func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(Color(nsColor: .labelColor))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .contentShape(Capsule())
                .glassEffect(.regular.interactive(), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    /// "1×", "1.2×", "1.5×", "2×".
    static func rateLabel(_ rate: Float) -> String {
        String(format: "%g\u{00D7}", Double(rate))
    }

    // MARK: Up Next

    @ViewBuilder private var upNext: some View {
        let queue = Array(library.upNext.prefix(3))
        if !queue.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("UP NEXT")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                ForEach(Array(queue.enumerated()), id: \.offset) { _, episode in
                    Button { nowPlaying.play(episode) } label: { row(episode) }
                        .buttonStyle(RowLightStyle(reach: 5))
                        .help(episode.title)    // a long title is cut short; the pointer reads it whole
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func row(_ episode: Episode) -> some View {
        HStack(spacing: 8) {
            ArtworkView(cache: artwork, url: episode.show?.artworkURL, seed: episode.show?.title ?? episode.title,
                        size: 24, cornerRadius: 6)
            Text(episode.title)
                .font(.system(size: 12))
                .lineLimit(1)
            Spacer(minLength: 4)
            if let duration = episode.duration {
                Text(TimeFormat.clock(duration))
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
    }

    // MARK: Footer

    /// What the empty panel says when macOS has refused sideB control of a music app.
    static func accessNote(declined: Set<MusicSourceID>) -> String? {
        let names = MusicSourceID.allCases.filter(declined.contains).map(\.shortName)
        guard !names.isEmpty else { return nil }
        return "sideB isn't allowed to control \(names.joined(separator: " and "))."
    }

    /// System Settings › Privacy & Security › Automation.
    static let automationSettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!

    /// What a podcast failure says under the controls; the Try Again under it plays, which reloads the episode.
    static func failureMessage(_ failure: String) -> String {
        switch failure {
        case "Offline": return "You're offline. sideB kept your place."
        case "Unavailable": return "This episode couldn't be played."
        default: return failure
        }
    }

    /// The empty panel: a first run, or nothing at all to play (after that, the last episode reopens paused).
    static let emptyTitle = "Nothing playing"
    static let emptyLine = "Play something in Music or Spotify and it shows up here. Or follow a podcast."
}

/// Why Music or Spotify doesn't show up, and where to change it.
private struct MusicAccessNote: View {
    @ObservedObject var remote: MusicRemote

    var body: some View {
        if let note = PanelView.accessNote(declined: remote.declined) {
            VStack(spacing: 6) {
                Text(note)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Automation Settings") { NSWorkspace.shared.open(PanelView.automationSettings) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium))
            }
        }
    }
}

/// A music command that failed says so, for a few seconds, and VoiceOver hears it too.
struct CommandFailureNote: View {
    @ObservedObject var remote: MusicRemote
    /// Over artwork the note sits on smoked glass, where Quiet Ink would be too faint.
    var onArtwork = false

    var body: some View {
        if let failure = remote.commandFailure {
            Text(failure)
                .font(.system(size: 11))
                .foregroundStyle(onArtwork ? AnyShapeStyle(.white.opacity(0.9)) : AnyShapeStyle(.secondary))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}

/// Spotify refused because this sign-in predates a permission. The song still played, through its window.
struct SpotifySignInNote: View {
    @ObservedObject var account: SpotifyAccount
    var onArtwork = false

    var body: some View {
        if account.needsNewSignIn {
            VStack(spacing: 8) {
                Text(SpotifyAccount.newSignInNote)
                    .font(.system(size: 11))
                    .foregroundStyle(onArtwork ? AnyShapeStyle(.white.opacity(0.9)) : AnyShapeStyle(.secondary))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                PanelView.pill(account.isSigningIn ? SpotifyAccount.signingInTitle : "Sign In Again") {
                    guard let id = account.clientID ?? SpotifyClientIDPrompt.ask(current: nil) else { return }
                    Task { await account.signIn(clientID: id) }
                }
                .disabled(account.isSigningIn)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// The one-time caption that teaches scrolling over the line; it fades away after the first scroll.
private struct LessonCaption: View {
    @ObservedObject var lesson: ScrollLesson
    let kind: NowPlayingDisplay.Kind

    var body: some View {
        Group {
            if !lesson.learned {
                Text(ScrollLesson.caption(for: kind))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.4), value: lesson.learned)
    }
}

/// A small round glass button for the cover's corners.
struct CornerButton<Glyph: View>: View {
    let label: String
    let action: () -> Void
    @ViewBuilder let glyph: () -> Glyph

    var body: some View {
        Button(action: action) {
            glyph()
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(nsColor: .labelColor))
                .frame(width: 28, height: 28)
                .contentShape(Circle())
                .glassEffect(.regular.interactive(), in: Circle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

/// Show Mini Player while it's away, Hide Mini Player while it floats.
private struct PopOutCorner: View {
    @ObservedObject var placement: MiniPlacement
    let action: () -> Void

    var body: some View {
        CornerButton(label: MiniPlacement.title(isOut: placement.isPoppedOut), action: action) {
            PopOutArrow(back: placement.isPoppedOut)
        }
    }
}

/// Out (up and away) or back (down and in), drawn in code like the Library's spines.
struct PopOutGlyph: Shape {
    var back: Bool

    func path(in rect: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        var path = Path()
        path.move(to: p(0.15, 0.85))
        path.addLine(to: p(0.85, 0.15))
        if back {
            path.move(to: p(0.15, 0.4)); path.addLine(to: p(0.15, 0.85)); path.addLine(to: p(0.6, 0.85))
        } else {
            path.move(to: p(0.4, 0.15)); path.addLine(to: p(0.85, 0.15)); path.addLine(to: p(0.85, 0.6))
        }
        return path
    }
}

/// The show or hide glyph at the size and stroke of the corner buttons.
struct PopOutArrow: View {
    let back: Bool

    var body: some View {
        PopOutGlyph(back: back)
            .stroke(Color(nsColor: .labelColor), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            .frame(width: 10, height: 10)
    }
}

/// Three spines on a shelf, the last leaning.
struct LibraryGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let spine = w * 0.24, gap = w * 0.1
        var path = Path()
        path.addRoundedRect(in: CGRect(x: rect.minX, y: rect.minY, width: spine, height: h),
                            cornerSize: CGSize(width: 1, height: 1))
        path.addRoundedRect(in: CGRect(x: rect.minX + spine + gap, y: rect.minY, width: spine, height: h),
                            cornerSize: CGSize(width: 1, height: 1))
        let leaning = Path(roundedRect: CGRect(x: rect.minX + 2 * (spine + gap), y: rect.minY + h * 0.08,
                                               width: spine, height: h * 0.92),
                           cornerSize: CGSize(width: 1, height: 1))
            .applying(CGAffineTransform(translationX: -rect.minX - 2 * (spine + gap), y: -rect.maxY)
                .concatenating(CGAffineTransform(rotationAngle: -0.28))
                .concatenating(CGAffineTransform(translationX: rect.minX + 2 * (spine + gap) + spine * 0.6, y: rect.maxY)))
        path.addPath(leaning)
        return path
    }
}

/// The keys the panel answers while it's the key window. Keys held with Command, Option or Control
/// belong to the system, except ⌘L.
enum PanelKey: Equatable {
    case playPause, back, forward, up, down, turnCover, library, escape, resume

    /// `characters` is what the key types on the keyboard layout in use (`charactersIgnoringModifiers`): R and ⌘L
    /// are letters, so they go by it, wherever the layout puts them. The others are the same key on every layout.
    init?(keyCode: UInt16, characters: String? = nil, modifiers: NSEvent.ModifierFlags) {
        let held = modifiers.intersection([.command, .option, .control, .shift])
        func types(_ letter: String, qwertyKeyCode: UInt16) -> Bool {
            characters.map { $0.lowercased() == letter } ?? (keyCode == qwertyKeyCode)
        }
        if held == .command {
            guard types("l", qwertyKeyCode: 37) else { return nil }
            self = .library
            return
        }
        guard held.isEmpty else { return nil }
        if types("r", qwertyKeyCode: 15) {
            self = .resume
            return
        }
        switch keyCode {
        case 49: self = .playPause
        case 123: self = .back
        case 124: self = .forward
        case 126: self = .up
        case 125: self = .down
        case 36, 76: self = .turnCover              // Return, Enter
        case 53: self = .escape
        default: return nil
        }
    }
}

extension PanelKey {
    /// What a key does wherever it's pressed; only Escape differs between the panel and the mini player.
    @MainActor
    func perform(nowPlaying: NowPlaying, list: ListModel?, turnCover: () -> Void, library: () -> Void, escape: () -> Void) {
        switch self {
        case .playPause: nowPlaying.toggle()
        case .back: nowPlaying.back()
        case .forward: nowPlaying.forward()
        case .up, .down:
            // The rows on the back of the cover.
            if list?.showsList == true { list?.moveKey(by: self == .up ? -1 : 1) }
        case .turnCover:
            // On the back, Return plays the outlined row; with none outlined it turns the cover back.
            if list?.showsList == true, list?.playKeyRow() == true { return }
            if nowPlaying.display != nil { turnCover() }
        case .library: library()
        case .escape: escape()
        case .resume:
            // Only while the Resume row is showing: music interrupted a podcast.
            if nowPlaying.mode == .music, nowPlaying.pausedEpisode != nil { nowPlaying.resumePodcast() }
        }
    }
}

/// The keys and the scroll gestures, listed from the menu bar menu's Keyboard Shortcuts, so they can be found without
/// the README or the one-time caption.
enum KeyboardShortcuts {
    static let text = """
        Space \u{2014} play or pause
        \u{2190} \u{2192} \u{2014} back and forward (a song, or 15 and 30 seconds)
        Return \u{2014} turn the cover over; on its back, play the outlined row
        \u{2191} \u{2193} \u{2014} move through the list on the back
        R \u{2014} resume the podcast music interrupted
        \u{2318}L \u{2014} open the Library
        Esc \u{2014} turn the cover back, then close the panel

        They work while the panel is open, and in the mini player once you've turned its cover.

        Gestures
        Scroll over the line \u{2014} move through the song or episode
        \u{2325} + scroll \u{2014} set the volume
        Both work over the strip in the menu bar too, without opening anything.
        """

    @MainActor
    static func show() {
        let alert = NSAlert()
        alert.messageText = "Keyboard Shortcuts"
        alert.informativeText = text
        NSApp.forceActivate()
        alert.runModal()
    }
}

/// A borderless panel that can take key status (for its keys) without activating the app, and keeps
/// its top edge in place when its content grows or shrinks.
private final class PanelWindow: NSPanel {
    var anchoredTop: CGFloat?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        var frame = frameRect
        if let top = anchoredTop { frame.origin.y = top - frame.height }
        super.setFrame(frame, display: flag)
    }
}

/// Owns the panel: shows it under the status button, closes it on an outside click or Escape, and
/// answers its keys: Space plays or pauses, ← and → go back and forward, Return turns the cover, ⌘L opens
/// the Library. On the back of the cover, ↑ and ↓ move through the rows and Return plays one.
@MainActor
final class PanelController {
    /// Posted when the panel closes, so the line drops its scroll monitor even with the pointer still over it.
    static let didClose = Notification.Name("PanelController.didClose")
    /// Posted when the panel shows, so the line can take scrolls from a pointer already over it.
    static let didShow = Notification.Name("PanelController.didShow")

    /// How far below the menu bar icon the panel hangs.
    static let gapBelowIcon: CGFloat = 6
    /// Clear room round the glass inside the window, so the glass's own shadow fades out instead of being cut
    /// off square at the window's edges. The top only goes up to the icon, so the icon stays clickable.
    static let shadowMargin = NSEdgeInsets(top: gapBelowIcon, left: 24, bottom: 28, right: 24)

    private let panel: PanelWindow
    private var outsideClickMonitor: Any?
    private var ownWindowClickMonitor: Any?
    /// The status bar window the panel hangs from: its clicks toggle through the button instead.
    private weak var anchorWindow: NSWindow?
    private var keyMonitor: Any?
    private let nowPlaying: NowPlaying
    private let onLibrary: () -> Void
    private let onCover: (() -> Void)?
    private let list: ListModel?

    var isShown: Bool { panel.isVisible }

    init(nowPlaying: NowPlaying, library: LibraryStore, artwork: ArtworkCache, onLibrary: @escaping () -> Void,
         onPopOut: (() -> Void)? = nil, placement: MiniPlacement? = nil, onCover: (() -> Void)? = nil,
         list: ListModel? = nil, lesson: ScrollLesson? = nil) {
        self.nowPlaying = nowPlaying
        self.onLibrary = onLibrary
        self.onCover = onCover
        self.list = list
        panel = PanelWindow(contentRect: NSRect(x: 0, y: 0, width: PanelView.width, height: 400),
                                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // The glass carries its own depth; a window shadow is drawn around the square frame, past the corners.
        panel.hasShadow = false
        // White ink on glass: keep the dark look in Light mode too, where the label colour would turn black.
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        let root = PanelView(nowPlaying: nowPlaying, library: library, artwork: artwork, onLibrary: onLibrary,
                                 onPopOut: onPopOut, placement: placement, onCover: onCover, list: list,
                                 lesson: lesson)
        let m = Self.shadowMargin
        let hosting = NSHostingView(rootView: root.padding(EdgeInsets(top: m.top, leading: m.left,
                                                                       bottom: m.bottom, trailing: m.right)))
        panel.contentView = hosting
    }

    func toggle(below button: NSStatusBarButton) {
        if isShown { close() } else { show(below: button) }
    }

    /// Centres the panel under the button, kept inside the screen's visible frame.
    func show(below button: NSStatusBarButton) {
        guard let buttonWindow = button.window else { return }
        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let screen = buttonWindow.screen ?? NSScreen.main
        let size = panel.contentView?.fittingSize ?? panel.frame.size
        let visible = screen?.visibleFrame ?? .zero

        // The window includes the shadow margin; the glass inside it keeps its place under the icon.
        let m = Self.shadowMargin
        var x = buttonFrame.midX - size.width / 2
        x = min(max(x, visible.minX + 8 - m.left), visible.maxX - size.width - 8 + m.right)
        let top = min(buttonFrame.minY - Self.gapBelowIcon + m.top, visible.maxY + m.top)

        anchorWindow = buttonWindow
        panel.anchoredTop = top
        panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        panel.makeKeyAndOrderFront(nil)
        installMonitors()
        NotificationCenter.default.post(name: Self.didShow, object: self)
    }

    /// The panel's window, for windows that attach below it (the list).
    var window: NSWindow { panel }

    /// Asked first when Escape is pressed in the panel; returns true if it handled it.
    var escapeHandler: (() -> Bool)?

    func close() {
        removeMonitors()
        // Tell the list first: AppKit hides child windows with the panel, and the list must detach while
        // it can still see itself, or it would come back with the panel next time.
        NotificationCenter.default.post(name: Self.didClose, object: self)
        panel.orderOut(nil)
    }

    isolated deinit {
        removeMonitors()
    }

    private func installMonitors() {
        removeMonitors()
        // Clicks in other apps close the panel. Clicks on the strip toggle through its button instead.
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            let location = NSEvent.mouseLocation
            MainActor.assumeIsolated {
                guard let self, PanelClickPolicy.outsideClickClosesPanel(at: location, strip: self.anchorWindow?.frame)
                else { return }
                self.close()
            }
        }
        // A local monitor catches clicks in sideB's other windows, such as the Library.
        ownWindowClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            let window = event.window
            MainActor.assumeIsolated {
                guard let self, PanelClickPolicy.closesPanel(clickWindow: window, panel: self.panel,
                                                             anchor: self.anchorWindow,
                                                             children: self.panel.childWindows ?? []) else { return }
                self.close()
            }
            return event
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let key = PanelKey(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                     modifiers: event.modifierFlags) else { return event }
            let window = event.window
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let self, window === self.panel else { return false }
                self.press(key)
                return true
            }
            return handled ? nil : event
        }
    }

    private func press(_ key: PanelKey) {
        key.perform(nowPlaying: nowPlaying, list: list, turnCover: { [onCover] in onCover?() }, library: onLibrary) { [weak self] in
            // The back of the cover turns over first; the panel stays.
            if self?.escapeHandler?() == true { return }
            self?.close()
        }
    }

    private func removeMonitors() {
        if let outsideClickMonitor { NSEvent.removeMonitor(outsideClickMonitor) }
        if let ownWindowClickMonitor { NSEvent.removeMonitor(ownWindowClickMonitor) }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        outsideClickMonitor = nil
        ownWindowClickMonitor = nil
        keyMonitor = nil
    }
}

/// The big cover: gives a little under the pointer and when pressed; clicking it opens the list window.
struct CoverButton: View {
    static let size: CGFloat = 240

    @ObservedObject var artwork: ArtworkCache
    let display: NowPlayingDisplay
    let image: NSImage?
    /// Whose cover this is; a new one develops in over the old. Nil keeps whatever is up.
    let identity: String?
    let hint: String
    let spokenHint: String
    let action: (() -> Void)?
    /// Draws the hint pill on the corner; the mini player shows only the cover at rest.
    let showsHint: Bool
    /// How strongly the hint shows: the panel quiets it at rest.
    let hintOpacity: Double
    @State private var hovering = false
    @State private var shownIdentity: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(artwork: ArtworkCache, display: NowPlayingDisplay, image: NSImage?, identity: String?, hint: String,
         spokenHint: String, action: (() -> Void)?, showsHint: Bool = true, hintOpacity: Double = 1) {
        self.artwork = artwork
        self.display = display
        self.image = image
        self.identity = identity
        self.hint = hint
        self.spokenHint = spokenHint
        self.action = action
        self.showsHint = showsHint
        self.hintOpacity = hintOpacity
    }

    /// A cover coming into focus behind glass.
    static let develop = Animation.spring(response: 0.45, dampingFraction: 0.9)

    /// Changes when the picture does: another song or episode, or its artwork arriving from the cache.
    private var pictureKey: String {
        let hasArtwork = image != nil || artwork.image(for: display.artworkURL) != nil
        return (shownIdentity ?? display.artworkSeed) + (hasArtwork ? "" : "~")
    }
    /// Resets itself if the press is interrupted (the panel closes mid-press).
    @GestureState private var pressed = false

    var body: some View {
        ZStack {
            ArtworkView(cache: artwork, url: display.artworkURL, seed: display.artworkSeed,
                        size: Self.size, cornerRadius: PanelView.coverCornerRadius, image: image)
                .id(pictureKey)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .modifier(active: Developing(amount: 0), identity: Developing(amount: 1)),
                    removal: .opacity))
        }
        .animation(Self.develop, value: pictureKey)
        .onAppear { shownIdentity = identity }
        .onChange(of: identity) { _, new in if let new { shownIdentity = new } }
            .shadow(color: .black.opacity(0.35), radius: 15, y: 10)
            .overlay(alignment: .bottomTrailing) {
                if action != nil, showsHint {
                    TurnHint(word: hint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .glassEffect(.regular, in: Capsule())
                        .padding(10)
                        .opacity(hintOpacity)
                        .animation(.easeOut(duration: 0.15), value: hintOpacity)
                }
            }
            .scaleEffect(pressed ? 0.97 : (hovering ? 1.015 : 1))
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: hovering)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pressed)
            .onHover { hovering = $0 }
            .gesture(DragGesture(minimumDistance: 0)
                .updating($pressed) { _, state, _ in state = true }
                .onEnded { value in
                    let inside = CGRect(x: 0, y: 0, width: Self.size, height: Self.size).contains(value.location)
                    if inside { action?() }
                })
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Cover, \(display.title)")
            .accessibilityHint(spokenHint)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action?() }
    }
}

/// Where a song plays, after the artist: a small coloured dot and the source's name, so it never rests on
/// colour alone. The artist gives way first when the line is short of room.
struct SourceMark: View {
    let source: MusicSourceID
    var size: CGFloat = PanelView.subtitleSize

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color(red: Double(source.markHex >> 16 & 0xFF) / 255, green: Double(source.markHex >> 8 & 0xFF) / 255,
                            blue: Double(source.markHex & 0xFF) / 255))
                .frame(width: 6, height: 6)
            Text(source.shortName)
                .font(.system(size: size))
                .foregroundStyle(.secondary)
        }
        .fixedSize()
        .layoutPriority(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(source.displayName)
    }
}

/// The develop-in: from slightly small, soft and clear to full size, sharp and solid.
private struct Developing: ViewModifier {
    let amount: Double

    func body(content: Content) -> some View {
        content
            .blur(radius: 12 * (1 - amount))
            .scaleEffect(0.96 + 0.04 * amount)
            .opacity(amount)
    }
}

/// How the cover turns over.
private let coverTurn = Animation.spring(response: 0.5, dampingFraction: 0.86)

/// The cover turns over to show its list: a 3D flip about the vertical axis. With Reduce Motion it crossfades.
/// VoiceOver follows the turn: it reads only the side that faces you and moves to it once the turn ends.
struct CoverFlip<Front: View>: View {
    @ObservedObject var list: ListModel
    let nowPlaying: NowPlaying
    /// The back's colour, from the cover; nil keeps it smoked glass.
    let tint: NSColor?
    let turnBack: (() -> Void)?
    @ViewBuilder let front: Front
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var spoken: CoverSide?

    init(list: ListModel, nowPlaying: NowPlaying, tint: NSColor?, turnBack: (() -> Void)?,
         @ViewBuilder front: () -> Front) {
        self.list = list
        self.nowPlaying = nowPlaying
        self.tint = tint
        self.turnBack = turnBack
        self.front = front()
    }

    var body: some View {
        let angle: Double = list.showsList ? 180 : 0
        ZStack {
            front
                .modifier(FlipFace(angle: angle, isBack: false, reduceMotion: reduceMotion))
                .accessibilityElement(children: .contain)
                .accessibilityFocused($spoken, equals: .front)
            CoverBack(list: list, nowPlaying: nowPlaying, tint: tint, turnBack: turnBack)
                .modifier(FlipFace(angle: angle, isBack: true, reduceMotion: reduceMotion))
                .accessibilityElement(children: .contain)
                .accessibilityLabel(list.showsList ? list.content.spokenTitle : "")
                .accessibilityFocused($spoken, equals: .back)
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : coverTurn, value: list.showsList)
        .onChange(of: list.showsList) { _, showsList in
            // After the turn, once the side VoiceOver should read is in the tree.
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.2 : 0.6)) { spoken = showsList ? .back : .front }
        }
    }
}

private enum CoverSide: Hashable { case front, back }

/// Which side of the turning cover faces you: the front up to half-way, the back after.
enum CoverFace {
    static func isFacing(angle: Double, isBack: Bool) -> Bool {
        isBack ? angle > 90 : angle <= 90
    }
}

/// One face of the turning cover: each shows only while it faces the viewer, so the back appears at the
/// half-way point, already the right way round. The side facing away is hidden from VoiceOver too.
private struct FlipFace: ViewModifier, Animatable {
    var angle: Double
    let isBack: Bool
    let reduceMotion: Bool

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let facing = CoverFace.isFacing(angle: angle, isBack: isBack)
        if reduceMotion {
            content
                .opacity(isBack ? angle / 180 : 1 - angle / 180)
                .allowsHitTesting(facing)
                .accessibilityHidden(!facing)
        } else {
            content
                .rotation3DEffect(.degrees(isBack ? angle - 180 : angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .opacity(facing ? 1 : 0)
                .allowsHitTesting(facing)
                .accessibilityHidden(!facing)
        }
    }
}

/// The back of the cover: the album, playlist or episodes, on the cover's own colour, with a pill to turn back.
private struct CoverBack: View {
    @ObservedObject var list: ListModel
    let nowPlaying: NowPlaying
    let tint: NSColor?
    let turnBack: (() -> Void)?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PanelView.coverCornerRadius, style: .continuous)
        ZStack(alignment: .bottomTrailing) {
            ListBody(model: list, nowPlaying: nowPlaying)
                .frame(width: 240, height: 240, alignment: .top)
            Button { turnBack?() } label: {
                TurnHint(word: "Cover", mirrored: true)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .glassEffect(.regular.interactive(), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(10)
            .accessibilityLabel("Show the cover")
        }
        .frame(width: 240, height: 240)
        .background(tint.map { Color(nsColor: $0).opacity(0.85) } ?? Color.black.opacity(0.22), in: shape)
        .animation(.easeInOut(duration: 0.3), value: tint)
        .overlay(shape.strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
        .clipShape(shape)
        .shadow(color: .black.opacity(0.25), radius: 12, y: 8)
        .frame(maxWidth: .infinity)
    }
}
