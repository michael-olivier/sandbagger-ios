import SwiftUI

/// Switches between made-up golfers. For showing the prototype only.
struct DemoProfilesView: View {
    let onPick: (DemoProfile) -> Void
    let onStartOver: () -> Void
    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirming = false

    var body: some View {
        NavigationStack {
            Page {
                Text("See the app as a different golfer. Each one keeps their own scores.").font(.title3)
                ForEach(DemoProfile.demos) { row($0) }
                Button("Start \(store.me.firstName) Over") { isConfirming = true }
                    .buttonStyle(BigButtonStyle(isPrimary: false))
                    .padding(.top, 8)
            }
            .navigationTitle("Demo Profiles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() }.font(.headline) }
            }
            .alert("Start \(store.me.firstName) over?", isPresented: $isConfirming) {
                Button("Start Over", role: .destructive, action: onStartOver)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This erases the scores and league requests saved as \(store.me.firstName) on this phone. It cannot be undone.")
            }
        }
    }

    private func row(_ profile: DemoProfile) -> some View {
        let isCurrent = profile == store.profile
        return Button { onPick(profile) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.player(profile.playerID).name).font(.title3.bold())
                    Text(profile.summary).font(.body).foregroundStyle(.softText)
                }
                Spacer(minLength: 0)
                if isCurrent { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.brandGreen) }
            }
            .multilineTextAlignment(.leading)
            .padding(16)
            .cardSurface(isCurrent ? .brandHighlight : .white)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
