//
//  SplashView.swift
//  WithdrawBird
//
//  Thematic launch animation: the withdrawal clock sweeps from red
//  (residue) to green (clean) around an egg, then the logo springs in.
//  ≥2.5s, three simultaneously animated layers, one coordinator timer,
//  all loops reset on disappear.
//

import SwiftUI

struct SplashView: View {
    @Binding var isActive: Bool

    // Animation state (all reset on disappear)
    @State private var isVisible = true
    @State private var bgPulse = false        // layer 1 — background glow loop
    @State private var ringFill: CGFloat = 0  // layer 2 — red→green sweep
    @State private var eggBob = false         // layer 2 — egg bob loop
    @State private var tickSpin = false       // layer 2 — tick ring loop
    @State private var showLogo = false       // layer 3 — logo entrance
    @State private var exiting = false        // designed exit

    @State private var coordinator: Timer?

    private let beige = Color(hex: "#FBF6EC")
    private let beige2 = Color(hex: "#F4EAD6")
    private let amber = Color(hex: "#E0982A")
    private let amberHi = Color(hex: "#F4BE5A")
    private let block = Color(hex: "#E5484D")
    private let clear = Color(hex: "#4FB36B")
    private let textDark = Color(hex: "#3A2C12")
    private let textSec = Color(hex: "#6E5A2C")

    var body: some View {
        ZStack {
            // ───────── Layer 1: background gradient + breathing glow
            LinearGradient(colors: [beige, beige2], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            RadialGradient(
                colors: [amberHi.opacity(bgPulse ? 0.35 : 0.12), .clear],
                center: .center,
                startRadius: 10,
                endRadius: bgPulse ? 420 : 280
            )
            .ignoresSafeArea()
            .blendMode(.plusLighter)

            VStack(spacing: 34) {
                // ───────── Layer 2: the withdrawal clock
                ZStack {
                    // tick ring (slow rotating)
                    ForEach(0..<24, id: \.self) { i in
                        Capsule()
                            .fill(amber.opacity(i % 6 == 0 ? 0.55 : 0.22))
                            .frame(width: 3, height: i % 6 == 0 ? 14 : 8)
                            .offset(y: -104)
                            .rotationEffect(.degrees(Double(i) / 24 * 360))
                    }
                    .rotationEffect(.degrees(tickSpin ? 360 : 0))

                    // base track
                    Circle()
                        .stroke(Color(hex: "#ECDFC4"), lineWidth: 18)
                        .frame(width: 176, height: 176)

                    // sweeping fill red → amber → green
                    AngularGradient(
                        gradient: Gradient(colors: [block, amber, clear]),
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    )
                    .mask(
                        Circle()
                            .trim(from: 0, to: ringFill)
                            .stroke(style: StrokeStyle(lineWidth: 18, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 176, height: 176)
                    )
                    .frame(width: 176, height: 176)

                    // center egg
                    Image(systemName: "oval.portrait.fill")
                        .font(.system(size: 56))
                        .foregroundColor(ringFill >= 0.99 ? clear : amber)
                        .offset(y: eggBob ? -5 : 5)
                        .scaleEffect(exiting ? 1.4 : 1)
                }
                .scaleEffect(exiting ? 1.25 : 1)
                .opacity(exiting ? 0 : 1)

                // ───────── Layer 3: logo + title + tagline
                VStack(spacing: 8) {
                    Text("Withdraw Bird")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(textDark)
                    Text("Treat safe. Sell clean.")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(textSec)
                }
                .opacity(showLogo ? (exiting ? 0 : 1) : 0)
                .scaleEffect(showLogo ? (exiting ? 1.1 : 1) : 0.7)
                .offset(y: showLogo ? 0 : 18)
            }
        }
        .onAppear(perform: startSequence)
        .onDisappear(perform: stopSequence)
    }

    // MARK: Sequence

    private func startSequence() {
        isVisible = true

        // Layer 1: breathing glow loop
        withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
            bgPulse = true
        }
        // Layer 2: tick ring spin loop + egg bob loop
        withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
            tickSpin = true
        }
        withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
            eggBob = true
        }
        // Layer 2: the one-shot red→green sweep
        withAnimation(.easeInOut(duration: 2.0)) {
            ringFill = 1
        }
        // Layer 3: logo spring entrance (delayed)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(1.4)) {
            showLogo = true
        }

        // Single coordinator timer drives the designed exit at 2.7s
        coordinator = Timer.scheduledTimer(withTimeInterval: 2.7, repeats: false) { _ in
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            // hand off to the root after the exit animation
            Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { _ in
                isActive = false
            }
        }
    }

    private func stopSequence() {
        isVisible = false
        coordinator?.invalidate()
        coordinator = nil
        // reset every looping flag so nothing animates in the background
        bgPulse = false
        eggBob = false
        tickSpin = false
    }
}
