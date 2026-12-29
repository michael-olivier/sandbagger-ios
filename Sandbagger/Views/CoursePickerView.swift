import SwiftUI

/// The drawer that slides up from Play to choose where the round is being played.
struct CoursePickerView: View {
    let onSelect: (Course) -> Void

    @Environment(LeagueStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var finder = LocationFinder()
    @State private var filter = CourseFilter.nearby
    @State private var search = ""

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var courses: [Course] {
        if !query.isEmpty { return CourseFinder.search(query, in: SampleData.courses, from: finder.location) }
        return switch filter {
        case .nearby: CourseFinder.sorted(SampleData.courses, from: finder.location)
        case .recent: store.recentCourses
        case .favorites:
            CourseFinder.sorted(
                SampleData.courses.filter { store.favoriteCourses.contains($0.name) }, from: finder.location)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                header
                searchBar
                if query.isEmpty { filterMenu } else { Text("Results").font(.heading3) }
            }
            .padding([.horizontal, .top], 16)
            .padding(.bottom, 8)
            .foregroundStyle(Color.brandDark)

            Page {
                if finder.isDenied { locationOff }
                if finder.isLocating {
                    ProgressView("Finding courses near you").font(.body2).frame(maxWidth: .infinity)
                }
                ForEach(courses, id: \.name) { row($0) }
                if courses.isEmpty { Text(emptyMessage).font(.body1) }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Color.pageBackground)
        .presentationDragIndicator(.visible)
        .onAppear { finder.locate() }
        .onChange(of: scenePhase) { if scenePhase == .active { finder.locate() } }
    }

    private var header: some View {
        HStack {
            Text("Select Course").font(.heading2).accessibilityAddTraits(.isHeader)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.body1Bold)
                    .frame(width: 52, height: 52)
                    .background(.white, in: .circle)
                    .overlay { Circle().stroke(Color.outline) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .padding(.top, 8)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").font(.body1Bold).accessibilityHidden(true)
            TextField("Search for a course...", text: $search,
                      prompt: Text("Search for a course...").foregroundStyle(.softText))
                .font(.body1)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !search.isEmpty {
                Button { search = "" } label: {
                    Image(systemName: "xmark.circle.fill").font(.body1).frame(width: 44, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .card()
    }

    private var filterMenu: some View {
        Menu {
            Picker("Show", selection: $filter) {
                ForEach(CourseFilter.allCases) { Text($0.rawValue).tag($0) }
            }
        } label: {
            HStack(spacing: 8) {
                Text(filter.rawValue).font(.heading3)
                Image(systemName: "chevron.down").font(.body2Bold)
            }
            .frame(minHeight: 48)
            .contentShape(.rect)
        }
        .foregroundStyle(Color.brandGreen)
        .accessibilityLabel("Show \(filter.rawValue) courses")
    }

    private var locationOff: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Turn on location to see the closest courses first.").font(.body1)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(BigButtonStyle(isPrimary: false))
        }
        .card()
    }

    private var emptyMessage: String {
        if !query.isEmpty { return "No courses match \u{201C}\(query)\u{201D}." }
        return filter == .recent
            ? "Courses you play will show up here."
            : "Tap the star next to a course to save it here."
    }

    private func row(_ course: Course) -> some View {
        let distance = finder.location.map { CourseFinder.distanceLabel(CourseFinder.miles(to: course, from: $0)) }
        let place = "\(course.city), \(course.state)"
        let isFavorite = store.favoriteCourses.contains(course.name)
        return HStack(spacing: 4) {
            Button { onSelect(course) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(course.name).font(.body1Bold)
                        Text(place).font(.body2).foregroundStyle(.softText)
                        if let distance { Text(distance).font(.body2Bold) }
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(16)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel([course.name, place, distance].compactMap { $0 }.joined(separator: ", "))
            Button { store.toggleFavorite(course) } label: {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.heading3)
                    .foregroundStyle(Color.brandGreen)
                    .frame(width: 60, height: 60)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? "Remove \(course.name) from favorites" : "Add \(course.name) to favorites")
        }
        .cardSurface()
    }
}
