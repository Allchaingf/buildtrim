//
//  Models.swift
//  BuildTrim — Eave Trim
//
//  Data layer: every value type that describes an eaves run plus the
//  EaveEngine — the linear-meterage + soffit-ventilation calculator that
//  makes this more than a generic board counter.
//

import Foundation
import SwiftUI

// MARK: - Enums

enum EavesType: String, Codable, CaseIterable, Identifiable {
    case open = "Open Eaves"
    case boxed = "Boxed Eaves"
    case flush = "Flush"
    var id: String { rawValue }
    var detail: String {
        switch self {
        case .open:  return "Rafter feet exposed, soffit slopes with the roof."
        case .boxed: return "Horizontal soffit boxed level — most common trim."
        case .flush: return "Soffit sits flush to the wall, minimal overhang."
        }
    }
}

enum RoofGeometry: String, Codable, CaseIterable, Identifiable {
    case small = "Small"
    case medium = "Medium"
    case large = "Large"
    var id: String { rawValue }
    /// Rough plan area multiplier (m² per metre of eaves run) used to
    /// suggest a starting roof area for ventilation.
    var areaPerEaveMetre: Double {
        switch self {
        case .small:  return 3.0
        case .medium: return 4.5
        case .large:  return 6.5
        }
    }
}

enum VentType: String, Codable, CaseIterable, Identifiable {
    case continuousVent = "Continuous Vent"
    case soffitDiscs = "Soffit Discs"
    case stripVent = "Strip Vent"
    var id: String { rawValue }

    /// Equivalent continuous free-air area provided **per metre of eaves run**,
    /// expressed in cm²/m. Discs are computed separately (spacing based).
    var freeAreaPerMetre: Double {
        switch self {
        case .continuousVent: return 100  // ~10 mm continuous gap = 100 cm²/m
        case .stripVent:      return 250  // ~25 mm strip
        case .soffitDiscs:    return 0    // handled via disc count
        }
    }
    var icon: String {
        switch self {
        case .continuousVent: return "wind"
        case .soffitDiscs:    return "circle.grid.3x3.fill"
        case .stripVent:      return "rectangle.split.3x1.fill"
        }
    }
}

enum RoofStatus: String, Codable, CaseIterable, Identifiable {
    case planning = "Planning"
    case inProgress = "In Progress"
    case ventilated = "Ventilated"
    case attention = "Attention"
    case defect = "Defect"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .planning:   return BTColor.inkMuted
        case .inProgress: return BTColor.statusWork
        case .ventilated: return BTColor.statusOK
        case .attention:  return BTColor.statusWarn
        case .defect:     return BTColor.statusDefect
        }
    }
    var icon: String {
        switch self {
        case .planning:   return "ruler"
        case .inProgress: return "hammer.fill"
        case .ventilated: return "checkmark.seal.fill"
        case .attention:  return "exclamationmark.triangle.fill"
        case .defect:     return "xmark.octagon.fill"
        }
    }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low = "Low", normal = "Normal", high = "High", urgent = "Urgent"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .low:    return BTColor.statusOK
        case .normal: return BTColor.statusWork
        case .high:   return BTColor.secondary
        case .urgent: return BTColor.danger
        }
    }
}

enum DefectType: String, Codable, CaseIterable, Identifiable {
    case saggingSoffit = "Sagging Soffit"
    case rot = "Rot / Damp"
    case noVentilation = "No Ventilation"
    case gaps = "Open Gaps"
    case looseFascia = "Loose Fascia"
    case rustedFixings = "Rusted Fixings"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .saggingSoffit: return "arrow.down.right.and.arrow.up.left"
        case .rot:           return "drop.fill"
        case .noVentilation: return "wind.slash"
        case .gaps:          return "rectangle.dashed"
        case .looseFascia:   return "bandage.fill"
        case .rustedFixings: return "bolt.trianglebadge.exclamationmark.fill"
        }
    }
}

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case checkVents = "Check vents & attic damp"
    case inspectJoints = "Inspect joints after wind"
    case buyBoard = "Buy more board / corners"
    case reviewDefect = "Re-check a flagged defect"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .checkVents:    return "wind"
        case .inspectJoints: return "wind.snow"
        case .buyBoard:      return "shippingbox.fill"
        case .reviewDefect:  return "exclamationmark.magnifyingglass"
        }
    }
    var body: String {
        switch self {
        case .checkVents:    return "Open the loft hatch — check the soffit vents are clear and the rafters are dry."
        case .inspectJoints: return "Walk the eaves and verge — look for opened joints or lifted trim after the wind."
        case .buyBoard:      return "Top up fascia, soffit, corners and fixings before the next eaves run."
        case .reviewDefect:  return "Re-photograph the flagged defect and compare it to last time."
        }
    }
}

enum ReminderRepeat: String, Codable, CaseIterable, Identifiable {
    case once = "Once", weekly = "Weekly", monthly = "Monthly", seasonal = "Seasonal"
    var id: String { rawValue }
}

// MARK: - Sub-records

struct DefectNote: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: DefectType = .rot
    var severity: Int = 3        // 1...5
    var fixAction: String = ""
    var photoName: String?       // file name in Documents
    var date = Date()
}

