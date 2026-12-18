import Foundation
import PointerPopCore

/// How easily a shake triggers the effect. Maps to a `ShakeConfig` preset.
enum Sensitivity: String, CaseIterable {
    case low, medium, high

    var title: String { rawValue.capitalized }

    var shakeConfig: ShakeConfig {
        switch self {
        case .low: return .low
        case .medium: return .medium
        case .high: return .high
        }
    }
}

/// How big the cursor grows. The raw value is the zoom factor.
enum ZoomSize: Double, CaseIterable {
    case normal = 3
    case large = 5
    case huge = 8

    var title: String {
        switch self {
        case .normal: return "Normal (3×)"
        case .large: return "Large (5×)"
        case .huge: return "Huge (8×)"
        }
    }
}

/// User preferences, saved in UserDefaults.
final class Settings {
    static let shared = Settings()
    private let defaults = UserDefaults.standard

    var isEnabled: Bool {
        get { defaults.object(forKey: "enabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "enabled") }
    }

    var sensitivity: Sensitivity {
        get { Sensitivity(rawValue: defaults.string(forKey: "sensitivity") ?? "") ?? .medium }
        set { defaults.set(newValue.rawValue, forKey: "sensitivity") }
    }

    var zoomSize: ZoomSize {
        get { ZoomSize(rawValue: defaults.double(forKey: "zoomSize")) ?? .large }
        set { defaults.set(newValue.rawValue, forKey: "zoomSize") }
    }
}
