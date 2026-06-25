//
//  LaunchView.swift
//  BuildTrim — Eave Trim
//
//  Thematic splash. Three simultaneous layers:
//   1. Background gradient + glow shift (looping)
//   2. Midground eave-wrap: soffit + fascia wrap the eave, airflow arrows
//      rise through the vents (looping)
//   3. Foreground logo + title spring entrance
//  A single pair of cancellable work items coordinates the staged exit.
//

import SwiftUI

struct LaunchView: View {
    let onFinish: () -> Void

    // Looping layers
    @State private var isVisible = true
    @State private var bgShift = false
    @State private var airUp = false
    @State private var wrap: Double = 0

    // Foreground entrance
    @State private var logoIn = false
    @State private var titleIn = false

    // Designed exit
    @State private var exit = false

    // Single coordinator (cancellable)
    @State private var exitWork: DispatchWorkItem?
    @State private var finishWork: DispatchWorkItem?

    var body: some View {
        ZStack {
            // Layer 1 — background gradient + shifting glows
            BTColor.bg.ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [BTColor.rafter.opacity(bgShift ? 0.30 : 0.12), .clear]),
                           center: .top, startRadius: 20, endRadius: 460)
                .ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [BTColor.airGlow.opacity(bgShift ? 0.34 : 0.10), .clear]),
                           center: .bottom, startRadius: 20, endRadius: 420)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                // Layer 2 — eave wrap illustration
                EaveWrapView(wrap: wrap, airProgress: airUp ? 1 : 0, eavesType: .boxed)
                    .frame(width: 230, height: 230)
                    .scaleEffect(exit ? 1.5 : 1)
                    .opacity(exit ? 0 : 1)

                // Layer 3 — logo + title entrance
                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(BTGradient.primaryButton)
                                .frame(width: 46, height: 46)
                                .shadow(color: BTColor.orangeGlow, radius: 12)
                            Image(systemName: "house.fill")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(BTColor.bg)
                        }
                        Text("Build Trim")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .scaleEffect(logoIn ? 1 : 0.6)
                    .opacity(logoIn ? 1 : 0)

                    Text("Trim the eaves, let the roof breathe.")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(BTColor.onDarkMuted)
                        .opacity(titleIn ? 1 : 0)
                        .offset(y: titleIn ? 0 : 12)
                }
                .scaleEffect(exit ? 1.25 : 1)
                .opacity(exit ? 0 : 1)

                Spacer()

                // Looping airflow ticker at the foot
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Image(systemName: "wind")
                            .font(.system(size: 12))
                            .foregroundColor(BTColor.airflow)
                            .opacity(bgShift ? 1 : 0.3)
                            .animation(.easeInOut(duration: 0.8).repeatForever().delay(Double(i) * 0.2), value: bgShift)
                    }
                }
                .padding(.bottom, 40)
                .opacity(exit ? 0 : 1)
            }
        }
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    private func start() {
        isVisible = true
        // Phase 1 (0–0.6): background glow loop builds in
        withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { bgShift = true }
        // Phase 2 (0.5–1.4): eave wraps + air starts rising
        withAnimation(.spring(response: 0.9, dampingFraction: 0.7).delay(0.45)) { wrap = 1 }
        withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false).delay(0.6)) { airUp = true }
        // Phase 3 (1.4–2.2): logo + title spring entrance
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6).delay(1.35)) { logoIn = true }
        withAnimation(.easeOut(duration: 0.5).delay(1.7)) { titleIn = true }

        // Phase 4 (2.25–2.7): designed exit, then hand off
        let exitItem = DispatchWorkItem {
            guard isVisible else { return }
            withAnimation(.easeIn(duration: 0.45)) { exit = true }
            let finishItem = DispatchWorkItem { if isVisible { onFinish() } }
            finishWork = finishItem
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: finishItem)
        }
        exitWork = exitItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.25, execute: exitItem)
    }

    private func stop() {
        // Cancel coordinator + reset every looping flag to avoid leaks.
        isVisible = false
        exitWork?.cancel(); finishWork?.cancel()
        bgShift = false; airUp = false; wrap = 0
        logoIn = false; titleIn = false; exit = false
    }
}
