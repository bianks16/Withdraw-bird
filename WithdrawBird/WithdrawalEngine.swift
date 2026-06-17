//
//  WithdrawalEngine.swift
//  WithdrawBird
//
//  THE UNIQUE CORE. Turns a treatment into separate egg/meat
//  withdrawal countdowns and decides whether product may be sold.
//

import Foundation

enum SaleStatus {
    case clean          // green — safe to sell
    case onWithdrawal   // red — residue period running

    var isClean: Bool { self == .clean }
}

/// A single running (or finished) withdrawal countdown for one product type.
struct WithdrawalClock: Identifiable {
    let id: UUID
    let treatmentId: UUID
    let flockId: UUID
    let drugName: String
    let product: ProductType
    let courseEndDate: Date
    let clearDate: Date
    let totalDays: Int      // withdrawal length for progress ring

    var now: Date { Date() }

    /// Whole days left until the product clears (0 once cleared).
    var daysRemaining: Int {
        let days = Calendar.current.dateComponents([.day], from: startOfToday, to: clearDate).day ?? 0
        return max(0, days)
    }

    var isClear: Bool { Date() >= clearDate }

    /// 0…1 progress from course-end to clear-date (1 == fully cleared).
    var progress: Double {
        if isClear { return 1 }
        let total = clearDate.timeIntervalSince(courseEndDate)
        guard total > 0 else { return 1 }
        let done = Date().timeIntervalSince(courseEndDate)
        return min(1, max(0, done / total))
    }

    private var startOfToday: Date {
        Calendar.current.startOfDay(for: Date())
    }
}

enum WithdrawalEngine {

    /// Build both product clocks for a treatment.
    static func clocks(for t: Treatment) -> [WithdrawalClock] {
        ProductType.allCases.map { product in
            let days = product == .egg ? t.eggWithdrawalDays : t.meatWithdrawalDays
            return WithdrawalClock(
                id: UUID(),
                treatmentId: t.id,
                flockId: t.flockId,
                drugName: t.drugName,
                product: product,
                courseEndDate: t.courseEndDate,
                clearDate: t.clearDate(for: product),
                totalDays: days
            )
        }
    }

    /// All clocks that are still running (not yet cleared) for a flock.
    static func activeClocks(flockId: UUID, in treatments: [Treatment]) -> [WithdrawalClock] {
        treatments
            .filter { $0.flockId == flockId }
            .flatMap { clocks(for: $0) }
            .filter { !$0.isClear && $0.totalDays > 0 }
    }

    /// All running clocks across every flock.
    static func allActiveClocks(in treatments: [Treatment]) -> [WithdrawalClock] {
        treatments
            .flatMap { clocks(for: $0) }
            .filter { !$0.isClear && $0.totalDays > 0 }
    }

    /// Sale status for a specific product of a flock.
    static func saleStatus(flockId: UUID, product: ProductType, in treatments: [Treatment]) -> SaleStatus {
        let blocked = activeClocks(flockId: flockId, in: treatments)
            .contains { $0.product == product }
        return blocked ? .onWithdrawal : .clean
    }

    /// Overall flock status across the products its purpose cares about.
    static func flockStatus(_ flock: Flock, in treatments: [Treatment]) -> SaleStatus {
        for product in flock.purpose.products {
            if saleStatus(flockId: flock.id, product: product, in: treatments) == .onWithdrawal {
                return .onWithdrawal
            }
        }
        return .clean
    }

    /// Soonest clear date for a flock/product (nil if nothing pending).
    static func soonestClear(flockId: UUID, product: ProductType, in treatments: [Treatment]) -> Date? {
        activeClocks(flockId: flockId, in: treatments)
            .filter { $0.product == product }
            .map { $0.clearDate }
            .max()
    }

    /// Days until the *last* blocking clock clears for a product (nil if clean).
    static func daysUntilClear(flockId: UUID, product: ProductType, in treatments: [Treatment]) -> Int? {
        guard let date = soonestClear(flockId: flockId, product: product, in: treatments) else { return nil }
        let d = Calendar.current.dateComponents([.day],
                                                from: Calendar.current.startOfDay(for: Date()),
                                                to: date).day ?? 0
        return max(0, d)
    }
}
