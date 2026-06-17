//
//  OnboardingView.swift
//  WithdrawBird
//
//  4 interactive pages, each with a distinct gesture + unique scene.
//  Writes preferences into AppSettings, then sets hasCompletedOnboarding.
//

import SwiftUI
import CoreMotion

// MARK: - Motion (gyro parallax for page 4)

final class MotionManager: ObservableObject {
    private let manager = CMMotionManager()
    @Published var roll: Double = 0
    @Published var pitch: Double = 0

    func start() {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let m = motion else { return }
            self?.roll = m.attitude.roll
            self?.pitch = m.attitude.pitch
        }
    }
    func stop() {
        manager.stopDeviceMotionUpdates()
        roll = 0; pitch = 0
    }
}

// MARK: - Root onboarding

struct OnboardingView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p

    @State private var page = 0

    // local selections
    @State private var purpose: FlockPurpose = .layers
    @State private var trackLevel: TrackLevel = .flock
    @State private var useStandard = true
    @State private var eggDays = 7
    @State private var meatDays = 14

    private let pageCount = 4

    var body: some View {
        ZStack {
            ScreenBackground()

            VStack(spacing: 0) {
                // Pages
                TabView(selection: $page) {
                    PurposePage(purpose: $purpose) { advance() }.tag(0)
                    TrackLevelPage(level: $trackLevel) { advance() }.tag(1)
                    VaccinePage(useStandard: $useStandard, templates: data.vaccineTemplates) { advance() }.tag(2)
                    WithdrawalPage(eggDays: $eggDays, meatDays: $meatDays) { finish() }.tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // Footer: Skip · dots · Next
                HStack {
                    Button("Skip") { finish() }
                        .font(AppFont.rounded(15, .semibold))
                        .foregroundColor(p.textSecondary)

                    Spacer()

                    HStack(spacing: 8) {
                        ForEach(0..<pageCount, id: \.self) { i in
                            Capsule()
                                .fill(i == page ? p.amber : p.border)
                                .frame(width: i == page ? 22 : 8, height: 8)
                                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: page)
                        }
                    }

                    Spacer()

                    Button(page == pageCount - 1 ? "Done" : "Next") {
                        if page == pageCount - 1 { finish() } else { advance() }
                    }
                    .font(AppFont.rounded(15, .bold))
                    .foregroundColor(p.amberActive)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
            }
        }
    }

    private func advance() {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            page = min(pageCount - 1, page + 1)
        }
        Haptics.tap()
    }

    private func finish() {
        // persist all choices
        settings.defaultPurpose = purpose
        settings.defaultTrackLevel = trackLevel
        settings.useStandardVaccines = useStandard
        settings.defaultEggWithdrawal = eggDays
        settings.defaultMeatWithdrawal = meatDays
        Haptics.success()
        withAnimation(.easeInOut(duration: 0.45)) {
            settings.hasCompletedOnboarding = true
        }
    }
}

// MARK: - Page 1: Purpose (tap-to-select + particle burst)

private struct PurposePage: View {
    @Environment(\.palette) private var p
    @Binding var purpose: FlockPurpose
    let onSet: () -> Void
    @State private var burst = false

    var body: some View {
        VStack(spacing: 18) {
            OnbHeader(icon: "bird.fill",
                      title: "What do you raise?",
                      subtitle: "This sets which withdrawal periods matter most — eggs, meat, or both.")

            ZStack {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(FlockPurpose.allCases) { item in
                        purposeCard(item)
                    }
                }
            }
            .padding(.horizontal, 24)

            AppButton(title: "Set Purpose", icon: "checkmark", kind: .primary) { onSet() }
                .padding(.horizontal, 24)
            Spacer()
        }
        .padding(.top, 40)
    }

    private func purposeCard(_ item: FlockPurpose) -> some View {
        let on = purpose == item
        return Button(action: {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { purpose = item }
            burst.toggle()
            Haptics.tap()
        }) {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(on ? p.amber.opacity(0.18) : p.bgSecondary).frame(width: 54, height: 54)
                    Image(systemName: item.icon)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(on ? p.amber : p.textSecondary)
                    if on {
                        ParticleBurst(trigger: burst, color: p.amber)
                    }
                }
                Text(item.label).font(AppFont.rounded(15, .bold)).foregroundColor(p.textPrimary)
                Text(item.subtitle)
                    .font(AppFont.rounded(11))
                    .foregroundColor(p.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.card))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? p.amber : p.border, lineWidth: on ? 2 : 1))
            .scaleEffect(on ? 1.02 : 1)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