struct LayoutItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var label: String
    var kind: String            // "fascia" | "soffit" | "vent" | "barge" | "corner"
    var x: Double               // 0...1 normalized on the canvas
    var y: Double
}

struct InstallStep: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var done: Bool = false
}

struct Signoff: Codable, Hashable {
    var reviewer: String = ""
    var decision: String = "Pending"   // Approved / Rejected / Pending
    var comment: String = ""
    var signedStrokes: [[CGPointCodable]] = []  // finger signature
    var date: Date?
}

/// Codable wrapper for CGPoint so a finger-drawn signature can persist.
struct CGPointCodable: Codable, Hashable {
    var x: Double
    var y: Double
    init(_ p: CGPoint) { x = Double(p.x); y = Double(p.y) }
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

// MARK: - Roof record (the central document)

struct RoofRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String = "New Eaves Run"
    var date = Date()
    var priority: Priority = .normal
    var status: RoofStatus = .planning
    var photoName: String?

    // 01 Eaves capture
    var eavesType: EavesType = .boxed
    var geometry: RoofGeometry = .medium
    var eavesLength: Double = 0      // total eaves run (perimeter sides)
    var vergeLength: Double = 0      // total verge / gable run
    var tolerance: Double = 5        // mm

    // 03 Fascia
    var fasciaLength: Double = 0     // 0 → derive from eavesLength
    var fasciaBoardSize: Double = 3.6
    var fasciaJoints: Int = 0
    var overRafterEnds: Bool = true

    // 04 Soffit
    var soffitWidth: Double = 0.3
    var soffitLength: Double = 0     // 0 → derive from eavesLength
    var soffitBoardType: String = "Vented uPVC"
    var soffitFixings: Int = 0

    // 05 Ventilation
    var ventType: VentType = .continuousVent
    var roofArea: Double = 0         // area to ventilate (0 → estimate)
    var coldRoof: Bool = true
    var discSpacing: Double = 0.5    // m, for soffit discs

    // 06 Bargeboard & verge
    var bargeboardLength: Double = 0 // 0 → derive from vergeLength
    var bargeFinish: String = "Woodgrain"
    var bargeFixings: Int = 0

    // 07 Corners & joints
    var externalCorners: Int = 4
    var internalCorners: Int = 0
    var jointTrims: Int = 0
    var expansionGap: Double = 5     // mm

    // 08 Rafter end prep
    var rafterCutRepair: String = "Trim square"
    var rafterAlignment: String = "Stringline"
    var fasciaFixing: String = "Twin-thread screw"
    var rafterTilt: Double = 0       // degrees

    // 09 Gutter brackets
    var bracketSpacing: Double = 0.8 // m
    var fasciaStrength: String = "18mm board"
    var gutterFall: Double = 3       // mm per metre

    // 11 Cost
    var rateFasciaPerBoard: Double = 22
    var rateSoffitPerSqm: Double = 18
    var rateBargePerMetre: Double = 9
    var rateVentPerMetre: Double = 6
    var labourPerHour: Double = 35
    var labourHours: Double = 8
    var contingencyPct: Double = 10

    // 12 Layout
    var layoutItems: [LayoutItem] = []

    // 13 Install
    var installSteps: [InstallStep] = []

    // 14 Defects
    var defects: [DefectNote] = []

    // 16 Signoff
    var signoff = Signoff()

    var notes: String = ""

    static func sample() -> RoofRecord {
        var r = RoofRecord()
        r.title = "Sample — Gable End Eaves"
        r.eavesType = .boxed
        r.geometry = .medium
        r.eavesLength = 16
        r.vergeLength = 11
        r.fasciaBoardSize = 3.6
        r.soffitWidth = 0.3
        r.ventType = .continuousVent
        r.coldRoof = true
        r.roofArea = 72
        r.bargeboardLength = 11
        r.externalCorners = 4
        r.status = .inProgress
        r.priority = .high
        r.defects = [
            DefectNote(type: .rot, severity: 4, fixAction: "Cut back two rotten rafter ends, splice in treated timber.")
        ]
        r.installSteps = EaveEngine.defaultSequence()
        r.notes = "South-facing gable, cold roof. Add continuous vent before boxing the soffit."
        return r
    }
}

// MARK: - The Eave Engine (linear meterage + ventilation)

struct EaveSummary {
    var fasciaLinear: Double = 0
    var fasciaBoards: Int = 0
    var soffitArea: Double = 0
    var soffitBoards: Int = 0
    var bargeboardLinear: Double = 0
    var totalLinear: Double = 0

    var requiredVentArea: Double = 0   // cm² free area
    var providedVentArea: Double = 0   // cm² free area
    var ventSufficient: Bool = false
    var ventRatioText: String = ""
    var discsNeeded: Int = 0

    var fixingsTotal: Int = 0
    var bracketsTotal: Int = 0
    var cornersTotal: Int = 0

    var readiness: Double = 0          // 0...1

    var estimatedCost: Double = 0
}

enum EaveEngine {

