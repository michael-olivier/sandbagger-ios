import CoreLocation

enum CourseFilter: String, CaseIterable, Identifiable {
    case nearby = "Nearby", recent = "Recent", favorites = "Favorites"
    var id: Self { self }
}

/// Decides which courses to list and in what order.
enum CourseFinder {
    static func miles(to course: Course, from location: CLLocation) -> Double {
        location.distance(from: CLLocation(latitude: course.latitude, longitude: course.longitude)) / 1609.344
    }

    /// "2.1 mi" when close, "43 mi" when farther.
    static func distanceLabel(_ miles: Double) -> String {
        miles < 9.95 ? String(format: "%.1f mi", miles) : "\(Int(miles.rounded())) mi"
    }

    /// Closest first, or by name when the location is unknown.
    static func sorted(_ courses: [Course], from location: CLLocation?) -> [Course] {
        guard let location else { return courses.sorted { $0.name < $1.name } }
        return courses.sorted { miles(to: $0, from: location) < miles(to: $1, from: location) }
    }

    /// Searching looks through every course, whichever list was showing.
    static func search(_ query: String, in courses: [Course], from location: CLLocation?) -> [Course] {
        sorted(courses.filter {
            $0.name.localizedStandardContains(query) || "\($0.city), \($0.state)".localizedStandardContains(query)
        }, from: location)
    }
}

/// Asks for the location once each time the course list opens. It is used on this phone only.
@MainActor @Observable
final class LocationFinder: NSObject, CLLocationManagerDelegate {
    private(set) var location: CLLocation?
    private(set) var isDenied = false
    private(set) var isLocating = false
    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        manager.delegate = self
    }

    func locate() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isDenied = false
            isLocating = location == nil
            manager.requestLocation()
        default:
            isDenied = true
            isLocating = false
        }
    }

    // The manager is created on the main thread, so it calls back there too.
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            if self.manager.authorizationStatus != .notDetermined { locate() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        MainActor.assumeIsolated {
            location = locations.last
            isLocating = false
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated { isLocating = false }
    }
}
