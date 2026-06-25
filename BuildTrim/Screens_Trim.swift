//
//  Screens_Trim.swift
//  BuildTrim — Eave Trim
//
//  03 Fascia Run · 04 Soffit Run · 06 Bargeboard & Verge ·
//  07 Corners & Joints · 08 Rafter End Prep · 09 Gutter Bracket Link
//

import SwiftUI

// MARK: - String chip picker (for preset text fields)

struct StringChips: View {
    let title: String
    let options: [String]
    @Binding var selection: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { opt in
                        let on = selection == opt
                        Text(opt).font(.system(size: 13, weight: .semibold))
                            .foregroundColor(on ? .white : BTColor.inkSecondary)
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(ZStack {
                                Capsule().fill(Color.white)
                                if on { Capsule().fill(BTGradient.primaryButton) }
                            })
                            .overlay(Capsule().stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
                            .onTapGesture {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = opt }
                                UISelectionFeedbackGenerator().selectionChanged()
                            }
                    }
                }
            }
        }
    }
}

// Slider field with a live read-out.
struct SliderField: View {
    let title: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var unit: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                Spacer()
                Text(String(format: value == value.rounded() ? "%.0f %@" : "%.1f %@", value, unit))
                    .font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.primary)
            }
            Slider(value: $value, in: range, step: step).accentColor(BTColor.primary)
        }
    }
}

// MARK: - 03 Fascia Run 🔥

