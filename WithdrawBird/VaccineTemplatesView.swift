//
//  VaccineTemplatesView.swift
//  WithdrawBird   (Settings → Vaccine schedule)
//
//  Manage the age-based template set used to seed new flock plans.
//

import SwiftUI

struct VaccineTemplatesView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @State private var showAdd = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    Text("Enabled templates are added to each new flock's plan, scheduled by age.")
                        .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    AppButton(title: "Add template", icon: "plus", kind: .secondary) { showAdd = true }
                    ForEach(data.vaccineTemplates.sorted { $0.ageDays < $1.ageDays }) { tpl in
                        templateRow(tpl)
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Vaccine Schedule")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) { AddVaccineTemplateView() }
    }

    private func templateRow(_ tpl: VaccineTemplate) -> some View {
        Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill((tpl.enabled ? p.amber : p.textMuted).opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: "syringe.fill").foregroundColor(tpl.enabled ? p.amber : p.textMuted)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(tpl.name).font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                    Text("Age \(tpl.ageDays / 7 == 0 ? "\(tpl.ageDays)d" : "\(tpl.ageDays / 7)w")\(tpl.repeatDays != nil ? " · booster +\(tpl.repeatDays! / 7)w" : "")")
                        .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { tpl.enabled },
                    set: { newVal in
                        if let i = data.vaccineTemplates.firstIndex(where: { $0.id == tpl.id }) {
                            data.vaccineTemplates[i].enabled = newVal
                        }
                    })
                )
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: p.amber))

                Button(action: { data.vaccineTemplates.removeAll { $0.id == tpl.id }; Haptics.warning() }) {
                    Image(systemName: "trash").foregroundColor(p.block)
                }
            }
        }
    }
}

struct AddVaccineTemplateView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode
    @State private var name = ""
    @State private var ageWeeks = 1
    @State private var hasRepeat = false
    @State private var repeatWeeks = 3

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                LabeledField(label: "Vaccine name", placeholder: "e.g. Newcastle", text: $name)
                                StepperField(label: "Recommended age", value: $ageWeeks, range: 0...80, suffix: "weeks")
                                Toggle(isOn: $hasRepeat) {
                                    Text("Has booster").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: p.amber))
                                if hasRepeat { StepperField(label: "Booster after", value: $repeatWeeks, range: 1...52, suffix: "weeks") }
                            }
                        }
                        AppButton(title: "Add Template", icon: "checkmark", kind: .primary) {
                            let tpl = VaccineTemplate(name: name.trimmed, ageDays: ageWeeks * 7,
                                                      repeatDays: hasRepeat ? repeatWeeks * 7 : nil, enabled: true)
                            data.vaccineTemplates.append(tpl)
                            Haptics.success()
                            presentationMode.wrappedValue.dismiss()
                        }
                        .opacity(name.isBlank ? 0.5 : 1).disabled(name.isBlank)
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Add Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
