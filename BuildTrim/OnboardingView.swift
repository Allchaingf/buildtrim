//
//  OnboardingView.swift
//  BuildTrim — Eave Trim
//
//  Four "eave-wrap" onboarding screens. Each has a unique illustrated scene
//  and a distinct interactive element (tap → drag → scrub slider → long-press).
//  Choices feed an OnboardingViewModel that builds the first roof record.
//

import SwiftUI
import Combine

// MARK: - View model

final class OnboardingViewModel: ObservableObject {
    // O1
    @Published var eavesType: EavesType = .boxed
    @Published var useFrequency: String = "Regular"
    @Published var startMode: String = "Guided"
    // O2
    @Published var eavesLength: Double = 16
    @Published var vergeLength: Double = 11
    @Published var geometry: RoofGeometry = .medium
    // O3
    @Published var fasciaBoard: Double = 3.6
    @Published var soffitBoard: Double = 0.3
    @Published var ventType: VentType = .continuousVent
    @Published var ventArea: Double = 72
    // O4
    @Published var roofTitle: String = ""
    @Published var priority: Priority = .normal
    @Published var date = Date()
    @Published var photoName: String?

    func makeRoof(useSample: Bool) -> RoofRecord {
        if useSample { return RoofRecord.sample() }
        var r = RoofRecord()
        r.title = roofTitle.isEmpty ? "Eaves Run" : roofTitle
        r.eavesType = eavesType
        r.geometry = geometry
        r.eavesLength = eavesLength
        r.vergeLength = vergeLength
        r.fasciaBoardSize = fasciaBoard
        r.soffitWidth = soffitBoard
        r.ventType = ventType
        r.roofArea = ventArea
        r.bargeboardLength = vergeLength
        r.priority = priority
        r.date = date
        r.photoName = photoName
        r.status = .inProgress
        r.installSteps = EaveEngine.defaultSequence()
        return r
    }
}

// MARK: - Container

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("defaultEavesType") private var defaultEavesType = EavesType.boxed.rawValue

    @StateObject private var vm = OnboardingViewModel()
    @State private var page = 0

    var body: some View {
        ZStack {
            BTBackground()
            VStack(spacing: 0) {
                // Top bar: progress dots + Skip
                HStack {
                    HStack(spacing: 7) {
                        ForEach(0..<4, id: \.self) { i in
                            Capsule()
                                .fill(i == page ? BTColor.primary : BTColor.onDarkMuted.opacity(0.35))
                                .frame(width: i == page ? 22 : 8, height: 8)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                        }
                    }
                    Spacer()
                    Button("Skip") { finish(useSample: false, startEmpty: true) }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(BTColor.onDarkMuted)
                }
                .padding(.horizontal, 22).padding(.top, 14)

                TabView(selection: $page) {
                    O1Entry(vm: vm).tag(0)
                    O2Perimeter(vm: vm).tag(1)
                    O3Ventilation(vm: vm).tag(2)
                    O4FirstRecord(vm: vm, onCreate: { sample, empty in
                        finish(useSample: sample, startEmpty: empty)
                    }).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // Bottom nav
                HStack(spacing: 12) {
                    if page > 0 {
                        BTGhostButton(title: "Back", icon: "chevron.left") {
                            withAnimation { page -= 1 }
                        }
                    }
                    if page < 3 {
                        BTPrimaryButton(title: primaryTitle, icon: "chevron.right") {
                            withAnimation { page += 1 }
                        }
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 18)
            }
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Enter \(vm.eavesType.rawValue)"
        case 1: return "Set Lengths"
        case 2: return "Set Trim & Vents"
        default: return "Next"
        }
    }

    private func finish(useSample: Bool, startEmpty: Bool) {
        defaultEavesType = vm.eavesType.rawValue
        if !startEmpty {
            let roof = vm.makeRoof(useSample: useSample)
            store.addRoof(roof)
        }
        hasCompletedOnboarding = true
    }
}

// MARK: - O1 · Eave Trim Entry (tap-to-change)

struct O1Entry: View {
    @ObservedObject var vm: OnboardingViewModel
    @State private var burst = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                ZStack {
                    Circle().fill(BTColor.rafter.opacity(0.12)).frame(width: 250, height: 250)
                    EaveWrapView(wrap: 1, airProgress: 0, eavesType: vm.eavesType, showVents: false)
                        .frame(width: 230, height: 230)
                        .scaleEffect(burst ? 1.06 : 1)
                    // Tap hint
                    if burst {
                        ForEach(0..<8, id: \.self) { i in
                            Circle().fill(BTColor.primary)
                                .frame(width: 7, height: 7)
                                .offset(x: cos(Double(i) / 8 * 2 * .pi) * 120,
                                        y: sin(Double(i) / 8 * 2 * .pi) * 120)
                                .opacity(burst ? 0 : 1)
                        }
                    }
                }
                .onTapGesture {
                    cycleType()
                }

                Text("Tap the eave to switch the node")
                    .font(.system(size: 12)).foregroundColor(BTColor.onDarkMuted)

                header("Eave Trim Entry", "Turn the eaves into a clear trim plan.")

                BTCard {
                    VStack(spacing: 16) {
                        BTSegmented(title: "Eaves Type", options: EavesType.allCases,
                                    selection: $vm.eavesType) { $0.rawValue }
                        Text(vm.eavesType.detail)
                            .font(.system(size: 12)).foregroundColor(BTColor.inkSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        BTChipPicker(title: "Use Frequency",
                                     options: FreqOption.all, selection: freqBinding) { $0.name }
                        BTChipPicker(title: "Start Mode",
                                     options: ModeOption.all, selection: modeBinding) { $0.name }
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.bottom, 20)
        }
    }

    private func cycleType() {
        let all = EavesType.allCases
        if let idx = all.firstIndex(of: vm.eavesType) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                vm.eavesType = all[(idx + 1) % all.count]
                burst = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation(.easeOut(duration: 0.3)) { burst = false }
            }
        }
    }

    // Lightweight option types for chips
    struct FreqOption: Identifiable, Hashable { let id: Int; let name: String
        static let all = [FreqOption(id: 0, name: "Occasional"), FreqOption(id: 1, name: "Regular"), FreqOption(id: 2, name: "Pro Crew")] }
    struct ModeOption: Identifiable, Hashable { let id: Int; let name: String
        static let all = [ModeOption(id: 0, name: "Guided"), ModeOption(id: 1, name: "Quick")] }

    private var freqBinding: Binding<FreqOption> {
        Binding(get: { FreqOption.all.first { $0.name == vm.useFrequency } ?? FreqOption.all[1] },
                set: { vm.useFrequency = $0.name })
    }
    private var modeBinding: Binding<ModeOption> {
        Binding(get: { ModeOption.all.first { $0.name == vm.startMode } ?? ModeOption.all[0] },
                set: { vm.startMode = $0.name })
    }
}

