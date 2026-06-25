//
//  Screens_Material.swift
//  BuildTrim — Eave Trim
//
//  10 Material & Trim List · 11 Cost Estimate · 12 Layout Board ·
//  13 Install Sequence
//

import SwiftUI

// MARK: - 10 Material & Trim List

struct MaterialListView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    @State private var built = false

    var body: some View {
        BTScreen(title: "Material & Trim List", subtitle: "Full eaves trim material list.") {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary

            FieldCard(header: "Eaves take-off (incl. 10% waste)") {
                line("Fascia board", "\(s.fasciaBoards) × \(fmt(editor.roof.fasciaBoardSize))\(theme.unitLength)", "ruler.fill", BTColor.primary)
                line("Soffit board", "\(s.soffitBoards) board\(s.soffitBoards == 1 ? "" : "s") · \(fmt(s.soffitArea))\(theme.unitLength)²", "rectangle.grid.1x2.fill", BTColor.rafter)
                line("Bargeboard", "\(fmt(s.bargeboardLinear))\(theme.unitLength)", "triangle.fill", BTColor.secondary)
                line("Soffit vents", ventText(s), "wind", BTColor.airflow)
                line("Corners & joints", "\(s.cornersTotal) node\(s.cornersTotal == 1 ? "" : "s")", "square.on.square", BTColor.fixing)
                line("Fixings", "\(s.fixingsTotal) approx", "bolt.fill", BTColor.fixing)
                line("Gutter brackets", "\(s.bracketsTotal)", "drop.fill", BTColor.rafter)
            }

            if built {
                BTCard {
                    HStack { Image(systemName: "checkmark.circle.fill").foregroundColor(BTColor.statusOK)
                        Text("List built from the live take-off — ready for the merchant.")
                            .font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkPrimary) }
                }
            }

            ScreenActions(
                setTitle: "Build List", keepTitle: "Keep List",
                nextTitle: "Open Cost Estimate", nextDestination: CostEstimateView(roof: editor.roof),
                onSet: { withAnimation { built = true }; save("List built") },
                onKeep: { save("List kept") },
                onClear: { built = false },
                onNextTap: { save() }
            )
        }
    }
    private func ventText(_ s: EaveSummary) -> String {
        editor.roof.ventType == .soffitDiscs ? "\(s.discsNeeded) discs" : "\(fmt(editor.roof.eavesLength))\(theme.unitLength) \(editor.roof.ventType.rawValue.lowercased())"
    }
    private func line(_ t: String, _ v: String, _ icon: String, _ c: Color) -> some View {
        HStack(spacing: 12) {
            ZStack { RoundedRectangle(cornerRadius: 8).fill(BTColor.cardBlue).frame(width: 32, height: 32)
                Image(systemName: icon).font(.system(size: 13)).foregroundColor(c) }
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
            Spacer()
            Text(v).font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkSecondary)
        }
    }
    private func fmt(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 11 Cost Estimate

struct CostEstimateView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let currencies = ["$", "£", "€", "₽", "¥"]

    var body: some View {
        BTScreen(title: "Cost Estimate", subtitle: "Add up fascia, soffit and vents.") {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary

            BTCard {
                VStack(spacing: 10) {
                    Text("Estimated total")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                    Text(theme.money(s.estimatedCost))
                        .font(.system(size: 34, weight: .heavy, design: .rounded)).foregroundColor(BTColor.primary)
                    Text("incl. \(Int(editor.roof.contingencyPct))% contingency")
                        .font(.system(size: 11)).foregroundColor(BTColor.inkMuted)
                }.frame(maxWidth: .infinity)
            }

            FieldCard(header: "Breakdown") {
                InfoRow(label: "Fascia (\(s.fasciaBoards) boards)", value: theme.money(Double(s.fasciaBoards) * editor.roof.rateFasciaPerBoard))
                InfoRow(label: "Soffit (\(fmt(s.soffitArea)) \(theme.unitArea))", value: theme.money(s.soffitArea * editor.roof.rateSoffitPerSqm))
                InfoRow(label: "Bargeboard", value: theme.money(s.bargeboardLinear * editor.roof.rateBargePerMetre))
                InfoRow(label: "Vents", value: theme.money(editor.roof.eavesLength * editor.roof.rateVentPerMetre))
                InfoRow(label: "Labour (\(fmt(editor.roof.labourHours)) h)", value: theme.money(editor.roof.labourPerHour * editor.roof.labourHours))
            }

            FieldCard(header: "Rates") {
                HStack(spacing: 12) {
                    BTNumberField(title: "Fascia / board", value: $editor.roof.rateFasciaPerBoard, unit: theme.currencySymbol)
                    BTNumberField(title: "Soffit / \(theme.unitArea)", value: $editor.roof.rateSoffitPerSqm, unit: theme.currencySymbol)
                }
                HStack(spacing: 12) {
                    BTNumberField(title: "Barge / \(theme.unitLength)", value: $editor.roof.rateBargePerMetre, unit: theme.currencySymbol)
                    BTNumberField(title: "Vents / \(theme.unitLength)", value: $editor.roof.rateVentPerMetre, unit: theme.currencySymbol)
                }
                HStack(spacing: 12) {
                    BTNumberField(title: "Labour / h", value: $editor.roof.labourPerHour, unit: theme.currencySymbol)
                    BTNumberField(title: "Hours", value: $editor.roof.labourHours, unit: "h")
                }
                SliderField(title: "Contingency", value: $editor.roof.contingencyPct, range: 0...30, step: 1, unit: "%")
                StringChips(title: "Currency", options: currencies, selection: currencyBinding)
            }

            ScreenActions(
                setTitle: "Calculate Cost", keepTitle: "Keep Estimate",
                nextTitle: "Open Layout Board", nextDestination: LayoutBoardView(roof: editor.roof),
                onSet: { save("Cost calculated") },
                onKeep: { save("Estimate kept") },
                onClear: { editor.roof.labourHours = 8; editor.roof.contingencyPct = 10 },
                onNextTap: { save() }
            )
        }
    }
    private var currencyBinding: Binding<String> {
        Binding(get: { theme.currencySymbol }, set: { theme.currencySymbol = $0 })
    }
    private func fmt(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 12 Layout Board

struct LayoutBoardView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    struct ItemKind: Identifiable, Hashable { let id: String; let label: String; let icon: String; let color: Color }
    private let kinds: [ItemKind] = [
        ItemKind(id: "fascia", label: "Fascia", icon: "ruler.fill", color: BTColor.primary),
        ItemKind(id: "soffit", label: "Soffit", icon: "rectangle.grid.1x2.fill", color: BTColor.rafter),
        ItemKind(id: "vent", label: "Vent", icon: "wind", color: BTColor.airflow),
        ItemKind(id: "barge", label: "Barge", icon: "triangle.fill", color: BTColor.secondary),
        ItemKind(id: "corner", label: "Corner", icon: "square.on.square", color: BTColor.fixing)
    ]
    @State private var selectedKind = "fascia"
    @State private var snap = true

    var body: some View {
        BTScreen(title: "Layout Board", subtitle: "See the whole eaves run in one plan.") {
            ProjectHeader(roof: editor.roof)

            // Canvas
            BTCard(padding: 8) {
                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(BTColor.bgSoft)
                        if snap { gridLines(geo.size) }
                        ForEach(editor.roof.layoutItems) { item in
                            let kind = kinds.first { $0.id == item.kind } ?? kinds[0]
                            itemChip(item, kind, in: geo.size)
                        }
                        if editor.roof.layoutItems.isEmpty {
                            Text("Tap “Place Items”, then drag pieces into position")
                                .font(.system(size: 12)).foregroundColor(BTColor.onDarkMuted)
                        }
                    }
                }
                .frame(height: 240)
            }

            FieldCard(header: "Plan tools") {
                BTChipPicker(title: "Item", options: kinds, selection: kindBinding,
                             label: { $0.label }, icon: { $0.icon })
                Toggle(isOn: $snap) {
                    Text("Snap to grid").font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: BTColor.primary))
                VStack(alignment: .leading, spacing: 6) {
                    Text("Notes").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                    TextEditor(text: $editor.roof.notes).frame(height: 60).font(.system(size: 13))
                        .foregroundColor(BTColor.inkPrimary).padding(6)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(BTColor.cardBorder, lineWidth: 1))
                }
            }

            ScreenActions(
                setTitle: "Place Items", keepTitle: "Keep Layout",
                nextTitle: "Open Install Sequence", nextDestination: InstallSequenceView(roof: editor.roof),
                onSet: { placeItem() },
                onKeep: { save("Layout kept") },
                onClear: { editor.roof.layoutItems.removeAll() },
                onNextTap: { save() }
            )
        }
    }

    private var kindBinding: Binding<ItemKind> {
        Binding(get: { kinds.first { $0.id == selectedKind } ?? kinds[0] }, set: { selectedKind = $0.id })
    }

    private func gridLines(_ size: CGSize) -> some View {
        Path { p in
            let step: CGFloat = 28
            var x: CGFloat = 0
            while x < size.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: size.height)); x += step }
            var y: CGFloat = 0
            while y < size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y)); y += step }
        }.stroke(BTColor.rafter.opacity(0.12), lineWidth: 1)
    }

    private func itemChip(_ item: LayoutItem, _ kind: ItemKind, in size: CGSize) -> some View {
        HStack(spacing: 4) {
            Image(systemName: kind.icon).font(.system(size: 11))
            Text(kind.label).font(.system(size: 11, weight: .bold))
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(kind.color))
        .shadow(color: .black.opacity(0.3), radius: 3, y: 2)
        .position(x: CGFloat(item.x) * size.width, y: CGFloat(item.y) * size.height)
        .gesture(DragGesture().onChanged { value in
            guard let idx = editor.roof.layoutItems.firstIndex(where: { $0.id == item.id }) else { return }
            var nx = Double(value.location.x / max(size.width, 1))
            var ny = Double(value.location.y / max(size.height, 1))
            if snap { nx = (nx * 10).rounded() / 10; ny = (ny * 10).rounded() / 10 }
            editor.roof.layoutItems[idx].x = min(max(nx, 0.04), 0.96)
            editor.roof.layoutItems[idx].y = min(max(ny, 0.06), 0.94)
        })
        .onLongPressGesture { editor.roof.layoutItems.removeAll { $0.id == item.id } }
    }

    private func placeItem() {
        let kind = kinds.first { $0.id == selectedKind } ?? kinds[0]
        let count = editor.roof.layoutItems.count
        let item = LayoutItem(label: kind.label, kind: kind.id,
                              x: 0.2 + Double(count % 4) * 0.2, y: 0.3 + Double((count / 4) % 3) * 0.2)
        editor.roof.layoutItems.append(item)
        save("Item placed — drag to position, long-press to remove")
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 13 Install Sequence

struct InstallSequenceView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    var body: some View {
        BTScreen(title: "Install Sequence", subtitle: "Install in order, fascia before soffit.") {
            ProjectHeader(roof: editor.roof)

            let done = editor.roof.installSteps.filter { $0.done }.count
            let total = max(editor.roof.installSteps.count, 1)
            BTCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Progress").font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                        Spacer()
                        Text("\(done)/\(editor.roof.installSteps.count)").font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.primary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(BTColor.cardBorder).frame(height: 10)
                            Capsule().fill(BTGradient.primaryButton)
                                .frame(width: geo.size.width * CGFloat(done) / CGFloat(total), height: 10)
                        }
                    }.frame(height: 10)
                }
            }

            FieldCard(header: "Steps (fascia up before soffit in)") {
                ForEach(Array(editor.roof.installSteps.enumerated()), id: \.element.id) { idx, step in
                    Button(action: { editor.roof.installSteps[idx].done.toggle(); save() }) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle().fill(step.done ? BTColor.statusOK : BTColor.cardBlue).frame(width: 30, height: 30)
                                Image(systemName: step.done ? "checkmark" : "\(idx + 1).circle")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(step.done ? .white : BTColor.inkSecondary)
                            }
                            Text(step.title).font(.system(size: 14, weight: .semibold))
                                .foregroundColor(step.done ? BTColor.inkMuted : BTColor.inkPrimary)
                                .strikethrough(step.done)
                            Spacer()
                        }
                    }.buttonStyle(PlainButtonStyle())
                }
            }

            ScreenActions(
                setTitle: "Set Sequence", keepTitle: "Keep Sequence",
                nextTitle: "Open Defect Note", nextDestination: DefectNoteView(roof: editor.roof),
                onSet: {
                    if editor.roof.installSteps.isEmpty { editor.roof.installSteps = EaveEngine.defaultSequence() }
                    save("Sequence set")
                },
                onKeep: { save("Sequence kept") },
                onClear: { for i in editor.roof.installSteps.indices { editor.roof.installSteps[i].done = false } },
                onNextTap: { save() }
            )
        }
        .onAppear { if editor.roof.installSteps.isEmpty { editor.roof.installSteps = EaveEngine.defaultSequence() } }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}