private struct ParticleBurst: View {
    let trigger: Bool
    let color: Color
    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
                    .offset(x: trigger ? cos(Double(i) / 8 * 2 * .pi) * 38 : 0,
                            y: trigger ? sin(Double(i) / 8 * 2 * .pi) * 38 : 0)
                    .opacity(trigger ? 0 : 1)
                    .animation(.easeOut(duration: 0.55), value: trigger)
            }
        }
    }
}

// MARK: - Page 2: Track level (drag gesture)

private struct TrackLevelPage: View {
    @Environment(\.palette) private var p
    @Binding var level: TrackLevel
    let onSet: () -> Void

    private let levels = TrackLevel.allCases

    var body: some View {
        VStack(spacing: 22) {
            OnbHeader(icon: "slider.horizontal.3",
                      title: "How closely will you track?",
                      subtitle: "Drag the dial to choose how granular your treatment records are.")

            // current selection display
            VStack(spacing: 6) {
                Image(systemName: level.icon).font(.system(size: 40)).foregroundColor(p.amber)
                Text(level.label).font(AppFont.rounded(22, .heavy)).foregroundColor(p.textPrimary)
                Text(level.detail).font(AppFont.rounded(13)).foregroundColor(p.textSecondary)
            }
            .frame(height: 120)

            DragSelector(items: levels, selection: $level, label: { $0.label })
                .padding(.horizontal, 24)

            AppButton(title: "Set Level", icon: "checkmark", kind: .primary) { onSet() }
                .padding(.horizontal, 24)
            Spacer()
        }
        .padding(.top, 40)
    }
}

/// A draggable knob along a 3-stop track.
private struct DragSelector<T: Hashable>: View {
    @Environment(\.palette) private var p
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let stops = items.count
            let step = w / CGFloat(max(1, stops - 1))
            let index = items.firstIndex(of: selection) ?? 0
            let knobX = step * CGFloat(index)

            ZStack(alignment: .leading) {
                Capsule().fill(p.bgSecondary).frame(height: 10)
                Capsule().fill(p.amber).frame(width: max(10, knobX), height: 10)

                ForEach(0..<stops, id: \.self) { i in
                    Circle()
                        .fill(i <= index ? p.amber : p.border)
                        .frame(width: 14, height: 14)
                        .offset(x: step * CGFloat(i) - 7)
                }

                Circle()
                    .fill(p.card)
                    .frame(width: 30, height: 30)
                    .overlay(Circle().stroke(p.amber, lineWidth: 3))
                    .shadow(color: p.softShadow, radius: 4, y: 2)
                    .offset(x: knobX - 15)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                let raw = min(max(0, v.location.x), w)
                                let i = Int((raw / step).rounded())
                                let clamped = min(items.count - 1, max(0, i))
                                if items[clamped] != selection {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        selection = items[clamped]
                                    }
                                    Haptics.tap()
                                }
                            }
                    )
            }
            .frame(height: 30)
        }
        .frame(height: 44)
    }
}

// MARK: - Page 3: Vaccination base (scroll-driven list)