// MARK: - O2 · Perimeter Lengths (drag gesture)

struct O2Perimeter: View {
    @ObservedObject var vm: OnboardingViewModel
    @State private var knobX: CGFloat = 0
    private let trackRange: ClosedRange<Double> = 0...30

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Perimeter outline that fills as eaves length grows
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(BTColor.rafter.opacity(0.4), style: StrokeStyle(lineWidth: 3, dash: [6, 5]))
                        .frame(height: 150)
                    RoundedRectangle(cornerRadius: 18)
                        .trim(from: 0, to: CGFloat(min(vm.eavesLength / 30, 1)))
                        .stroke(BTColor.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(height: 150)
                    VStack(spacing: 4) {
                        Text(String(format: "%.1f m", vm.eavesLength))
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("eaves perimeter").font(.system(size: 12)).foregroundColor(BTColor.onDarkMuted)
                        liveCount
                    }
                }
                .padding(.horizontal, 22)

                // Drag track
                GeometryReader { geo in
                    let w = geo.size.width - 36
                    ZStack(alignment: .leading) {
                        Capsule().fill(BTColor.bgSoft).frame(height: 10)
                        Capsule().fill(BTGradient.primaryButton).frame(width: max(18, knobX), height: 10)
                        Circle().fill(.white).frame(width: 28, height: 28)
                            .shadow(color: BTColor.orangeGlow, radius: 8)
                            .overlay(Image(systemName: "ruler").font(.system(size: 12, weight: .bold)).foregroundColor(BTColor.primary))
                            .offset(x: knobX - 14)
                            .gesture(DragGesture().onChanged { value in
                                let x = min(max(0, value.location.x - 18), w)
                                knobX = x
                                vm.eavesLength = trackRange.lowerBound + Double(x / w) * (trackRange.upperBound - trackRange.lowerBound)
                            })
                    }
                    .padding(.horizontal, 18)
                    .onAppear {
                        knobX = CGFloat(vm.eavesLength / 30) * w
                    }
                }
                .frame(height: 36)
                .padding(.horizontal, 22)

                Text("Drag the ruler to set the eaves run")
                    .font(.system(size: 12)).foregroundColor(BTColor.onDarkMuted)

