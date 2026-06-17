//
//  AppData.swift
//  WithdrawBird
//
//  Central observable store. Owns every collection, persists each
//  to JSON, seeds sensible defaults, and routes domain actions
//  (add treatment → start clocks + holds + history + reminders).
//

import SwiftUI
import Combine

final class AppData: ObservableObject {

    @Published var flocks: [Flock] = []            { didSet { Persistence.save(flocks, to: "flocks") } }
    @Published var drugs: [Drug] = []              { didSet { Persistence.save(drugs, to: "drugs") } }
    @Published var treatments: [Treatment] = []    { didSet { Persistence.save(treatments, to: "treatments") } }
    @Published var vaccinations: [VaccinationRecord] = [] { didSet { Persistence.save(vaccinations, to: "vaccinations") } }
    @Published var vaccineTemplates: [VaccineTemplate] = [] { didSet { Persistence.save(vaccineTemplates, to: "vaccineTemplates") } }
    @Published var diseaseNotes: [DiseaseNote] = [] { didSet { Persistence.save(diseaseNotes, to: "diseaseNotes") } }
    @Published var holds: [ProductHold] = []       { didSet { Persistence.save(holds, to: "holds") } }
    @Published var photos: [MarkerPhoto] = []      { didSet { Persistence.save(photos, to: "photos") } }
    @Published var history: [HistoryEvent] = []    { didSet { Persistence.save(history, to: "history") } }

    init() { load() }

    // MARK: - Load / seed

    private func load() {
        flocks = Persistence.load([Flock].self, from: "flocks") ?? []
        drugs = Persistence.load([Drug].self, from: "drugs") ?? []
        treatments = Persistence.load([Treatment].self, from: "treatments") ?? []
        vaccinations = Persistence.load([VaccinationRecord].self, from: "vaccinations") ?? []
        vaccineTemplates = Persistence.load([VaccineTemplate].self, from: "vaccineTemplates") ?? []
        diseaseNotes = Persistence.load([DiseaseNote].self, from: "diseaseNotes") ?? []
        holds = Persistence.load([ProductHold].self, from: "holds") ?? []
        photos = Persistence.load([MarkerPhoto].self, from: "photos") ?? []
        history = Persistence.load([HistoryEvent].self, from: "history") ?? []

        if drugs.isEmpty { drugs = AppData.seedDrugs() }
        if vaccineTemplates.isEmpty { vaccineTemplates = AppData.seedVaccineTemplates() }
    }

    // MARK: - Lookups

    func flock(_ id: UUID?) -> Flock? { flocks.first { $0.id == id } }
    func treatments(for flockId: UUID) -> [Treatment] {
        treatments.filter { $0.flockId == flockId }.sorted { $0.startDate > $1.startDate }
    }
    func vaccinations(for flockId: UUID) -> [VaccinationRecord] {
        vaccinations.filter { $0.flockId == flockId }.sorted { $0.dueDate < $1.dueDate }
    }
    func holds(for flockId: UUID) -> [ProductHold] {
        holds.filter { $0.flockId == flockId }
    }
    func diseaseNotes(for flockId: UUID) -> [DiseaseNote] {
        diseaseNotes.filter { $0.flockId == flockId }.sorted { $0.date > $1.date }
    }
    func photos(for flockId: UUID) -> [MarkerPhoto] {
        photos.filter { $0.flockId == flockId }.sorted { $0.date > $1.date }
    }

    // MARK: - Flocks

    func addFlock(_ flock: Flock, settings: AppSettings, notifications: NotificationManager) {
        flocks.append(flock)
        log(.flockAdded, title: flock.name, detail: "\(flock.purpose.label) · \(flock.count) birds", flockId: flock.id)
        generateVaccinationPlan(for: flock, settings: settings, notifications: notifications)
    }

    func updateFlock(_ flock: Flock) {
        if let i = flocks.firstIndex(where: { $0.id == flock.id }) { flocks[i] = flock }
    }