private struct VaccinePage: View {
    @Environment(\.palette) private var p
    @Binding var useStandard: Bool
    let templates: [VaccineTemplate]
    let onSet: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 16) {
            OnbHeader(icon: "cross.vial.fill",
                      title: "Vaccination base",
                      subtitle: "Start from a standard age-based set, or build your own later.")

            PillSelector(items: [true, false], selection: $useStandard,
                         label: { $0 ? "Standard set" : "Custom (empty)" })
                .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(Array(templates.enumerated()), id: \.element.id) { idx, t in
                        HStack {
                            Image(systemName: "syringe.fill").foregroundColor(p.amber)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.name).font(AppFont.rounded(14, .semibold)).foregroundColor(p.textPrimary)
                                Text("Age \(t.ageDays / 7 == 0 ? "\(t.ageDays)d" : "\(t.ageDays / 7)w")")
                                    .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                            }
                            Spacer()
                            Image(systemName: useStandard ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(useStandard ? p.clear : p.textMuted)
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(p.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
                        .opacity(appeared ? (useStandard ? 1 : 0.45) : 0)
                        .offset(y: appeared ? 0 : 20)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(idx) * 0.05), value: appeared)
                    }
                }
                .padding(.horizontal, 24)
            }
            .onAppear { appeared = true }

            AppButton(title: "Set Vaccines", icon: "checkmark", kind: .primary) { onSet() }
                .padding(.horizontal, 24)
                .padding(.bottom, 6)
        }
        .padding(.top, 40)
    }
}

// MARK: - Page 4: Default withdrawal (gyro parallax + steppers)

private struct WithdrawalPage: View {
    @Environment(\.palette) private var p
    @Binding var eggDays: Int
    @Binding var meatDays: Int
    let onSet: () -> Void
    @StateObject private var motion = MotionManager()
    @State private var ringAnim = false

    var body: some View {
        VStack(spacing: 18) {
            OnbHeader(icon: "clock.arrow.circlepath",
                      title: "Default withdrawal",
                      subtitle: "Used when a drug doesn't list its own egg/meat withdrawal. Tilt your phone.")

            // Parallax dial scene
            ZStack {
                Circle()
                    .fill(p.amber.opacity(0.10))
                    .frame(width: 180, height: 180)
                    .offset(x: CGFloat(motion.roll * 18), y: CGFloat(motion.pitch * 18))
                Circle()
                    .stroke(p.border, lineWidth: 14)
                    .frame(width: 150, height: 150)
                Circle()
                    .trim(from: 0, to: ringAnim ? 0.7 : 0)
                    .stroke(p.amberGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 150, height: 150)
                    .offset(x: CGFloat(motion.roll * 8), y: CGFloat(motion.pitch * 8))
                Image(systemName: "clock.fill")
                    .font(.system(size: 46))
                    .foregroundColor(p.amber)
                    .offset(x: CGFloat(motion.roll * 26), y: CGFloat(motion.pitch * 26))
            }
            .frame(height: 200)

            VStack(spacing: 12) {
                StepperField(label: "Egg withdrawal", value: $eggDays, range: 0...60)
                StepperField(label: "Meat withdrawal", value: $meatDays, range: 0...90)
            }
            .padding(.horizontal, 24)

            AppButton(title: "Start Clock", icon: "play.fill", kind: .primary) { onSet() }
                .padding(.horizontal, 24)
            Spacer()
        }
        .padding(.top, 40)
        .onAppear {
            motion.start()
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { ringAnim = true }
        }
        .onDisappear {
            motion.stop()
            ringAnim = false
        }
    }
}

// MARK: - Shared header

private struct OnbHeader: View {
    @Environment(\.palette) private var p
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(p.amber.opacity(0.15)).frame(width: 64, height: 64)
                Image(systemName: icon).font(.system(size: 28, weight: .semibold)).foregroundColor(p.amber)
            }
            Text(title)
                .font(AppFont.rounded(24, .heavy))
                .foregroundColor(p.textPrimary)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(AppFont.rounded(14))
                .foregroundColor(p.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
        }
    }
}