                header("Perimeter Lengths", "Set the eaves and verge lengths.")

                BTCard {
                    VStack(spacing: 16) {
                        BTNumberField(title: "Eaves Length", value: $vm.eavesLength, unit: "m")
                        BTNumberField(title: "Verge Length", value: $vm.vergeLength, unit: "m")
                        BTSegmented(title: "Roof Type (size)", options: RoofGeometry.allCases,
                                    selection: $vm.geometry) { $0.rawValue }
                        UnitsRow()
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.bottom, 20)
        }
    }

    private var liveCount: some View {
        let s = EaveEngine.summary(for: previewRoof)
        return HStack(spacing: 14) {
            mini("Fascia", "\(s.fasciaBoards) bds")
            mini("Soffit", "\(s.soffitBoards) bds")
        }
    }
    private var previewRoof: RoofRecord {
        var r = RoofRecord(); r.eavesLength = vm.eavesLength; r.vergeLength = vm.vergeLength
        r.fasciaBoardSize = vm.fasciaBoard; r.soffitWidth = vm.soffitBoard; return r
    }
    private func mini(_ t: String, _ v: String) -> some View {
        HStack(spacing: 4) {
            Text(t).font(.system(size: 11)).foregroundColor(BTColor.onDarkMuted)
            Text(v).font(.system(size: 12, weight: .bold)).foregroundColor(BTColor.secondary)
        }
    }
}

struct UnitsRow: View {
    @EnvironmentObject var theme: ThemeManager
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Units").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
            HStack(spacing: 6) {
                unitBtn("Metric (m)", !theme.useImperial) { theme.useImperial = false }
                unitBtn("Imperial (ft)", theme.useImperial) { theme.useImperial = true }
            }
        }
    }
    private func unitBtn(_ t: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Text(t).font(.system(size: 13, weight: .semibold))
            .foregroundColor(on ? BTColor.bg : BTColor.inkSecondary)
            .frame(maxWidth: .infinity).padding(.vertical, 9)
            .background(ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Color.white)
                if on { RoundedRectangle(cornerRadius: 10).fill(BTGradient.secondaryButton) }
            })
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(BTColor.cardBorder, lineWidth: on ? 0 : 1))
            .onTapGesture(perform: act)
    }
}

// MARK: - O3 · Trim & Ventilation (scrub slider)

struct O3Ventilation: View {
    @ObservedObject var vm: OnboardingViewModel
    @State private var airLoop = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                EaveWrapView(wrap: 1, airProgress: airLoop ? 1 : 0,
                             eavesType: vm.eavesType, showVents: true)
                    .frame(width: 230, height: 220)
                    .onAppear {
                        withAnimation(.linear(duration: 1.8).repeatForever(autoreverses: false)) { airLoop = true }
                    }
                    .onDisappear { airLoop = false }

                ventResult

                header("Trim & Ventilation", "Wrap the trim and add vents.")

                BTCard {
                    VStack(spacing: 16) {
                        BTChipPicker(title: "Vent Type", options: VentType.allCases,
                                     selection: $vm.ventType, label: { $0.rawValue }, icon: { $0.icon })
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Roof Area to Vent").font(.system(size: 12, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
                                Spacer()
                                Text(String(format: "%.0f m²", vm.ventArea))
                                    .font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.primary)
                            }
                            Slider(value: $vm.ventArea, in: 10...200, step: 1)
                                .accentColor(BTColor.primary)
                        }
                        BTNumberField(title: "Fascia Board length", value: $vm.fasciaBoard, unit: "m")
                        BTNumberField(title: "Soffit Board width", value: $vm.soffitBoard, unit: "m")
                    }
                }
                .padding(.horizontal, 22)
            }
            .padding(.bottom, 20)
        }
    }

    private var ventResult: some View {
        var r = RoofRecord(); r.eavesLength = vm.eavesLength; r.ventType = vm.ventType; r.roofArea = vm.ventArea
        let s = EaveEngine.summary(for: r)
        return HStack(spacing: 8) {
            Image(systemName: s.ventSufficient ? "wind" : "wind.slash")
                .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.statusWarn)
            Text(s.ventSufficient ? "Attic breathes — vents OK" : "Scrub up the roof area to test airflow")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(s.ventSufficient ? BTColor.statusOK : BTColor.onDarkMuted)
        }
    }
}

// MARK: - O4 · First Roof Record (long-press to seal)

struct O4FirstRecord: View {
    @ObservedObject var vm: OnboardingViewModel
    let onCreate: (_ sample: Bool, _ empty: Bool) -> Void

