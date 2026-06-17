//
//  FlockDetailView.swift
//  WithdrawBird   (Screen 13)
//
//  Full flock card: status, active withdrawal, treatments,
//  vaccinations, held product, notes & photos, history.
//

import SwiftUI

struct FlockDetailView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    let flock: Flock

    @State private var showAddTreatment = false
    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    /// Live copy (reflects edits); falls back to the passed-in value.
    private var current: Flock { data.flock(flock.id) ?? flock }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    actions
                    clocksSection
                    treatmentsSection
                    vaccinationsSection
                    holdsSection
                    linksSection
                    Button(action: { showDeleteConfirm = true }) {
                        Text("Delete flock").font(AppFont.rounded(14, .semibold)).foregroundColor(p.block)
                    }
                    .padding(.top, 4)
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle(current.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showEdit = true }) { Image(systemName: "square.and.pencil").foregroundColor(p.amber) }
            }
        }
        .sheet(isPresented: $showAddTreatment) { AddTreatmentView(preselectedFlock: current) }
        .sheet(isPresented: $showEdit) { AddFlockView(editing: current) }
        .alert(isPresented: $showDeleteConfirm) {
            Alert(title: Text("Delete \(current.name)?"),
                  message: Text("This removes its treatments, vaccinations, holds, notes and photos."),
                  primaryButton: .destructive(Text("Delete")) {
                      data.deleteFlock(current, notifications: notifications)
                      presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }

    private var header: some View {
        let status = WithdrawalEngine.flockStatus(current, in: data.treatments)
        return Card {
            VStack(spacing: 12) {
                HStack {
                    ZStack {
                        Circle().fill(p.amber.opacity(0.15)).frame(width: 54, height: 54)
                        Image(systemName: current.purpose.icon).font(.system(size: 24)).foregroundColor(p.amber)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(current.name).font(AppFont.rounded(20, .heavy)).foregroundColor(p.textPrimary)
                        Text("\(current.purpose.label) · \(current.trackLevel.label)").font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                }
                HStack(spacing: 10) {
                    miniStat("\(current.count)", "Birds")
                    miniStat(current.ageDescription, "Age")
                    miniStat("\(data.treatments(for: current.id).count)", "Treatments")
                }
                StatusPill(status: status).frame(maxWidth: .infinity)
                if !current.notes.isEmpty {
                    Text(current.notes).font(AppFont.rounded(12)).foregroundColor(p.textMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func miniStat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(AppFont.rounded(16, .heavy)).foregroundColor(p.textPrimary)
            Text(l).font(AppFont.rounded(10)).foregroundColor(p.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(p.bg))
    }

    private var actions: some View {
        HStack(spacing: 10) {
            AppButton(title: "Add Treatment", icon: "pills.fill", kind: .primary) { showAddTreatment = true }
            AppButton(title: "Edit", icon: "square.and.pencil", kind: .secondary, fill: true) { showEdit = true }
        }
    }

    private var clocksSection: some View {
        let clocks = WithdrawalEngine.activeClocks(flockId: current.id, in: data.treatments)
        return Group {
            if !clocks.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Active withdrawal", systemImage: "clock.fill")
                        ForEach(clocks) { c in
                            HStack {
                                Image(systemName: c.product.icon).foregroundColor(p.block)
                                Text("\(c.drugName) · \(c.product.label)").font(AppFont.rounded(13, .medium)).foregroundColor(p.textPrimary)
                                Spacer()
                                Text("\(c.daysRemaining)d → \(c.clearDate.dayMonth)").font(AppFont.rounded(12, .bold)).foregroundColor(p.block)
                            }
                        }
                    }
                }
            }
        }
    }

    private var treatmentsSection: some View {
        let ts = data.treatments(for: current.id)
        return Group {
            if !ts.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Treatments", systemImage: "pills.fill")
                        ForEach(ts.prefix(5)) { t in
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(t.drugName).font(AppFont.rounded(13, .semibold)).foregroundColor(p.textPrimary)
                                    Text("\(t.startDate.dayMonth) · \(t.route.label) · \(t.courseDays)d").font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "oval.portrait.fill").font(.system(size: 10)).foregroundColor(Date() >= t.eggClearDate ? p.clear : p.block)
                                Image(systemName: "fork.knife").font(.system(size: 10)).foregroundColor(Date() >= t.meatClearDate ? p.clear : p.block)
                            }
                        }
                    }
                }
            }
        }
    }

    private var vaccinationsSection: some View {
        let vs = data.vaccinations(for: current.id)
        return Group {
            if !vs.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Vaccinations", systemImage: "cross.vial.fill")
                        ForEach(vs.prefix(6)) { v in
                            HStack {
                                Image(systemName: v.status == .done ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(v.status == .done ? p.clear : p.textMuted)
                                Text(v.vaccineName).font(AppFont.rounded(13, .medium)).foregroundColor(p.textPrimary)
                                Spacer()
                                Text(v.dueDate.dayMonth).font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private var holdsSection: some View {
        let hs = data.holds(for: current.id).filter { !$0.isReleased }
        return Group {
            if !hs.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Product on hold", systemImage: "lock.fill")
                        ForEach(hs) { h in
                            HStack {
                                Image(systemName: h.product.icon).foregroundColor(p.block)
                                Text(h.quantity).font(AppFont.rounded(13, .medium)).foregroundColor(p.textPrimary)
                                Spacer()
                                Text("release \(h.releaseDate.dayMonth)").font(AppFont.rounded(11, .semibold)).foregroundColor(p.block)
                            }
                        }
                    }
                }
            }
        }
    }

    private var linksSection: some View {
        Card {
            VStack(spacing: 0) {
                NavigationLink(destination: DiseaseNoteView(flockId: current.id)) {
                    linkRow("stethoscope", "Disease notes", "\(data.diseaseNotes(for: current.id).count)")
                }
                Divider().background(p.divider)
                NavigationLink(destination: MarkerPhotoView(flockId: current.id)) {
                    linkRow("photo.on.rectangle", "Photos", "\(data.photos(for: current.id).count)")
                }
            }
        }
    }

    private func linkRow(_ icon: String, _ title: String, _ count: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(p.amber).frame(width: 24)
            Text(title).font(AppFont.rounded(15, .medium)).foregroundColor(p.textPrimary)
            Spacer()
            Text(count).font(AppFont.rounded(13)).foregroundColor(p.textMuted)
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(p.textMuted)
        }
        .padding(.vertical, 12)
    }
}
