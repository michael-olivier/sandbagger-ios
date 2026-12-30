import SwiftUI

/// Shown once when the app opens: the logo, then log in or sign up below its name, the ball dropping in the cup, and a fade to the app.
/// It sits on top of the app. Home opens behind it once someone logs in.
struct SplashView: View {
    /// Logs in or signs up. Returns what went wrong, or nil once the golfer is in.
    let onSubmit: (_ mode: LogInForm.Mode, _ username: String, _ password: String) -> String?
    let onFinish: () -> Void

    private enum Phase { case start, logo, logoMoving, logIn, drop, fadeOut }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.start
    @State private var ballDrop: [UIImage] = []
    @State private var dropStart: Date?

    var body: some View {
        ZStack {
            // Starts as plain green to match the launch screen, then the picture fades in.
            Color("SplashBackground")
                .overlay(alignment: .bottom) {
                    // Pinned to the bottom so the ball and hole stay below the logo and log in form on every phone.
                    Image(decorative: "SplashPhoto")
                        .resizable()
                        .overlay { BallDrop(frames: ballDrop, start: dropStart) }
                        .scaledToFill()
                        .opacity(phase == .start ? 0 : 1)
                }
                .overlay {
                    // Solid dark green at the top, thinning to a 25% tint over the ball and hole.
                    LinearGradient(colors: [.brandDark, .brandDark.opacity(0.25)], startPoint: .top, endPoint: .bottom)
                        .opacity(phase == .start ? 0 : 1)
                }
                .clipped()
                .ignoresSafeArea()
            // Sits in the shaded area above the ball, where the lime lettering stands out.
            LogInForm(stage: stage) { mode, username, password in
                guard phase == .logIn else { return nil }
                let problem = onSubmit(mode, username, password)
                if problem == nil { Task { await finish() } }
                return problem
            }
        }
        // Fade as one picture. Otherwise the ball that already dropped shows through again.
        .compositingGroup()
        .opacity(phase == .fadeOut ? 0 : 1)
        .task { await open() }
        .task { if !reduceMotion { ballDrop = await BallDrop.load() } }
    }

    /// UI tests hold each step longer, because a busy Mac can miss a four-second splash.
    private static var holdScale: Double {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-slowSplash") ? 4 : 1
        #else
        1
        #endif
    }

    private var stage: LogInForm.Stage {
        switch phase {
        case .start: .hidden
        case .logo: .logoOnly
        case .logoMoving: .logoMoving
        case .logIn: .open
        case .drop, .fadeOut: .closed
        }
    }

    /// About two and a half seconds, then waits for the golfer to log in.
    private func open() async {
        do {
            try await show(.logo, fade: 0.5, hold: 1.2)
            // The icon shrinks away as the name slides up. Only then does the form fade in below it.
            try await show(.logoMoving, fade: 0.6, hold: 0.1)
            try await show(.logIn, fade: 0.4, hold: 0)
        } catch {
            // The view went away before the logo finished.
        }
    }

    private func finish() async {
        do {
            // The keyboard covers the ball, so it slides away with the form before the ball starts rolling.
            try await show(.drop, fade: 0.4, hold: 0)
            if !ballDrop.isEmpty {
                // Stays a moment after the ball is in, before fading to Home.
                dropStart = .now
                try await Task.sleep(for: .seconds(BallDrop.duration(of: ballDrop) + 1.5))
            }
            try await show(.fadeOut, fade: 0.5, hold: 0)
            onFinish()
        } catch {
            // The view went away before the splash finished.
        }
    }

    private func show(_ next: Phase, fade: Double, hold: Double) async throws {
        withAnimation(.easeInOut(duration: fade)) { phase = next }
        try await Task.sleep(for: .seconds(fade + hold * Self.holdScale))
    }
}

/// The ball rolling off the edge and into the cup. Each frame replaces only the part of the picture that moves.
private struct BallDrop: View {
    let frames: [UIImage]
    let start: Date?

    /// Where the frames sit in the full picture, in its own pixels.
    private static let picture = CGSize(width: 1320, height: 2868)
    private static let area = CGRect(x: 338, y: 2190, width: 864, height: 592)
    private static let framesPerSecond = 60.0

    static func duration(of frames: [UIImage]) -> Double { Double(frames.count) / framesPerSecond }

    var body: some View {
        if let start, !frames.isEmpty {
            GeometryReader { space in
                let x = space.size.width / Self.picture.width, y = space.size.height / Self.picture.height
                TimelineView(.animation) { now in
                    let frame = Int(now.date.timeIntervalSince(start) * Self.framesPerSecond)
                    Image(uiImage: frames[min(max(frame, 0), frames.count - 1)])
                        .resizable()
                        .frame(width: Self.area.width * x, height: Self.area.height * y)
                        .offset(x: Self.area.minX * x, y: Self.area.minY * y)
                }
            }
            .accessibilityHidden(true)
        }
    }

    /// Decodes every frame ahead of time so the drop plays smoothly.
    @concurrent static func load() async -> [UIImage] {
        var frames: [UIImage] = []
        while let url = Bundle.main.url(forResource: String(format: "ball-drop-%02d", frames.count), withExtension: "jpg"),
              let image = UIImage(contentsOfFile: url.path)?.preparingForDisplay() {
            frames.append(image)
        }
        return frames
    }
}