    static let fixingSpacing = 0.4     // m between fascia/soffit fixings
    static let soffitBoardLength = 3.6 // m coverage length per soffit sheet

    static func defaultSequence() -> [InstallStep] {
        [
            InstallStep(title: "Prep rafter ends"),
            InstallStep(title: "Fix fascia board"),
            InstallStep(title: "Run soffit board"),
            InstallStep(title: "Open soffit vents"),
            InstallStep(title: "Fit bargeboard & verge"),
            InstallStep(title: "Trim corners & joints"),
            InstallStep(title: "Mount gutter brackets")
        ]
    }

    /// Effective values that fall back to perimeter data when the user
    /// hasn't entered an explicit override yet.
    static func effectiveFascia(_ r: RoofRecord) -> Double {
        r.fasciaLength > 0 ? r.fasciaLength : r.eavesLength
    }
    static func effectiveSoffitLength(_ r: RoofRecord) -> Double {
        r.soffitLength > 0 ? r.soffitLength : r.eavesLength
    }
    static func effectiveBarge(_ r: RoofRecord) -> Double {
        r.bargeboardLength > 0 ? r.bargeboardLength : r.vergeLength
    }
    static func effectiveRoofArea(_ r: RoofRecord) -> Double {
        if r.roofArea > 0 { return r.roofArea }
        // Estimate plan area from eaves run + geometry class.
        return r.eavesLength * r.geometry.areaPerEaveMetre
    }

    static func summary(for r: RoofRecord) -> EaveSummary {
        var s = EaveSummary()

        // --- Linear meterage ---
        s.fasciaLinear = effectiveFascia(r)
        let board = max(r.fasciaBoardSize, 1.0)
        let waste = 1.10
        s.fasciaBoards = s.fasciaLinear > 0 ? Int(ceil(s.fasciaLinear * waste / board)) : 0

        let soffitLen = effectiveSoffitLength(r)
        s.soffitArea = soffitLen * max(r.soffitWidth, 0)
        let coverPerBoard = soffitBoardLength * max(r.soffitWidth, 0.1)
        s.soffitBoards = s.soffitArea > 0 ? Int(ceil(s.soffitArea * waste / max(coverPerBoard, 0.01))) : 0

        s.bargeboardLinear = effectiveBarge(r)
        s.totalLinear = s.fasciaLinear + s.bargeboardLinear

        // --- Ventilation (the unique bit) ---
        let area = effectiveRoofArea(r)
        // Cold roof: BS 5250 style — pitched ≤15° → 1/150, steeper → 1/300.
        let ratio: Double = r.coldRoof ? 150 : 300
        s.ventRatioText = "1/\(Int(ratio))"
        // required free area (m²) = area / ratio → convert to cm².
        s.requiredVentArea = (area / ratio) * 10_000.0

        let run = r.eavesLength
        if r.ventType == .soffitDiscs {
            // 70 mm soffit disc ≈ 7 cm² free area each.
            let discFreeArea = 7.0
            s.discsNeeded = run > 0 ? Int(ceil(s.requiredVentArea / discFreeArea)) : 0
            let bySpacing = r.discSpacing > 0 ? Int(floor(run / r.discSpacing)) : 0
            let placed = max(bySpacing, 0)
            s.providedVentArea = Double(placed) * discFreeArea
        } else {
            s.providedVentArea = r.ventType.freeAreaPerMetre * run
        }
        s.ventSufficient = s.requiredVentArea > 0 && s.providedVentArea >= s.requiredVentArea

        // --- Fixings / brackets / corners ---
        if s.totalLinear > 0 {
            s.fixingsTotal = Int(ceil(s.totalLinear / fixingSpacing)) * 2 // top + bottom edge
        }
        s.bracketsTotal = run > 0 && r.bracketSpacing > 0 ? Int(ceil(run / r.bracketSpacing)) : 0
        s.cornersTotal = r.externalCorners + r.internalCorners + r.jointTrims

        // --- Readiness score ---
        var done = 0.0
        let total = 8.0
        if r.eavesLength > 0 { done += 1 }
        if s.fasciaBoards > 0 { done += 1 }
        if s.soffitBoards > 0 { done += 1 }
        if s.ventSufficient { done += 1 }
        if s.bargeboardLinear > 0 { done += 1 }
        if s.cornersTotal > 0 { done += 1 }
        if r.rafterTilt >= 0 && !r.rafterCutRepair.isEmpty { done += 0.5 }
        if !r.fasciaFixing.isEmpty { done += 0.5 }
        if s.bracketsTotal > 0 { done += 1 }
        s.readiness = min(done / total, 1.0)

        // --- Cost ---
        let fasciaCost = Double(s.fasciaBoards) * r.rateFasciaPerBoard
        let soffitCost = s.soffitArea * r.rateSoffitPerSqm
        let bargeCost = s.bargeboardLinear * r.rateBargePerMetre
        let ventCost = run * r.rateVentPerMetre
        let labour = r.labourPerHour * r.labourHours
        let subtotal = fasciaCost + soffitCost + bargeCost + ventCost + labour
        s.estimatedCost = subtotal * (1 + r.contingencyPct / 100)

        return s
    }
}
