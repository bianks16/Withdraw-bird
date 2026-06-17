//
//  Models.swift
//  WithdrawBird
//
//  All Codable domain models + enums. Local-only, no auth.
//

import Foundation

// MARK: - Enums

enum FlockPurpose: String, Codable, CaseIterable, Identifiable {
    case layers, broilers, breeders, mixed
    var id: String { rawValue }
    var label: String {
        switch self {
        case .layers: return "Layers"
        case .broilers: return "Broilers"
        case .breeders: return "Breeders"
        case .mixed: return "Mixed"
        }
    }
    var subtitle: String {
        switch self {
        case .layers: return "Eggs — egg withdrawal matters most"
        case .broilers: return "Meat — meat withdrawal matters most"
        case .breeders: return "Hatching — both egg & meat"
        case .mixed: return "Both eggs and meat tracked"
        }
    }
    var icon: String {
        switch self {
        case .layers: return "oval.portrait.fill"
        case .broilers: return "fork.knife"
        case .breeders: return "bird.fill"
        case .mixed: return "square.grid.2x2.fill"
        }
    }
    /// Which product types this purpose produces / cares about.
    var products: [ProductType] {
        switch self {
        case .layers: return [.egg]
        case .broilers: return [.meat]
        case .breeders, .mixed: return [.egg, .meat]
        }
    }
}

enum TrackLevel: String, Codable, CaseIterable, Identifiable {
    case flock, group, bird
    var id: String { rawValue }
    var label: String {
        switch self {
        case .flock: return "Per flock"
        case .group: return "Per group"
        case .bird: return "Per bird"
        }
    }
    var icon: String {
        switch self {
        case .flock: return "square.stack.3d.up.fill"
        case .group: return "rectangle.3.group.fill"
        case .bird: return "bird.fill"
        }
    }
    var detail: String {
        switch self {
        case .flock: return "Treat the whole flock at once"
        case .group: return "Track separate pens or groups"
        case .bird: return "Individual bird records"
        }
    }
}

enum ProductType: String, Codable, CaseIterable, Identifiable {
    case egg, meat
    var id: String { rawValue }
    var label: String { self == .egg ? "Egg" : "Meat" }
    var icon: String { self == .egg ? "oval.portrait.fill" : "fork.knife" }
}

enum DoseRoute: String, Codable, CaseIterable, Identifiable {
    case water, feed, injection, topical
    var id: String { rawValue }
    var label: String {
        switch self {
        case .water: return "In water"
        case .feed: return "In feed"
        case .injection: return "Injection"
        case .topical: return "Topical"
        }
    }
    var icon: String {
        switch self {
        case .water: return "drop.fill"
        case .feed: return "leaf.fill"
        case .injection: return "syringe.fill"
        case .topical: return "hand.draw.fill"
        }
    }
}

enum VaccineStatus: String, Codable {
    case planned, done, skipped
    var label: String {
        switch self {
        case .planned: return "Planned"
        case .done: return "Done"
        case .skipped: return "Skipped"
        }
    }
}

enum HistoryKind: String, Codable {
    case vaccinated, treated, withdrawalStarted, cleared, holdAdded, holdReleased, flockAdded, diseaseLogged
    var label: String {
        switch self {
        case .vaccinated: return "Vaccinated"
        case .treated: return "Treated"
        case .withdrawalStarted: return "Withdrawal started"
        case .cleared: return "Cleared for sale"
        case .holdAdded: return "Product held"
        case .holdReleased: return "Hold released"
        case .flockAdded: return "Flock added"
        case .diseaseLogged: return "Disease note"
        }
    }
    var icon: String {
        switch self {
        case .vaccinated: return "cross.vial.fill"
        case .treated: return "pills.fill"
        case .withdrawalStarted: return "clock.badge.exclamationmark.fill"
        case .cleared: return "checkmark.seal.fill"
        case .holdAdded: return "lock.fill"
        case .holdReleased: return "lock.open.fill"
        case .flockAdded: return "bird.fill"
        case .diseaseLogged: return "stethoscope"
        }
    }
}

