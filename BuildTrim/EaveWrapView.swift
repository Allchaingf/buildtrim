//
//  EaveWrapView.swift
//  BuildTrim — Eave Trim
//
//  The signature illustration: a cross-section of an eave where the soffit
//  and fascia "wrap" the overhang and cyan airflow arrows rise through the
//  soffit vents into the attic. Pure function of `wrap` + `airProgress`
//  so the parent can drive and cleanly reset every animation flag.
//

import SwiftUI

struct EaveWrapView: View {
    /// 0 → bare rafter, 1 → fully wrapped soffit + fascia.
    var wrap: Double = 1
    /// 0…1 continuous loop value used to drive the rising air arrows.
    var airProgress: Double = 0
    /// Eaves type changes the soffit node geometry.
    var eavesType: EavesType = .boxed
    var showVents: Bool = true

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            let ox = (geo.size.width - s) / 2
            let oy = (geo.size.height - s) / 2

            ZStack {
                // --- Sky / attic glow behind ---
                Path { p in
                    p.move(to: pt(0.95, 0.10, s, ox, oy))
                    p.addLine(to: pt(0.74, 0.30, s, ox, oy))
                    p.addLine(to: pt(0.74, 0.62, s, ox, oy))
                    p.addLine(to: pt(0.20, 0.62, s, ox, oy))
                    p.addLine(to: pt(0.18, 0.46, s, ox, oy))
                    p.closeSubpath()
                }
                .fill(BTColor.rafter.opacity(0.12))

                // --- Roof deck / rafter (blue) ---
                roofDeck(s, ox, oy)

                // --- Wall (house) on the right ---
                Rectangle()
                    .fill(BTColor.bgSoft)
                    .frame(width: s * 0.05, height: s * 0.46)
                    .position(pt(0.765, 0.71, s, ox, oy))
                    .overlay(
                        Rectangle().stroke(BTColor.rafter.opacity(0.3), lineWidth: 1)
                            .frame(width: s * 0.05, height: s * 0.46)
                            .position(pt(0.765, 0.71, s, ox, oy))
                    )

                // --- Airflow arrows rising through vents into attic ---
                if showVents {
                    airArrows(s, ox, oy)
                        .opacity(wrap > 0.35 ? 1 : 0)
                }

                // --- Soffit board (wraps from wall outward) ---
                soffitBoard(s, ox, oy)

                // --- Fascia board (wraps down the eave front) ---
                fasciaBoard(s, ox, oy)

                // --- Gutter bracket hint on fascia ---
                if wrap > 0.85 {
                    Circle()
                        .fill(BTColor.fixing)
                        .frame(width: s * 0.022, height: s * 0.022)
                        .position(pt(0.175, 0.545, s, ox, oy))
                        .shadow(color: BTColor.orangeGlow, radius: 4)
                }
            }
        }
    }

    // MARK: Pieces

    private func roofDeck(_ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> some View {
        Path { p in
            p.move(to: pt(0.95, 0.10, s, ox, oy))
            p.addLine(to: pt(0.18, 0.46, s, ox, oy))
            p.addLine(to: pt(0.21, 0.52, s, ox, oy))
            p.addLine(to: pt(0.97, 0.16, s, ox, oy))
            p.closeSubpath()
        }
        .fill(LinearGradient(gradient: Gradient(colors: [BTColor.rafter, BTColor.rafter.opacity(0.7)]),
                             startPoint: .topTrailing, endPoint: .bottomLeading))
        .shadow(color: BTColor.rafter.opacity(0.4), radius: 6)
    }

    private func fasciaBoard(_ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> some View {
        // Vertical board hanging at the rafter end; grows downward with wrap.
        let topY = 0.455
        let fullH = 0.135
        let h = fullH * wrap
        return RoundedRectangle(cornerRadius: s * 0.008)
            .fill(BTGradient.card)
            .frame(width: s * 0.05, height: s * CGFloat(h))
            .overlay(
                RoundedRectangle(cornerRadius: s * 0.008)
                    .stroke(BTColor.cardBorder, lineWidth: 1)
                    .frame(width: s * 0.05, height: s * CGFloat(h))
            )
            .position(pt(0.175, topY + h / 2, s, ox, oy))
            .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
    }

    private func soffitBoard(_ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> some View {
        // Horizontal board from wall to fascia; grows outward with wrap.
        let wallX = 0.745
        let fasciaX = 0.20
        let fullW = wallX - fasciaX
        let w = fullW * wrap
        let y = eavesType == .open ? 0.585 : 0.60
        // Boxed/flush = level soffit; open = slight slope (rotate).
        let rot: Double = eavesType == .open ? -10 : 0
        return RoundedRectangle(cornerRadius: s * 0.006)
            .fill(BTColor.board)
            .frame(width: s * CGFloat(w), height: s * 0.045)
            .overlay(ventSlots(s, w))
            .overlay(
                RoundedRectangle(cornerRadius: s * 0.006)
                    .stroke(BTColor.cardBorder, lineWidth: 1)
                    .frame(width: s * CGFloat(w), height: s * 0.045)
            )
            .rotationEffect(.degrees(rot), anchor: .trailing)
            .position(pt(wallX - w / 2, y, s, ox, oy))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
    }

    private func ventSlots(_ s: CGFloat, _ w: Double) -> some View {
        HStack(spacing: s * 0.018) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 1)
                    .fill(BTColor.airflow.opacity(showVents && wrap > 0.5 ? 0.9 : 0))
                    .frame(width: s * 0.01, height: s * 0.024)
            }
        }
        .opacity(w > 0.2 ? 1 : 0)
    }

    private func airArrows(_ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> some View {
        ZStack {
            ForEach(0..<4, id: \.self) { i in
                let phase = Double(i) / 4.0
                let local = frac(airProgress + phase)
                let baseY = 0.60
                let travel = 0.26
                let y = baseY - travel * local
                let opacity = arrowOpacity(local)
                Image(systemName: "arrow.up")
                    .font(.system(size: s * 0.05, weight: .bold))
                    .foregroundColor(BTColor.airflow)
                    .opacity(opacity)
                    .position(pt(0.30 + Double(i) * 0.11, y, s, ox, oy))
                    .shadow(color: BTColor.airGlow, radius: 4)
            }
        }
    }

    private func arrowOpacity(_ local: Double) -> Double {
        if local < 0.15 { return local / 0.15 }
        if local > 0.75 { return max(0, (1 - local) / 0.25) }
        return 1
    }

    private func frac(_ v: Double) -> Double { v - floor(v) }

    private func pt(_ x: Double, _ y: Double, _ s: CGFloat, _ ox: CGFloat, _ oy: CGFloat) -> CGPoint {
        CGPoint(x: ox + CGFloat(x) * s, y: oy + CGFloat(y) * s)
    }
}
