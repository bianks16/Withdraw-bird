//
//  NotificationManager.swift
//  WithdrawBird
//
//  Real UNUserNotificationCenter reminders: vaccination due,
//  booster/repeat dose, end of egg/meat withdrawal, release hold.
//

import Foundation
import UserNotifications
import Combine

final class NotificationManager: ObservableObject {

    @Published var authorized: Bool = false
    @Published var pending: [UNNotificationRequest] = []

    private let center = UNUserNotificationCenter.current()

    init() {
        refreshAuthStatus()
    }

    // MARK: Authorization

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                self.refreshPending()
                completion?(granted)
            }
        }
    }

    func refreshAuthStatus() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
                self.refreshPending()
            }
        }
    }

    func refreshPending() {
        center.getPendingNotificationRequests { reqs in
            func triggerDate(_ r: UNNotificationRequest) -> Date {
                (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture
            }
            let sorted = reqs.sorted { triggerDate($0) < triggerDate($1) }
            DispatchQueue.main.async {
                self.pending = sorted
            }
        }
    }

    // MARK: Scheduling

    /// Schedule (or replace) a notification at `date`. Past dates are skipped.
    func schedule(id: String, title: String, body: String, date: Date) {
        guard date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request) { _ in DispatchQueue.main.async { self.refreshPending() } }
    }

    func cancel(ids: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: ids)
        refreshPending()
    }

    func cancelMatching(prefix: String) {
        center.getPendingNotificationRequests { reqs in
            let ids = reqs.map { $0.identifier }.filter { $0.hasPrefix(prefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
            DispatchQueue.main.async { self.refreshPending() }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        refreshPending()
    }

    // MARK: Domain helpers (stable id prefixes so deletes can target them)

    func scheduleWithdrawalEnd(_ treatment: Treatment, flockName: String) {
        // Egg
        if treatment.eggWithdrawalDays > 0 {
            schedule(id: "wd-egg-\(treatment.id.uuidString)",
                     title: "Egg withdrawal complete",
                     body: "\(flockName): eggs are now clean to sell after \(treatment.drugName).",
                     date: at9am(treatment.eggClearDate))
        }
        // Meat
        if treatment.meatWithdrawalDays > 0 {
            schedule(id: "wd-meat-\(treatment.id.uuidString)",
                     title: "Meat withdrawal complete",
                     body: "\(flockName): meat is now clean to sell after \(treatment.drugName).",
                     date: at9am(treatment.meatClearDate))
        }
        // End of course / repeat dose reminder
        if treatment.courseDays > 1 {
            schedule(id: "course-\(treatment.id.uuidString)",
                     title: "Course finishing",
                     body: "\(flockName): \(treatment.drugName) course ends today.",
                     date: at9am(treatment.courseEndDate))
        }
    }

    func cancelWithdrawal(_ treatmentId: UUID) {
        cancel(ids: [
            "wd-egg-\(treatmentId.uuidString)",
            "wd-meat-\(treatmentId.uuidString)",
            "course-\(treatmentId.uuidString)"
        ])
    }

    func scheduleVaccination(_ record: VaccinationRecord, flockName: String) {
        schedule(id: "vax-\(record.id.uuidString)",
                 title: "Vaccination due",
                 body: "\(flockName): \(record.vaccineName) is due (age \(record.recommendedAgeDays / 7)w).",
                 date: at9am(record.dueDate))
    }

    func cancelVaccination(_ recordId: UUID) {
        cancel(ids: ["vax-\(recordId.uuidString)"])
    }

    func scheduleHoldRelease(_ hold: ProductHold, flockName: String) {
        schedule(id: "hold-\(hold.id.uuidString)",
                 title: "Hold can be released",
                 body: "\(flockName): \(hold.product.label) hold (\(hold.quantity)) is now clear.",
                 date: at9am(hold.releaseDate))
    }

    func cancelHold(_ holdId: UUID) {
        cancel(ids: ["hold-\(holdId.uuidString)"])
    }

    private func at9am(_ date: Date) -> Date {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        return cal.date(byAdding: .hour, value: 9, to: start) ?? date
    }
}