// MARK: - Flock

struct Flock: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var purpose: FlockPurpose
    var trackLevel: TrackLevel
    var birthDate: Date           // used to compute age in days
    var count: Int
    var notes: String = ""
    var createdAt = Date()

    var ageDays: Int {
        max(0, Calendar.current.dateComponents([.day], from: birthDate, to: Date()).day ?? 0)
    }
    var ageWeeks: Int { ageDays / 7 }
    var ageDescription: String {
        let w = ageWeeks
        let d = ageDays % 7
        if w == 0 { return "\(ageDays)d" }
        return d == 0 ? "\(w)w" : "\(w)w \(d)d"
    }
}

// MARK: - Drug

struct Drug: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var eggWithdrawalDays: Int? = nil    // nil → use default from settings
    var meatWithdrawalDays: Int? = nil
    var defaultDose: String = ""
    var defaultRoute: DoseRoute = .water
    var notes: String = ""
    var isSeed: Bool = false
}

// MARK: - Treatment

struct Treatment: Identifiable, Codable, Equatable {
    var id = UUID()
    var flockId: UUID
    var drugName: String
    var dose: String
    var route: DoseRoute
    var courseDays: Int            // duration of the course
    var startDate: Date
    // Withdrawal days snapshotted at save time (so later catalog edits don't rewrite history)
    var eggWithdrawalDays: Int
    var meatWithdrawalDays: Int
    var diseaseNoteId: UUID? = nil
    var notes: String = ""

    /// Last dose / end of course — withdrawal countdown begins here.
    var courseEndDate: Date {
        Calendar.current.date(byAdding: .day, value: max(1, courseDays) - 1, to: startDate) ?? startDate
    }
    var eggClearDate: Date {
        Calendar.current.date(byAdding: .day, value: eggWithdrawalDays, to: courseEndDate) ?? courseEndDate
    }
    var meatClearDate: Date {
        Calendar.current.date(byAdding: .day, value: meatWithdrawalDays, to: courseEndDate) ?? courseEndDate
    }

    func clearDate(for product: ProductType) -> Date {
        product == .egg ? eggClearDate : meatClearDate
    }
}

// MARK: - Vaccination

struct VaccinationRecord: Identifiable, Codable, Equatable {
    var id = UUID()
    var flockId: UUID
    var vaccineName: String
    var recommendedAgeDays: Int
    var dueDate: Date
    var status: VaccineStatus = .planned
    var doneDate: Date? = nil
    var repeatDays: Int? = nil          // booster interval, if any
    var notes: String = ""
}

/// A vaccine template used to seed schedules.
struct VaccineTemplate: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var ageDays: Int
    var repeatDays: Int? = nil
    var enabled: Bool = true
}

// MARK: - Disease note

struct DiseaseNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var flockId: UUID
    var symptoms: String
    var diagnosis: String
    var isolated: Bool
    var date: Date = Date()
    var linkedTreatmentIds: [UUID] = []
    var notes: String = ""
}

// MARK: - Product hold

struct ProductHold: Identifiable, Codable, Equatable {
    var id = UUID()
    var flockId: UUID
    var product: ProductType
    var quantity: String          // free text e.g. "30 eggs"
    var holdStart: Date
    var releaseDate: Date
    var sourceTreatmentId: UUID? = nil
    var manuallyReleased: Bool = false

    var isReleased: Bool { manuallyReleased || Date() >= releaseDate }
}

// MARK: - Marker photo

struct MarkerPhoto: Identifiable, Codable, Equatable {
    var id = UUID()
    var flockId: UUID? = nil
    var fileName: String          // stored in Documents/photos
    var note: String = ""
    var date: Date = Date()
}

// MARK: - History

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: HistoryKind
    var title: String
    var detail: String
    var date: Date = Date()
    var flockId: UUID? = nil
}