    func deleteFlock(_ flock: Flock, notifications: NotificationManager) {
        // cascade
        treatments(for: flock.id).forEach { notifications.cancelWithdrawal($0.id) }
        vaccinations(for: flock.id).forEach { notifications.cancelVaccination($0.id) }
        holds(for: flock.id).forEach { notifications.cancelHold($0.id) }
        treatments.removeAll { $0.flockId == flock.id }
        vaccinations.removeAll { $0.flockId == flock.id }
        holds.removeAll { $0.flockId == flock.id }
        diseaseNotes.removeAll { $0.flockId == flock.id }
        photos(for: flock.id).forEach { Persistence.deletePhoto($0.fileName) }
        photos.removeAll { $0.flockId == flock.id }
        flocks.removeAll { $0.id == flock.id }
    }

    // MARK: - Treatments (THE core action)

    func addTreatment(_ treatment: Treatment, settings: AppSettings, notifications: NotificationManager) {
        treatments.append(treatment)
        let name = flock(treatment.flockId)?.name ?? "Flock"

        log(.treated, title: treatment.drugName,
            detail: "\(name) · \(treatment.dose) · \(treatment.route.label) · \(treatment.courseDays)d",
            flockId: treatment.flockId)

        if treatment.eggWithdrawalDays > 0 || treatment.meatWithdrawalDays > 0 {
            log(.withdrawalStarted, title: "Withdrawal started",
                detail: "\(name): egg \(treatment.eggWithdrawalDays)d · meat \(treatment.meatWithdrawalDays)d",
                flockId: treatment.flockId)
        }

        // Auto-create product holds for whatever the flock produces.
        if let f = flock(treatment.flockId) {
            for product in f.purpose.products {
                let days = product == .egg ? treatment.eggWithdrawalDays : treatment.meatWithdrawalDays
                guard days > 0 else { continue }
                let hold = ProductHold(
                    flockId: f.id,
                    product: product,
                    quantity: product == .egg ? "Eggs during withdrawal" : "Meat / cull birds",
                    holdStart: treatment.courseEndDate,
                    releaseDate: treatment.clearDate(for: product),
                    sourceTreatmentId: treatment.id
                )
                holds.append(hold)
                if settings.notificationsEnabled { notifications.scheduleHoldRelease(hold, flockName: f.name) }
            }
        }

        if settings.notificationsEnabled {
            notifications.scheduleWithdrawalEnd(treatment, flockName: name)
        }
    }

    func deleteTreatment(_ treatment: Treatment, notifications: NotificationManager) {
        notifications.cancelWithdrawal(treatment.id)
        holds.filter { $0.sourceTreatmentId == treatment.id }.forEach { notifications.cancelHold($0.id) }
        holds.removeAll { $0.sourceTreatmentId == treatment.id }
        treatments.removeAll { $0.id == treatment.id }
    }

    // MARK: - Drugs

    func addDrug(_ drug: Drug) { drugs.append(drug) }
    func updateDrug(_ drug: Drug) {
        if let i = drugs.firstIndex(where: { $0.id == drug.id }) { drugs[i] = drug }
    }
    func deleteDrug(_ drug: Drug) { drugs.removeAll { $0.id == drug.id } }

    // MARK: - Vaccinations

    func generateVaccinationPlan(for flock: Flock, settings: AppSettings, notifications: NotificationManager) {
        guard settings.useStandardVaccines else { return }
        for tpl in vaccineTemplates where tpl.enabled {
            let due = Calendar.current.date(byAdding: .day, value: tpl.ageDays, to: flock.birthDate) ?? Date()
            let rec = VaccinationRecord(
                flockId: flock.id,
                vaccineName: tpl.name,
                recommendedAgeDays: tpl.ageDays,
                dueDate: due,
                status: .planned,
                repeatDays: tpl.repeatDays
            )
            vaccinations.append(rec)
            if settings.notificationsEnabled {
                notifications.scheduleVaccination(rec, flockName: flock.name)
            }
        }
    }

