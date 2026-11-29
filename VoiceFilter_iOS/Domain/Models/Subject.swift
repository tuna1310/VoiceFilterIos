import Foundation

public enum Subject: String, CaseIterable, Identifiable, Codable, Hashable {
    case colors = "colors"
    case carBrands = "car_brands"
    case weekdays = "weekdays"
    case months = "months"
    case animals = "animals"
    case vehicles = "vehicles"
    case kitchen = "kitchen"
    case countries = "countries"
    case dailyWords = "daily_words"
    case travelFood = "travel_food"
    case entertainmentSports = "entertainment_sports"
    case slangBrainrot = "slang_brainrot"

    public var id: String { rawValue }
    public var key: String { rawValue }

    public var titleEn: String {
        switch self {
        case .colors: return "Colors"
        case .carBrands: return "Car Brands"
        case .weekdays: return "Weekdays"
        case .months: return "Months"
        case .animals: return "Animals"
        case .vehicles: return "Vehicles"
        case .kitchen: return "Kitchen Utensils"
        case .countries: return "Countries"
        case .dailyWords: return "Daily Words"
        case .travelFood: return "Travel & Food"
        case .entertainmentSports: return "Movies & Sports"
        case .slangBrainrot: return "Slang & Pop Culture"
        }
    }

    public var titleVi: String {
        switch self {
        case .colors: return "Màu sắc"
        case .carBrands: return "Hãng xe"
        case .weekdays: return "Ngày trong tuần"
        case .months: return "Tháng trong năm"
        case .animals: return "Động vật"
        case .vehicles: return "Phương tiện"
        case .kitchen: return "Dụng cụ bếp"
        case .countries: return "Quốc gia"
        case .dailyWords: return "Từ vựng hàng ngày"
        case .travelFood: return "Du lịch & Ẩm thực"
        case .entertainmentSports: return "Phim ảnh & Thể thao"
        case .slangBrainrot: return "Từ lóng & Xu hướng"
        }
    }

    public var emoji: String {
        switch self {
        case .colors: return "🎨"
        case .carBrands: return "🚗"
        case .weekdays: return "📅"
        case .months: return "🗓️"
        case .animals: return "🐼"
        case .vehicles: return "🚙"
        case .kitchen: return "🍳"
        case .countries: return "🌍"
        case .dailyWords: return "☕"
        case .travelFood: return "✈️"
        case .entertainmentSports: return "🎬"
        case .slangBrainrot: return "🔥"
        }
    }

    public var sfSymbolName: String {
        switch self {
        case .colors: return "paintpalette.fill"
        case .carBrands: return "car.fill"
        case .weekdays: return "calendar"
        case .months: return "calendar.badge.clock"
        case .animals: return "pawprint.fill"
        case .vehicles: return "bus.fill"
        case .kitchen: return "fork.knife"
        case .countries: return "globe.americas.fill"
        case .dailyWords: return "textformat.abc"
        case .travelFood: return "airplane"
        case .entertainmentSports: return "film.fill"
        case .slangBrainrot: return "flame.fill"
        }
    }

    public var learnersCount: Int {
        switch self {
        case .colors: return 19740
        case .carBrands: return 15516
        case .weekdays: return 24110
        case .months: return 18230
        case .animals: return 33224
        case .vehicles: return 21890
        case .kitchen: return 12450
        case .countries: return 32261
        case .dailyWords: return 41200
        case .travelFood: return 38900
        case .entertainmentSports: return 29500
        case .slangBrainrot: return 52300
        }
    }

    public var defaultGameMode: GameModeType {
        switch self {
        case .weekdays, .months, .countries: return .categoryRush
        default: return .voiceRunner
        }
    }

    public var cardHex: UInt32 {
        switch self {
        case .colors: return 0x2F80ED
        case .carBrands: return 0xFF7043
        case .weekdays: return 0x29B6F6
        case .months: return 0xAB47BC
        case .animals: return 0x4CAF50
        case .vehicles: return 0x7E57C2
        case .kitchen: return 0xFFA726
        case .countries: return 0x26A69A
        case .dailyWords: return 0x00ACC1
        case .travelFood: return 0xFF7043
        case .entertainmentSports: return 0x8E24AA
        case .slangBrainrot: return 0xFF1744
        }
    }

    public var pastelBgHex: UInt32 {
        switch self {
        case .colors: return 0xE8F4FD
        case .carBrands: return 0xFDEEE8
        case .weekdays: return 0xE3F7FD
        case .months: return 0xF6E8FD
        case .animals: return 0xEAF8EC
        case .vehicles: return 0xEFE8FD
        case .kitchen: return 0xFDF3E8
        case .countries: return 0xE8FDF7
        case .dailyWords: return 0xE0F7FA
        case .travelFood: return 0xFBE9E7
        case .entertainmentSports: return 0xF3E5F5
        case .slangBrainrot: return 0xFFEBEE
        }
    }

    public static func fromKey(_ key: String) -> Subject {
        Subject(rawValue: key.lowercased()) ?? .colors
    }
}
