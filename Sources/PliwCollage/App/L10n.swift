import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable {
    case th
    case en

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .th: return "ไทย"
        case .en: return "EN"
        }
    }
}

@MainActor
public final class L10n: ObservableObject {
    public static let shared = L10n()

    private static let storageKey = "com.local.pliw-collage.language"

    @Published public var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey),
           let lang = AppLanguage(rawValue: saved) {
            self.language = lang
        } else {
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            self.language = preferred.hasPrefix("th") ? .th : .en
        }
    }

    public func t(_ th: String, _ en: String) -> String {
        language == .th ? th : en
    }

    public static func t(_ th: String, _ en: String) -> String {
        shared.t(th, en)
    }
}