    func addVaccination(_ rec: VaccinationRecord, settings: AppSettings, notifications: NotificationManager) {
        vaccinations.append(rec)
        if settings.notificationsEnabled, rec.status == .planned {
            notifications.scheduleVaccination(rec, flockName: flock(rec.flockId)?.name ?? "Flock")
        }
    }

    func markVaccination(_ rec: VaccinationRecord, status: VaccineStatus,
                         settings: AppSettings, notifications: NotificationManager) {
        guard let i = vaccinations.firstIndex(where: { $0.id == rec.id }) else { return }
        vaccinations[i].status = status
        let name = flock(rec.flockId)?.name ?? "Flock"
        if status == .done {
            vaccinations[i].doneDate = Date()
            notifications.cancelVaccination(rec.id)
            log(.vaccinated, title: rec.vaccineName, detail: "\(name) marked done", flockId: rec.flockId)
            // schedule booster if repeat configured
            if let repeatDays = rec.repeatDays {
                let next = Calendar.current.date(byAdding: .day, value: repeatDays, to: Date()) ?? Date()
                var booster = rec
                booster.id = UUID()
                booster.vaccineName = rec.vaccineName + " (booster)"
                booster.dueDate = next
                booster.status = .planned
                booster.doneDate = nil
                booster.repeatDays = nil
                vaccinations.append(booster)
                if settings.notificationsEnabled { notifications.scheduleVaccination(booster, flockName: name) }
            }
        } else if status == .skipped {
            notifications.cancelVaccination(rec.id)
        }
    }

    func rescheduleVaccination(_ rec: VaccinationRecord, to date: Date,
                               settings: AppSettings, notifications: NotificationManager) {
        guard let i = vaccinations.firstIndex(where: { $0.id == rec.id }) else { return }
        vaccinations[i].dueDate = date
        vaccinations[i].status = .planned
        notifications.cancelVaccination(rec.id)
        if settings.notificationsEnabled {
            notifications.scheduleVaccination(vaccinations[i], flockName: flock(rec.flockId)?.name ?? "Flock")
        }
    }

    func deleteVaccination(_ rec: VaccinationRecord, notifications: NotificationManager) {
        notifications.cancelVaccination(rec.id)
        vaccinations.removeAll { $0.id == rec.id }
    }

    // MARK: - Disease notes

    func addDiseaseNote(_ note: DiseaseNote) {
        diseaseNotes.append(note)
        log(.diseaseLogged, title: note.diagnosis.isEmpty ? "Disease note" : note.diagnosis,
            detail: flock(note.flockId)?.name ?? "Flock", flockId: note.flockId)
    }
    func deleteDiseaseNote(_ note: DiseaseNote) { diseaseNotes.removeAll { $0.id == note.id } }

    // MARK: - Holds

    func addHold(_ hold: ProductHold, settings: AppSettings, notifications: NotificationManager) {
        holds.append(hold)
        log(.holdAdded, title: "\(hold.product.label) held", detail: hold.quantity, flockId: hold.flockId)
        if settings.notificationsEnabled {
            notifications.scheduleHoldRelease(hold, flockName: flock(hold.flockId)?.name ?? "Flock")
        }
    }

    func releaseHold(_ hold: ProductHold, notifications: NotificationManager) {
        guard let i = holds.firstIndex(where: { $0.id == hold.id }) else { return }
        holds[i].manuallyReleased = true
        notifications.cancelHold(hold.id)
        log(.holdReleased, title: "\(hold.product.label) released", detail: hold.quantity, flockId: hold.flockId)
    }

    func deleteHold(_ hold: ProductHold, notifications: NotificationManager) {
        notifications.cancelHold(hold.id)
        holds.removeAll { $0.id == hold.id }
    }

    // MARK: - Photos

    func addPhoto(_ photo: MarkerPhoto) { photos.append(photo) }
    func deletePhoto(_ photo: MarkerPhoto) {
        Persistence.deletePhoto(photo.fileName)
        photos.removeAll { $0.id == photo.id }
    }