struct FasciaRunView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    var body: some View {
        BTScreen(title: "Fascia Run", subtitle: "Run the fascia along the eaves.", hot: true) {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary
            ResultStrip(items: [
                ("Fascia run", String(format: "%.1f%@", s.fasciaLinear, theme.unitLength)),
                ("Boards", "\(s.fasciaBoards)"),
                ("Joints", "\(editor.roof.fasciaJoints)")
            ], tint: BTColor.primary)

            FieldCard(header: "Lobing & Lengths") {
                BTNumberField(title: "Fascia Lengths (0 = use eaves run)", value: $editor.roof.fasciaLength, unit: theme.unitLength)
                BTNumberField(title: "Board Size", value: $editor.roof.fasciaBoardSize, unit: theme.unitLength)
                BTStepperField(title: "Joints", value: $editor.roof.fasciaJoints, range: 0...50)
                Toggle(isOn: $editor.roof.overRafterEnds) {
                    Text("Fix over rafter ends").font(.system(size: 14, weight: .semibold)).foregroundColor(BTColor.inkPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: BTColor.primary))
            }

            ScreenActions(
                setTitle: "Set Fascia", keepTitle: "Keep Fascia",
                nextTitle: "Open Soffit Run", nextDestination: SoffitRunView(roof: editor.roof),
                onSet: { if editor.roof.status == .planning { editor.roof.status = .inProgress }; save("Fascia set") },
                onKeep: { save("Fascia kept") },
                onClear: { editor.roof.fasciaLength = 0; editor.roof.fasciaJoints = 0; editor.roof.fasciaBoardSize = 3.6 },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 04 Soffit Run 🔥

struct SoffitRunView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let boards = ["Vented uPVC", "Solid uPVC", "Timber", "Fibre Cement"]

    var body: some View {
        BTScreen(title: "Soffit Run", subtitle: "Run the soffit under the eaves.", hot: true) {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary
            ResultStrip(items: [
                ("Soffit area", String(format: "%.1f%@²", s.soffitArea, theme.unitLength)),
                ("Boards", "\(s.soffitBoards)"),
                ("Fixings", "\(editor.roof.soffitFixings)")
            ], tint: BTColor.rafter)

            FieldCard(header: "Soffit board") {
                HStack(spacing: 12) {
                    BTNumberField(title: "Soffit Width", value: $editor.roof.soffitWidth, unit: theme.unitLength)
                    BTNumberField(title: "Length (0 = eaves)", value: $editor.roof.soffitLength, unit: theme.unitLength)
                }
                StringChips(title: "Board Type", options: boards, selection: $editor.roof.soffitBoardType)
                BTStepperField(title: "Fixings", value: $editor.roof.soffitFixings, range: 0...500)
            }

            ScreenActions(
                setTitle: "Set Soffit", keepTitle: "Keep Soffit",
                nextTitle: "Open Ventilation", nextDestination: VentilationView(roof: editor.roof),
                onSet: { save("Soffit set") },
                onKeep: { save("Soffit kept") },
                onClear: { editor.roof.soffitWidth = 0.3; editor.roof.soffitLength = 0; editor.roof.soffitFixings = 0 },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 06 Bargeboard & Verge

struct BargeboardView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let finishes = ["Woodgrain", "White", "Black", "Anthracite"]

    var body: some View {
        BTScreen(title: "Bargeboard & Verge", subtitle: "Add the bargeboard at the gable.") {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary
            ResultStrip(items: [
                ("Bargeboard", String(format: "%.1f%@", s.bargeboardLinear, theme.unitLength)),
                ("Verge run", String(format: "%.1f%@", editor.roof.vergeLength, theme.unitLength)),
                ("Fixings", "\(editor.roof.bargeFixings)")
            ], tint: BTColor.secondary)

            FieldCard(header: "Gable trim") {
                BTNumberField(title: "Bargeboard Length (0 = verge)", value: $editor.roof.bargeboardLength, unit: theme.unitLength)
                BTNumberField(title: "Verge Length", value: $editor.roof.vergeLength, unit: theme.unitLength)
                StringChips(title: "Finish", options: finishes, selection: $editor.roof.bargeFinish)
                BTStepperField(title: "Fixings", value: $editor.roof.bargeFixings, range: 0...500)
            }

            ScreenActions(
                setTitle: "Set Bargeboard", keepTitle: "Keep Bargeboard",
                nextTitle: "Open Corners & Joints", nextDestination: CornersJointsView(roof: editor.roof),
                onSet: { save("Bargeboard set") },
                onKeep: { save("Bargeboard kept") },
                onClear: { editor.roof.bargeboardLength = 0; editor.roof.bargeFixings = 0 },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 07 Corners & Joints

struct CornersJointsView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }

    var body: some View {
        BTScreen(title: "Corners & Joints", subtitle: "Set corners and joint trims.") {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary
            ResultStrip(items: [
                ("Corners", "\(editor.roof.externalCorners + editor.roof.internalCorners)"),
                ("Joint trims", "\(editor.roof.jointTrims)"),
                ("Total nodes", "\(s.cornersTotal)")
            ], tint: BTColor.fixing)

            FieldCard(header: "Angles & compensation") {
                BTStepperField(title: "External Corners", value: $editor.roof.externalCorners, range: 0...40)
                BTStepperField(title: "Internal Corners", value: $editor.roof.internalCorners, range: 0...40)
                BTStepperField(title: "Joint Trims", value: $editor.roof.jointTrims, range: 0...80)
                SliderField(title: "Expansion gap", value: $editor.roof.expansionGap, range: 0...12, step: 0.5, unit: "mm")
                Text("Leave the expansion gap so uPVC trim can move with heat — too tight and the joints buckle.")
                    .font(.system(size: 11)).foregroundColor(BTColor.inkSecondary)
            }

            ScreenActions(
                setTitle: "Set Corners", keepTitle: "Keep Corners",
                nextTitle: "Open Rafter End Prep", nextDestination: RafterEndPrepView(roof: editor.roof),
                onSet: { save("Corners set") },
                onKeep: { save("Corners kept") },
                onClear: { editor.roof.externalCorners = 4; editor.roof.internalCorners = 0; editor.roof.jointTrims = 0; editor.roof.expansionGap = 5 },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 08 Rafter End Prep

struct RafterEndPrepView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let cuts = ["Trim square", "Cut back & splice", "Sister rafter", "Replace end"]
    private let aligns = ["Stringline", "Laser level", "Chalk line"]
    private let fixings = ["Twin-thread screw", "Polytop nail", "Ring-shank nail"]

    var body: some View {
        BTScreen(title: "Rafter End Prep", subtitle: "Prep the rafter ends for fascia.") {
            ProjectHeader(roof: editor.roof)

            FieldCard(header: "Get the ends true") {
                StringChips(title: "Cut / Repair", options: cuts, selection: $editor.roof.rafterCutRepair)
                StringChips(title: "Alignment", options: aligns, selection: $editor.roof.rafterAlignment)
                StringChips(title: "Fascia Fixing", options: fixings, selection: $editor.roof.fasciaFixing)
                SliderField(title: "Tilt (fascia kick-out)", value: $editor.roof.rafterTilt, range: 0...15, step: 0.5, unit: "°")
                Text("A small forward tilt throws drips clear of the wall — but keep the fascia line straight to the string.")
                    .font(.system(size: 11)).foregroundColor(BTColor.inkSecondary)
            }

            ScreenActions(
                setTitle: "Set Prep", keepTitle: "Keep Prep",
                nextTitle: "Open Gutter Bracket Link", nextDestination: GutterBracketView(roof: editor.roof),
                onSet: { save("Prep set") },
                onKeep: { save("Prep kept") },
                onClear: { editor.roof.rafterCutRepair = "Trim square"; editor.roof.rafterAlignment = "Stringline"; editor.roof.fasciaFixing = "Twin-thread screw"; editor.roof.rafterTilt = 0 },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}

// MARK: - 09 Gutter Bracket Link

struct GutterBracketView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @StateObject private var editor: RoofEditorViewModel
    init(roof: RoofRecord) { _editor = StateObject(wrappedValue: RoofEditorViewModel(roof)) }
    private let strengths = ["16mm board", "18mm board", "Double board", "Timber sub-fascia"]

    var body: some View {
        BTScreen(title: "Gutter Bracket Link", subtitle: "Align gutter brackets on the fascia.") {
            ProjectHeader(roof: editor.roof)
            let s = editor.summary
            ResultStrip(items: [
                ("Brackets", "\(s.bracketsTotal)"),
                ("Spacing", String(format: "%.2f%@", editor.roof.bracketSpacing, theme.unitLength)),
                ("Fall", String(format: "%.0fmm/m", editor.roof.gutterFall))
            ], tint: BTColor.rafter)

            FieldCard(header: "Bracket line under fall") {
                SliderField(title: "Bracket Spacing", value: $editor.roof.bracketSpacing, range: 0.4...1.2, step: 0.05, unit: theme.unitLength)
                StringChips(title: "Fascia Strength", options: strengths, selection: $editor.roof.fasciaStrength)
                SliderField(title: "Gutter Fall", value: $editor.roof.gutterFall, range: 1...10, step: 0.5, unit: "mm/m")
                Text("Brackets within 150 mm of joints and outlets; drop the line evenly so water runs to the downpipe.")
                    .font(.system(size: 11)).foregroundColor(BTColor.inkSecondary)
            }

            ScreenActions(
                setTitle: "Set Brackets", keepTitle: "Keep Brackets",
                nextTitle: "Open Material List", nextDestination: MaterialListView(roof: editor.roof),
                onSet: { save("Brackets set") },
                onKeep: { save("Brackets kept") },
                onClear: { editor.roof.bracketSpacing = 0.8; editor.roof.gutterFall = 3; editor.roof.fasciaStrength = "18mm board" },
                onNextTap: { save() }
            )
        }
    }
    private func save(_ m: String = "Saved") { store.update(editor.roof); store.flash(m) }
}
