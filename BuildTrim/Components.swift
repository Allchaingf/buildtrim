//
//  Components.swift
//  BuildTrim — Eave Trim
//
//  Custom component library — buttons, cards, inputs, badges and the
//  signature animated "eave-wrap" illustration used on splash + onboarding.
//

import SwiftUI

// MARK: - Background

struct BTBackground: View {
    var body: some View {
        ZStack {
            BTGradient.background.ignoresSafeArea()
            // Soft structural glow top-left (rafters) + bottom (air).
            RadialGradient(gradient: Gradient(colors: [BTColor.rafter.opacity(0.16), .clear]),
                           center: .topLeading, startRadius: 10, endRadius: 420)
                .ignoresSafeArea()
            RadialGradient(gradient: Gradient(colors: [BTColor.airGlow, .clear]),
                           center: .bottomTrailing, startRadius: 10, endRadius: 380)
                .ignoresSafeArea()
        }
    }
}

// MARK: - Card

struct BTCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(BTGradient.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(BTColor.cardBorder, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 8)
    }
}

// MARK: - Buttons

struct BTPrimaryButton: View {
    let title: String
    var icon: String? = nil
    var fill: LinearGradient = BTGradient.primaryButton
    var textColor: Color = BTColor.bg
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.bold)
            }
            .font(.system(size: 16))
            .foregroundColor(textColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous).fill(fill)
            )
            .shadow(color: BTColor.orangeGlow, radius: 14, x: 0, y: 6)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = true } }
            .onEnded { _ in withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pressed = false } })
    }
}

struct BTSecondaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 7) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .font(.system(size: 15))
            .foregroundColor(BTColor.bg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(BTGradient.secondaryButton)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct BTGhostButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = BTColor.onDark
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .font(.system(size: 15))
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(tint.opacity(0.45), lineWidth: 1.2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Section label (on dark bg)

struct SectionLabel: View {
    let text: String
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 7) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(BTColor.primary)
            }
            Text(text.uppercased())
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(BTColor.onDarkMuted)
            Spacer()
        }
    }
}

// MARK: - Inputs (live on white cards)

struct BTTextField: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            TextField(placeholder, text: $text)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(BTColor.inkPrimary)
                .padding(.horizontal, 12).padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 11).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(BTColor.cardBorder, lineWidth: 1))
        }
    }
}

struct BTNumberField: View {
    let title: String
    @Binding var value: Double
    var unit: String = ""
    @State private var text: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            HStack {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(BTColor.inkPrimary)
                    .onChange(of: text) { newVal in
                        let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                        value = Double(cleaned) ?? 0
                    }
                if !unit.isEmpty {
                    Text(unit).font(.system(size: 13, weight: .semibold)).foregroundColor(BTColor.inkMuted)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 11).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 11).stroke(BTColor.cardBorder, lineWidth: 1))
        }
        .onAppear { syncFromValue() }
        .onChange(of: value) { newVal in
            // Keep text in sync when the model changes externally (e.g. Clear).
            let current = Double(text.replacingOccurrences(of: ",", with: ".")) ?? .nan
            if current != newVal { text = trim(newVal) }
        }
    }
    private func syncFromValue() { text = value == 0 ? "" : trim(value) }
    private func trim(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.2f", v)
    }
}

struct BTStepperField: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...99
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            HStack {
                Button(action: { if value > range.lowerBound { value -= 1 } }) {
                    Image(systemName: "minus").frame(width: 30, height: 30)
                        .background(Circle().fill(BTColor.cardBlue)).foregroundColor(BTColor.inkPrimary)
                }
                Text("\(value)").font(.system(size: 18, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                    .frame(minWidth: 44)
                Button(action: { if value < range.upperBound { value += 1 } }) {
                    Image(systemName: "plus").frame(width: 30, height: 30)
                        .background(Circle().fill(BTColor.primary)).foregroundColor(.white)
                }
                Spacer()
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

// MARK: - Segmented selector (custom)

struct BTSegmented<T: Hashable & Identifiable>: View {
    let title: String
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            }
            HStack(spacing: 6) {
                ForEach(options) { option in
                    let isSel = option == selection
                    Text(label(option))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(isSel ? BTColor.bg : BTColor.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 10).fill(Color.white)
                                if isSel { RoundedRectangle(cornerRadius: 10).fill(BTGradient.primaryButton) }
                            }
                        )
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(BTColor.cardBorder, lineWidth: isSel ? 0 : 1))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = option }
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                }
            }
        }
    }
}

// MARK: - Chip row (wraps)

struct BTChipPicker<T: Hashable & Identifiable>: View {
    let title: String
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            }
            FlexibleChips(options: options, selection: $selection, label: label, icon: icon)
        }
    }
}

struct FlexibleChips<T: Hashable & Identifiable>: View {
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil
    var body: some View {
        // Simple wrapping using a horizontally scrollable row keeps iOS-14 safe.
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options) { option in
                    let isSel = option == selection
                    HStack(spacing: 5) {
                        if let icon = icon { Image(systemName: icon(option)).font(.system(size: 12)) }
                        Text(label(option)).font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(isSel ? .white : BTColor.inkSecondary)
                    .padding(.horizontal, 13).padding(.vertical, 9)
                    .background(
                        ZStack {
                            Capsule().fill(Color.white)
                            if isSel { Capsule().fill(BTGradient.primaryButton) }
                        }
                    )
                    .overlay(Capsule().stroke(BTColor.cardBorder, lineWidth: isSel ? 0 : 1))
                    .onTapGesture {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selection = option }
                        UISelectionFeedbackGenerator().selectionChanged()
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }
}

// MARK: - Badges

struct StatusBadge: View {
    let status: RoofStatus
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.icon).font(.system(size: 10, weight: .bold))
            Text(status.rawValue).font(.system(size: 11, weight: .bold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(Capsule().fill(status.color))
    }
}

struct PriorityDot: View {
    let priority: Priority
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(priority.color).frame(width: 8, height: 8)
            Text(priority.rawValue).font(.system(size: 11, weight: .semibold)).foregroundColor(BTColor.onDarkMuted)
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var icon: String
    var tint: Color = BTColor.primary
    var body: some View {
        BTCard(padding: 13) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundColor(tint)
                Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(BTColor.inkPrimary)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(label).font(.system(size: 11, weight: .medium)).foregroundColor(BTColor.inkSecondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Readiness ring

struct ReadinessRing: View {
    let progress: Double      // 0...1
    var size: CGFloat = 64
    var lineWidth: CGFloat = 8
    var body: some View {
        ZStack {
            Circle().stroke(BTColor.cardBorder.opacity(0.4), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(ringColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(progress * 100))%")
                .font(.system(size: size * 0.26, weight: .heavy))
                .foregroundColor(BTColor.inkPrimary)
        }
        .frame(width: size, height: size)
    }
    private var ringColor: Color {
        switch progress {
        case ..<0.34: return BTColor.statusDefect
        case ..<0.67: return BTColor.secondary
        default:      return BTColor.statusOK
        }
    }
}

// MARK: - Toast overlay

struct ToastOverlay: View {
    let message: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(BTColor.statusOK)
            Text(message).font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Capsule().fill(BTColor.bgSoft))
        .overlay(Capsule().stroke(BTColor.statusOK.opacity(0.6), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 12, y: 6)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
}