    @State private var showPicker = false
    @State private var sealed = false
    @State private var sealProgress: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Record card preview with a long-press "seal" stamp
                ZStack {
                    BTCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "house.fill").foregroundColor(BTColor.primary)
                                Text(vm.roofTitle.isEmpty ? "Eaves Run" : vm.roofTitle)
                                    .font(.system(size: 17, weight: .bold)).foregroundColor(BTColor.inkPrimary)
                                Spacer()
                                PriorityDotInk(priority: vm.priority)
                            }
                            Divider()
                            HStack(spacing: 16) {
                                previewStat("\(Int(vm.eavesLength)) m", "Eaves")
                                previewStat(vm.eavesType.rawValue, "Type")
                                previewStat(vm.ventType.rawValue, "Vent")
                            }
                        }
                    }
                    if sealed {
                        Text("SEALED")
                            .font(.system(size: 26, weight: .heavy))
                            .foregroundColor(BTColor.statusOK)
                            .rotationEffect(.degrees(-12))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(BTColor.statusOK, lineWidth: 3).padding(-6))
                            .scaleEffect(sealed ? 1 : 1.6).opacity(sealed ? 1 : 0)
                    }
                }
                .padding(.horizontal, 22)

                // Long-press progress
                ZStack {
                    Capsule().fill(BTColor.bgSoft).frame(height: 6)
                    Capsule().fill(BTGradient.secondaryButton).frame(width: sealProgress * 200, height: 6)
                }
                .frame(width: 200)
                Text(sealed ? "Sealed — ready to create" : "Press & hold the card to seal it")
                    .font(.system(size: 12)).foregroundColor(BTColor.onDarkMuted)

                header("First Roof Record", "Create one eaves run now or start empty.")

                BTCard {
                    VStack(spacing: 16) {
                        BTTextField(title: "Roof Title", text: $vm.roofTitle, placeholder: "e.g. North gable eaves")
                        HStack(spacing: 12) {
                            Button(action: { showPicker = true }) {
                                HStack { Image(systemName: vm.photoName == nil ? "camera.fill" : "checkmark.circle.fill")
                                    Text(vm.photoName == nil ? "Add Photo" : "Photo added") }
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(BTColor.inkPrimary)
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 11).fill(BTColor.cardBlue))
                            }
                        }
                        DatePicker("Date", selection: $vm.date, displayedComponents: .date)
                            .font(.system(size: 13, weight: .semibold)).accentColor(BTColor.primary)
                            .foregroundColor(BTColor.inkPrimary)
                        BTSegmented(title: "Priority", options: Priority.allCases,
                                    selection: $vm.priority) { $0.rawValue }
                    }
                }
                .padding(.horizontal, 22)

                VStack(spacing: 10) {
                    BTPrimaryButton(title: "Create Roof Record", icon: "plus.circle.fill") {
                        onCreate(false, false)
                    }
                    HStack(spacing: 12) {
                        BTSecondaryButton(title: "Use Sample", icon: "sparkles") { onCreate(true, false) }
                        BTGhostButton(title: "Start Empty", icon: "tray") { onCreate(false, true) }
                    }
                }
                .padding(.horizontal, 22)
                .gesture(
                    LongPressGesture(minimumDuration: 0.6)
                        .onChanged { _ in withAnimation(.linear(duration: 0.6)) { sealProgress = 1 } }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { sealed = true }
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        }
                )
            }
            .padding(.bottom, 20)
            .sheet(isPresented: $showPicker) {
                ImagePicker(source: .library) { img in
                    vm.photoName = PhotoStore.save(img)
                }
            }
        }
    }

    private func previewStat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(v).font(.system(size: 13, weight: .bold)).foregroundColor(BTColor.inkPrimary).lineLimit(1)
            Text(l).font(.system(size: 10)).foregroundColor(BTColor.inkMuted)
        }
    }
}

struct PriorityDotInk: View {
    let priority: Priority
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(priority.color).frame(width: 8, height: 8)
            Text(priority.rawValue).font(.system(size: 11, weight: .semibold)).foregroundColor(BTColor.inkSecondary)
        }
    }
}

// MARK: - Shared header

private func header(_ title: String, _ subtitle: String) -> some View {
    VStack(spacing: 6) {
        Text(title).font(.system(size: 23, weight: .heavy, design: .rounded)).foregroundColor(.white)
        Text(subtitle).font(.system(size: 14)).foregroundColor(BTColor.onDarkMuted)
            .multilineTextAlignment(.center)
    }
    .padding(.horizontal, 22)
}
