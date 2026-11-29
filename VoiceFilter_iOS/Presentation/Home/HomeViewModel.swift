import Foundation
import Combine

public final class HomeViewModel: ObservableObject {
    @Published public var selectedSubject: Subject = .colors
    @Published public var subjectForModeDialog: Subject? = nil

    public init() {}

    public func feedItems(for subject: Subject) -> [FeedVideoItem] {
        switch subject {
        case .colors:
            return [
                FeedVideoItem(id: "col_01", subjectKey: subject.key, title: "Brown", learnersCount: 19740, level: .basic, durationText: "00:02", targetWord: "Brown", phonetic: "/braʊn/", wordId: "colors_b_008", gameMode: .voiceRunner),
                FeedVideoItem(id: "col_02", subjectKey: subject.key, title: "Turquoise", learnersCount: 33224, level: .advanced, durationText: "00:02", targetWord: "Turquoise", phonetic: "/ˈtɜːr.kɔɪz/", wordId: "colors_e_031", gameMode: .voiceRunner),
                FeedVideoItem(id: "col_03", subjectKey: subject.key, title: "Green", learnersCount: 15516, level: .basic, durationText: "00:01", targetWord: "Green", phonetic: "/ɡriːn/", wordId: "colors_b_003", gameMode: .voiceRunner),
                FeedVideoItem(id: "col_04", subjectKey: subject.key, title: "Chartreuse", learnersCount: 24110, level: .advanced, durationText: "00:01", targetWord: "Chartreuse", phonetic: "/ʃɑːrˈtruːz/", wordId: "colors_e_040", gameMode: .voiceRunner)
            ]
        case .carBrands:
            return [
                FeedVideoItem(id: "car_01", subjectKey: subject.key, title: "Ford", learnersCount: 15516, level: .basic, durationText: "00:01", targetWord: "Ford", phonetic: "/fɔːrd/", wordId: "car_brands_b_046", gameMode: .voiceRunner),
                FeedVideoItem(id: "car_02", subjectKey: subject.key, title: "Nissan", learnersCount: 8023, level: .basic, durationText: "00:01", targetWord: "Nissan", phonetic: "/ˈniːsɑːn/", wordId: "car_brands_b_052", gameMode: .voiceRunner),
                FeedVideoItem(id: "car_03", subjectKey: subject.key, title: "Honda", learnersCount: 12450, level: .basic, durationText: "00:02", targetWord: "Honda", phonetic: "/ˈhɒndə/", wordId: "car_brands_b_047", gameMode: .voiceRunner),
                FeedVideoItem(id: "car_04", subjectKey: subject.key, title: "Ferrari", learnersCount: 9340, level: .medium, durationText: "00:01", targetWord: "Ferrari", phonetic: "/fəˈrɑːri/", wordId: "car_brands_i_061", gameMode: .voiceRunner)
            ]
        case .weekdays:
            return [
                FeedVideoItem(id: "wk_01", subjectKey: subject.key, title: "Thursday", learnersCount: 24110, level: .basic, durationText: "00:01", targetWord: "Thursday", wordId: "weekdays_b_091", gameMode: .categoryRush),
                FeedVideoItem(id: "wk_02", subjectKey: subject.key, title: "Wednesday", learnersCount: 18230, level: .basic, durationText: "00:02", targetWord: "Wednesday", wordId: "weekdays_b_090", gameMode: .categoryRush),
                FeedVideoItem(id: "wk_03", subjectKey: subject.key, title: "Fortnight", learnersCount: 14200, level: .medium, durationText: "00:01", targetWord: "Fortnight", wordId: "weekdays_i_106", gameMode: .categoryRush)
            ]
        case .months:
            return [
                FeedVideoItem(id: "mo_01", subjectKey: subject.key, title: "February", learnersCount: 18230, level: .basic, durationText: "00:02", targetWord: "February", gameMode: .categoryRush),
                FeedVideoItem(id: "mo_02", subjectKey: subject.key, title: "October", learnersCount: 15400, level: .basic, durationText: "00:02", targetWord: "October", gameMode: .categoryRush)
            ]
        case .animals:
            return [
                FeedVideoItem(id: "an_01", subjectKey: subject.key, title: "Lion", learnersCount: 33224, level: .basic, durationText: "00:02", targetWord: "Lion", wordId: "animals_b_185", gameMode: .voiceRunner),
                FeedVideoItem(id: "an_02", subjectKey: subject.key, title: "Tiger", learnersCount: 21890, level: .basic, durationText: "00:02", targetWord: "Tiger", wordId: "animals_b_186", gameMode: .voiceRunner),
                FeedVideoItem(id: "an_03", subjectKey: subject.key, title: "Elephant", learnersCount: 18020, level: .basic, durationText: "00:02", targetWord: "Elephant", wordId: "animals_b_195", gameMode: .voiceRunner)
            ]
        case .vehicles:
            return [
                FeedVideoItem(id: "vh_01", subjectKey: subject.key, title: "Rocket", learnersCount: 21890, level: .basic, durationText: "00:02", targetWord: "Rocket", gameMode: .voiceRunner),
                FeedVideoItem(id: "vh_02", subjectKey: subject.key, title: "Subway", learnersCount: 17420, level: .medium, durationText: "00:02", targetWord: "Subway", gameMode: .voiceRunner)
            ]
        case .kitchen:
            return [
                FeedVideoItem(id: "kt_01", subjectKey: subject.key, title: "Spatula", learnersCount: 12450, level: .medium, durationText: "00:02", targetWord: "Spatula", gameMode: .voiceRunner),
                FeedVideoItem(id: "kt_02", subjectKey: subject.key, title: "Whisk", learnersCount: 10890, level: .basic, durationText: "00:01", targetWord: "Whisk", gameMode: .voiceRunner)
            ]
        case .countries:
            return [
                FeedVideoItem(id: "co_01", subjectKey: subject.key, title: "America", learnersCount: 32261, level: .medium, durationText: "00:01", targetWord: "America", wordId: "countries_i_331", gameMode: .categoryRush),
                FeedVideoItem(id: "co_02", subjectKey: subject.key, title: "Vietnam", learnersCount: 19800, level: .basic, durationText: "00:02", targetWord: "Vietnam", wordId: "countries_b_322", gameMode: .categoryRush)
            ]
        case .dailyWords:
            return [
                FeedVideoItem(id: "dw_01", subjectKey: subject.key, title: "Morning", learnersCount: 41200, level: .basic, durationText: "00:02", targetWord: "Morning", gameMode: .voiceRunner),
                FeedVideoItem(id: "dw_02", subjectKey: subject.key, title: "Schedule", learnersCount: 28700, level: .advanced, durationText: "00:02", targetWord: "Schedule", gameMode: .voiceRunner)
            ]
        case .travelFood:
            return [
                FeedVideoItem(id: "tf_01", subjectKey: subject.key, title: "Croissant", learnersCount: 38900, level: .advanced, durationText: "00:02", targetWord: "Croissant", gameMode: .voiceRunner),
                FeedVideoItem(id: "tf_02", subjectKey: subject.key, title: "Passport", learnersCount: 26500, level: .basic, durationText: "00:02", targetWord: "Passport", gameMode: .voiceRunner)
            ]
        case .entertainmentSports:
            return [
                FeedVideoItem(id: "es_01", subjectKey: subject.key, title: "Cinema", learnersCount: 29500, level: .basic, durationText: "00:02", targetWord: "Cinema", gameMode: .voiceRunner),
                FeedVideoItem(id: "es_02", subjectKey: subject.key, title: "Champion", learnersCount: 22400, level: .medium, durationText: "00:02", targetWord: "Champion", gameMode: .voiceRunner)
            ]
        case .slangBrainrot:
            return [
                FeedVideoItem(id: "sl_01", subjectKey: subject.key, title: "Rizz", learnersCount: 52300, level: .basic, durationText: "00:01", targetWord: "Rizz", gameMode: .voiceRunner),
                FeedVideoItem(id: "sl_02", subjectKey: subject.key, title: "Sigma", learnersCount: 46800, level: .medium, durationText: "00:02", targetWord: "Sigma", gameMode: .voiceRunner)
            ]
        }
    }
}