    // MARK: - History

    func log(_ kind: HistoryKind, title: String, detail: String, flockId: UUID?) {
        history.insert(HistoryEvent(kind: kind, title: title, detail: detail, flockId: flockId), at: 0)
        if history.count > 500 { history = Array(history.prefix(500)) }
    }

    // MARK: - Backup / restore

    struct Backup: Codable {
        var flocks: [Flock]
        var drugs: [Drug]
        var treatments: [Treatment]
        var vaccinations: [VaccinationRecord]
        var vaccineTemplates: [VaccineTemplate]
        var diseaseNotes: [DiseaseNote]
        var holds: [ProductHold]
        var photos: [MarkerPhoto]
        var history: [HistoryEvent]
    }

    func makeBackup() -> Backup {
        Backup(flocks: flocks, drugs: drugs, treatments: treatments, vaccinations: vaccinations,
               vaccineTemplates: vaccineTemplates, diseaseNotes: diseaseNotes, holds: holds,
               photos: photos, history: history)
    }

    func exportBackupURL() -> URL? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(makeBackup()) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("WithdrawBird-Backup.json")
        try? data.write(to: url, options: .atomic)
        return url
    }

    func resetAllData(notifications: NotificationManager) {
        notifications.cancelAll()
        photos.forEach { Persistence.deletePhoto($0.fileName) }
        flocks = []; treatments = []; vaccinations = []
        diseaseNotes = []; holds = []; photos = []; history = []
        drugs = AppData.seedDrugs()
        vaccineTemplates = AppData.seedVaccineTemplates()
    }

    // MARK: - Seeds

    static func seedDrugs() -> [Drug] {
        [
            Drug(name: "Amoxicillin", eggWithdrawalDays: 7, meatWithdrawalDays: 7, defaultDose: "15 mg/kg", defaultRoute: .water, notes: "Broad-spectrum antibiotic.", isSeed: true),
            Drug(name: "Enrofloxacin", eggWithdrawalDays: 14, meatWithdrawalDays: 14, defaultDose: "10 mg/kg", defaultRoute: .water, notes: "Fluoroquinolone.", isSeed: true),
            Drug(name: "Oxytetracycline", eggWithdrawalDays: 7, meatWithdrawalDays: 14, defaultDose: "20 mg/kg", defaultRoute: .water, notes: "Tetracycline.", isSeed: true),
            Drug(name: "Tylosin", eggWithdrawalDays: 1, meatWithdrawalDays: 5, defaultDose: "0.5 g/L", defaultRoute: .water, notes: "Macrolide.", isSeed: true),
            Drug(name: "Toltrazuril", eggWithdrawalDays: 0, meatWithdrawalDays: 16, defaultDose: "7 mg/kg", defaultRoute: .water, notes: "Anticoccidial.", isSeed: true),
            Drug(name: "Levamisole", eggWithdrawalDays: 4, meatWithdrawalDays: 7, defaultDose: "20 mg/kg", defaultRoute: .water, notes: "Dewormer.", isSeed: true)
        ]
    }

    static func seedVaccineTemplates() -> [VaccineTemplate] {
        [
            VaccineTemplate(name: "Marek's Disease", ageDays: 1, repeatDays: nil),
            VaccineTemplate(name: "Newcastle + IB", ageDays: 7, repeatDays: 21),
            VaccineTemplate(name: "Gumboro (IBD)", ageDays: 14, repeatDays: 14),
            VaccineTemplate(name: "Newcastle (booster)", ageDays: 21, repeatDays: nil),
            VaccineTemplate(name: "Fowl Pox", ageDays: 42, repeatDays: nil),
            VaccineTemplate(name: "Newcastle (LaSota)", ageDays: 56, repeatDays: 56),
            VaccineTemplate(name: "Infectious Laryngotracheitis", ageDays: 70, repeatDays: nil),
            VaccineTemplate(name: "Fowl Cholera", ageDays: 84, repeatDays: nil)
        ]
    }
}
