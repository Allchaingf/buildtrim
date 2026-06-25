//
//  Screens_Vent.swift
//  BuildTrim — Eave Trim
//
//  05 Ventilation 🔥 — soffit vent area vs roof area (the unique core) —
//  plus the Vents tab overview.
//

import SwiftUI

// MARK: - 05 Ventilation

struct VentilationView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    @State private var airLoop = false

    var body: some View {
        BTScreen(title: "Ventilation", subtitle: "Vent the soffit to the roof area.", hot: true) {
            ProjectHeader(roof: editor.roof)

            // Live wrap with airflow arrows
            EaveWrapView(wrap: 1, airProgress: airLoop ? 1 : 0, eavesType: editor.roof.eavesType, showVents: true)
                .frame(height: 160)
                .background(RoundedRectangle(cornerRadius: 18).fill(BTColor.bgSoft))
                .onAppear { withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) { airLoop = true } }
                .onDisappear { airLoop = false }

            ventGauge

            FieldCard(header: "Vent design (cold roof \(editor.summary.ventRatioText))") {
                BTChipPicker(title: "Vent Type", options: VentType.allCases, selection: $editor.roof.ventType,
                             label: { $0.rawValue }, icon: { $0.icon })
                BTNumberField(title: "Roof Area to ventilate", value: $editor.roof.roofArea, unit: theme.unitArea)
                if editor.roof.ventType == .soffitDiscs {
                    SliderField(title: "Disc spacing", value: $editor.roof.discSpacing, range: 0.2...1.0, step: 0.05, unit: theme.unitLength)
                }
                Toggle(isOn: $editor.roof.coldRoof) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cold roof").font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                        Text("Ventilated below the insulation").font(.system(size: 11)).foregroundColor(BTColor.inkSecondary)
                    }
                }.toggleStyle(SwitchToggleStyle(tint: BTColor.airflow))
            }

            ScreenActions(
                setTitle: "Set Ventilation", keepTitle: "Keep Ventilation",
                nextTitle: "Open Bargeboard & Verge", nextDestination: BargeboardView(roof: editor.roof),
                onSet: { applyVentStatus(); save("Ventilation set") },
                onKeep: { save("Ventilation kept") },
                onClear: { editor.roof.roofArea = 0; editor.roof.ventType = .continuousVent; editor.roof.coldRoof = true },
                onNextTap: { save() }
            )
        }
    }

    private var ventGauge: some View {
        let s = editor.summary
        let ratio = s.requiredVentArea > 0 ? min(s.providedVentArea / s.requiredVentArea, 1.4) : 0
        return BTCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(s.ventSufficient ? "Attic breathes" : "Not enough airflow",
                          systemImage: s.ventSufficient ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                    Spacer()
                    Text("\(Int((s.requiredVentArea > 0 ? s.providedVentArea / s.requiredVentArea : 0) * 100))%")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                }
                // Comparison bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(BTColor.cardBorder).frame(height: 14)
                        Capsule()
                            .fill(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                            .frame(width: geo.size.width * CGFloat(ratio / 1.4), height: 14)
                        // required marker at the (1.0/1.4) position
                        Rectangle().fill(BTColor.bg)
                            .frame(width: 2, height: 20)
                            .offset(x: geo.size.width * CGFloat(1.0 / 1.4))
                    }
                }
                .frame(height: 20)
                HStack {
                    InfoMini("Required", String(format: "%.0f cm²", s.requiredVentArea))
                    Spacer()
                    InfoMini("Provided", String(format: "%.0f cm²", s.providedVentArea))
                    if editor.roof.ventType == .soffitDiscs {
                        Spacer(); InfoMini("Discs", "\(s.discsNeeded)")
                    }
                }
                Text(s.ventSufficient
                     ? "Soffit vents meet the cold-roof rule for this roof area — no condensation trap."
                     : "Increase vent type, add discs or widen the soffit slot until the bar passes the marker.")
                    .font(.system(size: 11)).foregroundColor(BTColor.inkSecondary)
            }
        }
    }

    private func applyVentStatus() {
        if editor.summary.ventSufficient {
            if editor.roof.status != .defect { editor.roof.status = .ventilated }
        } else {
            if editor.roof.status == .ventilated { editor.roof.status = .attention }
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

struct InfoMini: View {
    let title: String; let value: String
    init(_ t: String, _ v: String) { title = t; value = v }
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 10)).foregroundColor(BTColor.inkMuted)
            Text(value).font(.system(size: 14, weight: .bold)).foregroundColor(BTColor.inkPrimary)
        }
    }
}

// MARK: - Vents tab

struct VentsTab: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        ZStack {
            BTBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    BTCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "wind").foregroundColor(BTColor.airflow).font(.system(size: 22))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Soffit Ventilation").font(.system(size: 17, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                                    Text("\(store.ventilatedCount) of \(store.roofs.count) roofs breathe")
                                        .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                                }
                                Spacer()
                            }
                            Text("Every cold roof needs soffit vents sized to the roof area, or the attic sweats and the timber rots. Open a roof to size its vents.")
                                .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                        }
                    }

                    if store.roofs.isEmpty {
                        EmptyTabState(icon: "wind", text: "Add a roof from the Roofs tab to plan its ventilation.")
                    } else {
                        SectionLabel(text: "Ventilation by Roof", icon: "list.bullet")
                        ForEach(store.roofs) { roof in
                            NavigationLink(destination: VentilationView(roof: roof)) {
                                ventRow(roof)
                            }.buttonStyle(PlainButtonStyle())
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 40)
            }
        }
        .navigationTitle("Vents")
    }

    private func ventRow(_ roof: RoofRecord) -> some View {
        let s = EaveEngine.summary(for: roof)
        let pct = s.requiredVentArea > 0 ? Int(min(s.providedVentArea / s.requiredVentArea, 1.4) * 100) : 0
        return BTCard {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(BTColor.cardBlue).frame(width: 44, height: 44)
                    Image(systemName: roof.ventType.icon).foregroundColor(BTColor.airflow)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(roof.title).font(.system(size: 15, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
                    Text("\(roof.ventType.rawValue) · \(pct)% of required").font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                }
                Spacer()
                Image(systemName: s.ventSufficient ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
                    .font(.system(size: 20))
            }
        }
    }
}

struct EmptyTabState: View {
    let icon: String; let text: String
    var body: some View {
        BTCard {
            VStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 34)).foregroundColor(BTColor.rafter)
                Text(text).font(.system(size: 13)).foregroundColor(BTColor.inkSecondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
        }
    }
}
