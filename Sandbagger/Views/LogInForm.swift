import SwiftUI

/// The logo, and below it the form for logging in or signing up. Sits over the splash picture.
struct LogInForm: View {
    enum Stage { case hidden, logoOnly, logoMoving, open, closed }
    enum Mode { case logIn, signUp }

    let stage: Stage
    /// Returns what went wrong in plain words, or nil once the golfer is in.
    let onSubmit: (_ mode: Mode, _ username: String, _ password: String) -> String?

    /// Stops iOS covering the keyboard with "Use Strong Password?", which can't save anything until
    /// there are real accounts. Change to `.newPassword` then.
    private static let noSuggestions = UITextContentType.oneTimeCode

    private enum Field { case username, password, confirmation }

    @State private var mode = Mode.logIn
    @State private var username = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var problem: String?
    /// The room on the screen before the keyboard takes some.
    @State private var tallest = 0.0
    @FocusState private var field: Field?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isFilled: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty && !password.isEmpty
            && (mode == .logIn || !confirmation.isEmpty)
    }

    var body: some View {
        GeometryReader { screen in
            let fullHeight = max(tallest, screen.size.height)
            let isKeyboardUp = screen.size.height < fullHeight - 100
            ScrollView {
                VStack(spacing: 20) {
                    logo(isKeyboardUp: isKeyboardUp)
                    // Takes up its room while the logo moves, but stays unseen until the logo is in place.
                    if stage != .hidden && stage != .logoOnly {
                        form
                            .opacity(stage == .open ? 1 : 0)
                            .transition(.identity)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                // Sits above the ball, and moves up only when the keyboard needs the room.
                .frame(minHeight: min(screen.size.height, fullHeight * 0.7))
                .animation(.easeInOut(duration: 0.25), value: isKeyboardUp)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: screen.size.height, initial: true) { tallest = fullHeight }
        }
        .foregroundStyle(Color.brandCream)
        .allowsHitTesting(stage == .open)
    }

    /// Large on its own, then small above the form, and smaller still while the keyboard is up.
    private func logo(isKeyboardUp: Bool) -> some View {
        let height: Double = switch stage {
        case .hidden, .logoOnly: 256
        case .logoMoving, .open, .closed: isKeyboardUp ? 72 : 171 // 171 tall is 112 wide
        }
        return Image("SplashLogo")
            .resizable().scaledToFit()
            .frame(height: height)
            .scaleEffect(stage == .hidden && !reduceMotion ? 0.9 : 1)
            .opacity(stage == .hidden ? 0 : 1)
            .accessibilityLabel("Sandbagger")
            .accessibilityIdentifier("splashLogo")
    }

    private var form: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                TextField("Username", text: $username, prompt: prompt("Username"))
                    .accessibilityLabel("Username")
                    .submitLabel(.next)
                    .focused($field, equals: .username)
                    .onSubmit { field = .password }
                    .fieldRow()
                Divider().padding(.leading, 16)
                SecureField("Password", text: $password, prompt: prompt("Password"))
                    .accessibilityLabel("Password")
                    .textContentType(mode == .signUp ? Self.noSuggestions : nil)
                    .submitLabel(mode == .logIn ? .go : .next)
                    .focused($field, equals: .password)
                    .onSubmit { if mode == .logIn { submit() } else { field = .confirmation } }
                    .fieldRow()
                if mode == .signUp {
                    Divider().padding(.leading, 16)
                    SecureField("Confirm Password", text: $confirmation, prompt: prompt("Confirm Password"))
                        .accessibilityLabel("Confirm Password")
                        .textContentType(Self.noSuggestions)
                        .submitLabel(.go)
                        .focused($field, equals: .confirmation)
                        .onSubmit(submit)
                        .fieldRow()
                }
            }
            .background(.white, in: .rect(cornerRadius: 16))

            if let problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button(action: submit) {
                Text(mode == .logIn ? "Log In" : "Sign Up")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .foregroundStyle(isFilled ? Color.brandDark : Color.brandCream)
                    .background(Color.brandLime.opacity(isFilled ? 1 : 0.25), in: .rect(cornerRadius: 16))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!isFilled)

            Button(action: changeMode) {
                Text(mode == .logIn ? "New here? **Sign up**" : "Have an account? **Log in**")
                    .font(.body)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)

            if Features.demoProfiles {
                Text(mode == .logIn
                    ? "Demo: \(DemoLogin.usernames.formatted(.list(type: .or))). Password: \(DemoLogin.password)"
                    : "Demo: your account stays on this phone. Please don't use a real password.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }
        }
        .onChange(of: [username, password, confirmation]) { problem = nil }
    }

    /// Darker than the usual gray, so it can be read in the sun.
    private func prompt(_ text: String) -> Text { Text(text).foregroundStyle(Color.softText) }

    private func changeMode() {
        withAnimation(.easeInOut(duration: 0.25)) {
            mode = mode == .logIn ? .signUp : .logIn
            password = ""
            confirmation = ""
            problem = nil
        }
    }

    private func submit() {
        guard isFilled else { return }
        problem = mode == .signUp && password != confirmation
            ? "The two passwords don't match. Type them again."
            : onSubmit(mode, username.trimmingCharacters(in: .whitespaces), password)
        if let problem {
            AccessibilityNotification.Announcement(problem).post()
        } else {
            field = nil
        }
    }
}

private extension View {
    func fieldRow() -> some View {
        font(.title3)
            .foregroundStyle(Color.brandDark)
            .tint(Color.brandGreen)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(.horizontal, 16)
            .frame(minHeight: 60)
    }
}
