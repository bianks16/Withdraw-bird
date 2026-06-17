//
//  EggMeatHoldView.swift
//  WithdrawBird   (Screen 11)
//
//  Product batches on hold during withdrawal — auto-flagged for
//  release once the clock clears; can also be released manually.
//

import SwiftUI

struct EggMeatHoldView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @State private var showAdd = false

    private var held: [ProductHold] { data.holds.filter { !$0.isReleased }.sorted { $0.releaseDate < $1.releaseDate } }
    private var releasable: [ProductHold] { data.holds.filter { Date() >= $0.releaseDate && !$0.manuallyReleased } }
    private var released: [ProductHold] { data.holds.filter { $0.manuallyReleased }.sorted { $0.releaseDate > $1.releaseDate } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                AppButton(title: "Add manual hold", icon: "plus", kind: .secondary) { showAdd = true }

                if data.holds.isEmpty {
                    Card { EmptyState(icon: "shippingbox", title: "No product on hold",
                                      message: "Treatments automatically place eggs / meat on hold until the withdrawal clears.") }
                } else {
                    if !releasable.isEmpty {
                        SectionHeader(title: "Ready to release", systemImage: "lock.open.fill")
                        ForEach(releasable) { holdRow($0, ready: true) }
                    }
                    let stillHeld = held.filter { !($0.manuallyReleased) && Date() < $0.releaseDate }
                    if !stillHeld.isEmpty {
                        SectionHeader(title: "On hold — do not sell", systemImage: "lock.fill")
                        ForEach(stillHeld) { holdRow($0, ready: false) }
                    }
                    if !released.isEmpty {
                        SectionHeader(title: "Released", systemImage: "checkmark.circle.fill")
                        ForEach(released) { holdRow($0, ready: false) }
                    }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .sheet(isPresented: $showAdd) { AddHoldView() }
    }

    private func holdRow(_ h: ProductHold, ready: Bool) -> some View {
        let flockName = data.flock(h.flockId)?.name ?? "Flock"
        let isReleased = h.manuallyReleased
        let color = isReleased ? p.clear : (ready ? p.attention : p.block)
        return Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(color.opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: h.product.icon).foregroundColor(color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(flockName) · \(h.product.label)").font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                    Text(h.quantity).font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                    Text(isReleased ? "Released" : (ready ? "Clear since \(h.releaseDate.dayMonth)" : "Release \(h.releaseDate.dayMonth)"))
                        .font(AppFont.rounded(11, .semibold)).foregroundColor(color)
                }
                Spacer()
                if !isReleased {
                    Menu {
                        Button("Release now") { data.releaseHold(h, notifications: notifications); Haptics.success() }
                        Button("Delete") { data.deleteHold(h, notifications: notifications) }
                    } label: {
                        Image(systemName: "ellipsis.circle").foregroundColor(p.textSecondary)
                    }
                }
            }
        }
    }
}

// MARK: - Add manual hold

struct AddHoldView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    @State private var flockId: UUID?
    @State private var product: ProductType = .egg
    @State private var quantity = ""
    @State private var releaseDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Flock").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    Menu {
                                        ForEach(data.flocks) { f in Button(f.name) { flockId = f.id } }
                                    } label: {
                                        menuLabel(data.flock(flockId)?.name ?? "Select flock")
                                    }
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Product").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    PillSelector(items: ProductType.allCases, selection: $product, label: { $0.label }, icon: { $0.icon })
                                }
                                LabeledField(label: "Quantity", placeholder: "e.g. 24 eggs", text: $quantity)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Release date").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    DatePicker("", selection: $releaseDate, in: Date()..., displayedComponents: .date)
                                        .labelsHidden().accentColor(p.amber)
                                }
                            }
                        }
                        AppButton(title: "Add Hold", icon: "lock.fill", kind: .block) { save() }
                            .opacity(flockId != nil && !quantity.isBlank ? 1 : 0.5)
                            .disabled(flockId == nil || quantity.isBlank)
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Manual Hold")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear { if flockId == nil { flockId = data.flocks.first?.id } }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func menuLabel(_ text: String) -> some View {
        HStack {
            Text(text).font(AppFont.rounded(15, .medium)).foregroundColor(p.textPrimary)
            Spacer()
            Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(p.textSecondary)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
    }

    private func save() {
        guard let fid = flockId else { return }
        let hold = ProductHold(flockId: fid, product: product, quantity: quantity.trimmed,
                               holdStart: Date(), releaseDate: releaseDate)
        data.addHold(hold, settings: settings, notifications: notifications)
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
