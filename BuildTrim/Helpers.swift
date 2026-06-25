//
//  Helpers.swift
//  BuildTrim — Eave Trim
//
//  UIKit bridges that SwiftUI needs: photo picker, share sheet and a
//  UIGraphics-based PDF builder for the local eaves report export.
//

import SwiftUI
import UIKit

// MARK: - Image picker (camera or library)

struct ImagePicker: UIViewControllerRepresentable {
    enum Source { case camera, library }
    var source: Source = .library
    var onPick: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        if source == .camera, UIImagePickerController.isSourceTypeAvailable(.camera) {
            picker.sourceType = .camera
        } else {
            picker.sourceType = .photoLibrary
        }
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - PDF report builder

enum ReportPDF {

    /// Lays out a clean A4 eaves report and returns the file URL.
    static func build(roof: RoofRecord,
                      summary: EaveSummary,
                      sections: Set<String>,
                      currency: String,
                      unit: String,
                      notes: String) -> URL? {

        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 @72dpi
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("EaveTrim-\(roof.title.replacingOccurrences(of: " ", with: "_")).pdf")

        let navy = UIColor(BTColor.bg)
        let orange = UIColor(BTColor.primary)
        let ink = UIColor(BTColor.inkPrimary)

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = 0

                // Header band
                navy.setFill()
                ctx.cgContext.fill(CGRect(x: 0, y: 0, width: pageRect.width, height: 92))
                orange.setFill()
                ctx.cgContext.fill(CGRect(x: 0, y: 92, width: pageRect.width, height: 4))

                draw("BUILD TRIM — Eaves Report", at: CGPoint(x: 40, y: 26),
                     font: .boldSystemFont(ofSize: 22), color: .white)
                draw(roof.title, at: CGPoint(x: 40, y: 56),
                     font: .systemFont(ofSize: 13), color: UIColor(white: 1, alpha: 0.85))
                let df = DateFormatter(); df.dateStyle = .medium
                draw(df.string(from: roof.date), at: CGPoint(x: 40, y: 72),
                     font: .systemFont(ofSize: 11), color: UIColor(white: 1, alpha: 0.7))
                y = 120

                func sectionTitle(_ t: String) {
                    orange.setFill()
                    ctx.cgContext.fill(CGRect(x: 40, y: y + 3, width: 4, height: 16))
                    draw(t, at: CGPoint(x: 52, y: y), font: .boldSystemFont(ofSize: 15), color: ink)
                    y += 26
                }
                func row(_ k: String, _ v: String) {
                    draw(k, at: CGPoint(x: 56, y: y), font: .systemFont(ofSize: 12),
                         color: UIColor(BTColor.inkSecondary))
                    draw(v, at: CGPoint(x: 330, y: y), font: .boldSystemFont(ofSize: 12), color: ink)
                    y += 20
                }

                if sections.contains("Lengths") {
                    sectionTitle("Perimeter & Lengths")
                    row("Eaves type", roof.eavesType.rawValue)
                    row("Eaves length", String(format: "%.2f %@", roof.eavesLength, unit))
                    row("Verge length", String(format: "%.2f %@", roof.vergeLength, unit))
                    row("Total trim run", String(format: "%.2f %@", summary.totalLinear, unit))
                    y += 6
                }
                if sections.contains("Fascia & Soffit") {
                    sectionTitle("Fascia & Soffit")
                    row("Fascia run", String(format: "%.2f %@", summary.fasciaLinear, unit))
                    row("Fascia boards", "\(summary.fasciaBoards) × \(String(format: "%.1f", roof.fasciaBoardSize))\(unit)")
                    row("Soffit area", String(format: "%.2f %@²", summary.soffitArea, unit))
                    row("Soffit boards", "\(summary.soffitBoards)")
                    y += 6
                }
                if sections.contains("Ventilation") {
                    sectionTitle("Ventilation (cold roof \(summary.ventRatioText))")
                    row("Vent type", roof.ventType.rawValue)
                    row("Required free area", String(format: "%.0f cm²", summary.requiredVentArea))
                    row("Provided free area", String(format: "%.0f cm²", summary.providedVentArea))
                    row("Result", summary.ventSufficient ? "Ventilated ✓" : "Add more vents ✗")
                    y += 6
                }
                if sections.contains("Corners & Fixings") {
                    sectionTitle("Corners, Joints & Fixings")
                    row("External corners", "\(roof.externalCorners)")
                    row("Internal corners", "\(roof.internalCorners)")
                    row("Joint trims", "\(roof.jointTrims)")
                    row("Fixings (est.)", "\(summary.fixingsTotal)")
                    row("Gutter brackets", "\(summary.bracketsTotal)")
                    y += 6
                }
                if sections.contains("Cost") {
                    sectionTitle("Cost Estimate")
                    row("Contingency", String(format: "%.0f%%", roof.contingencyPct))
                    row("Estimated total", String(format: "%@%.2f", currency, summary.estimatedCost))
                    y += 6
                }
                if sections.contains("Defects") && !roof.defects.isEmpty {
                    sectionTitle("Defects (\(roof.defects.count))")
                    for d in roof.defects {
                        row(d.type.rawValue + " · sev \(d.severity)", d.fixAction.isEmpty ? "—" : d.fixAction)
                    }
                    y += 6
                }
                if !notes.isEmpty {
                    sectionTitle("Notes")
                    let attr = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12),
                                .foregroundColor: UIColor(BTColor.inkSecondary)]
                    let rect = CGRect(x: 56, y: y, width: pageRect.width - 96, height: 120)
                    (notes as NSString).draw(in: rect, withAttributes: attr)
                }

                // Footer
                draw("Generated locally by Build Trim · no account · data stays on device",
                     at: CGPoint(x: 40, y: pageRect.height - 40),
                     font: .systemFont(ofSize: 9), color: UIColor(BTColor.inkMuted))
            }
            return url
        } catch {
            return nil
        }
    }

    private static func draw(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        (text as NSString).draw(at: point, withAttributes: attrs)
    }
}
