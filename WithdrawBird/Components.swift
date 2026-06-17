//
//  Components.swift
//  WithdrawBird
//
//  Custom component library — buttons, cards, fields, status pills,
//  and the signature withdrawal dial. All palette-aware.
//

import SwiftUI

// MARK: - Screen background

struct ScreenBackground: View {
    @Environment(\.palette) private var p
    var body: some View {
        p.bgGradient.ignoresSafeArea()
    }
}

// MARK: - Card

struct Card<Content: View>: View {
    @Environment(\.palette) private var p
    var padding: CGFloat = 16
    let content: Content
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(p.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(p.border, lineWidth: 1)
            )
            .shadow(color: p.softShadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Buttons

enum AppButtonKind { case primary, secondary, block, clear, ghost }

struct AppButton: View {
    @Environment(\.palette) private var p
    let title: String
    var icon: String? = nil
    var kind: AppButtonKind = .primary
    var fill: Bool = true
    let action: () -> Void
    @State private var pressed = false

    private var bg: Color {
        switch kind {
        case .primary: return p.amber
        case .secondary: return p.bgSecondary
        case .block: return p.block
        case .clear: return p.clear
        case .ghost: return Color.clear
        }
    }
    private var fg: Color {
        switch kind {
        case .primary: return p.onPrimary
        case .secondary: return p.onSecondary
        case .block, .clear: return .white
        case .ghost: return p.amberActive
        }
    }

    var body: some View {
        Button(action: {
            Haptics.tap()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(AppFont.rounded(16, .bold))
            .foregroundColor(fg)
            .frame(maxWidth: fill ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, fill ? 0 : 20)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(bg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(kind == .ghost ? p.border : Color.clear, lineWidth: 1)
                    )
            )
            .scaleEffect(pressed ? 0.96 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = true } }
                .onEnded { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false } }
        )
    }
}

// MARK: - Status pill

struct StatusPill: View {
    @Environment(\.palette) private var p
    let status: SaleStatus
    var compact: Bool = false
    var body: some View {
        let color = status.isClean ? p.clear : p.block
        HStack(spacing: 6) {
            Image(systemName: status.isClean ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
            Text(status.isClean ? (compact ? "Clean" : "Product clean") : (compact ? "On hold" : "On withdrawal"))
        }
        .font(AppFont.rounded(compact ? 12 : 14, .bold))
        .foregroundColor(.white)
        .padding(.vertical, compact ? 5 : 8)
        .padding(.horizontal, compact ? 10 : 14)
        .background(Capsule().fill(color))
    }
}

// MARK: - Generic chip / tag

struct Chip: View {
    @Environment(\.palette) private var p
    let text: String
    var icon: String? = nil
    var color: Color? = nil
    var body: some View {
        HStack(spacing: 5) {
            if let icon = icon { Image(systemName: icon) }
            Text(text)
        }
        .font(AppFont.rounded(12, .semibold))
        .foregroundColor(color ?? p.textSecondary)
        .padding(.vertical, 5)
        .padding(.horizontal, 10)
        .background(Capsule().fill((color ?? p.textSecondary).opacity(0.12)))
    }
}

// MARK: - Section header

struct SectionHeader: View {
    @Environment(\.palette) private var p
    let title: String
    var systemImage: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let s = systemImage { Image(systemName: s).foregroundColor(p.amber) }
            Text(title)
                .font(AppFont.rounded(18, .bold))
                .foregroundColor(p.textPrimary)
            Spacer()
        }
    }
}

// MARK: - Form field

struct LabeledField: View {
    @Environment(\.palette) private var p
    let label: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .font(AppFont.rounded(16, .medium))
                .foregroundColor(p.textPrimary)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
        }
    }
}

struct StepperField: View {
    @Environment(\.palette) private var p
    let label: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...365
    var suffix: String = "days"
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                Text("\(value) \(suffix)").font(AppFont.rounded(13)).foregroundColor(p.textSecondary)
            }
            Spacer()
            HStack(spacing: 0) {
                stepButton("minus") { if value > range.lowerBound { value -= 1; Haptics.tap() } }
                Text("\(value)")
                    .font(AppFont.rounded(17, .bold))
                    .foregroundColor(p.textPrimary)
                    .frame(minWidth: 42)
                stepButton("plus") { if value < range.upperBound { value += 1; Haptics.tap() } }
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
        }
    }
    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(p.amberActive)
                .frame(width: 40, height: 40)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Segmented selector (custom, palette-aware)

struct PillSelector<T: Hashable>: View {
    @Environment(\.palette) private var p
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil
    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.self) { item in
                let on = item == selection
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = item }
                    Haptics.tap()
                }) {
                    HStack(spacing: 5) {
                        if let icon = icon { Image(systemName: icon(item)).font(.system(size: 12)) }
                        Text(label(item)).font(AppFont.rounded(13, .semibold))
                    }
                    .foregroundColor(on ? p.onPrimary : p.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 11)
                            .fill(on ? p.amber : Color.clear)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14).fill(p.bgSecondary))
    }
}

// MARK: - Withdrawal dial (signature element)

struct WithdrawalDial: View {
    @Environment(\.palette) private var p
    var progress: Double        // 0…1 (1 == cleared)
    var daysRemaining: Int
    var product: ProductType
    var isClear: Bool
    var size: CGFloat = 150

    private var ringGradient: AngularGradient {
        AngularGradient(
            gradient: Gradient(colors: [p.block, p.attention, p.clear]),
            center: .center,
            startAngle: .degrees(-90),
            endAngle: .degrees(270)
        )
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(p.bgDeep, lineWidth: size * 0.10)
            // Gradient/color shaped into the progress arc via a mask
            // (iOS-14 safe — avoids passing differing ShapeStyle types).
            Group {
                if isClear { p.clear } else { ringGradient }
            }
            .mask(
                Circle()
                    .trim(from: 0, to: CGFloat(max(0.001, progress)))
                    .stroke(style: StrokeStyle(lineWidth: size * 0.10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            )
            .animation(.easeInOut(duration: 0.6), value: progress)
            VStack(spacing: 2) {
                Image(systemName: product.icon)
                    .font(.system(size: size * 0.16))
                    .foregroundColor(isClear ? p.clear : p.block)
                if isClear {
                    Text("CLEAR")
                        .font(AppFont.rounded(size * 0.15, .heavy))
                        .foregroundColor(p.clear)
                } else {
                    Text("\(daysRemaining)")
                        .font(AppFont.rounded(size * 0.30, .heavy))
                        .foregroundColor(p.textPrimary)
                    Text(daysRemaining == 1 ? "day" : "days")
                        .font(AppFont.rounded(size * 0.10, .semibold))
                        .foregroundColor(p.textSecondary)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    @Environment(\.palette) private var p
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 44))
                .foregroundColor(p.textMuted)
            Text(title)
                .font(AppFont.rounded(18, .bold))
                .foregroundColor(p.textPrimary)
            Text(message)
                .font(AppFont.rounded(14))
                .foregroundColor(p.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 24)
    }
}

// MARK: - Disclaimer banner

struct DisclaimerBanner: View {
    @Environment(\.palette) private var p
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill").foregroundColor(p.attention)
            Text("Indicative only. Follow the drug label and your veterinarian for exact withdrawal periods and schedules.")
                .font(AppFont.rounded(11, .medium))
                .foregroundColor(p.textSecondary)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.attention.opacity(0.12)))
    }
}
