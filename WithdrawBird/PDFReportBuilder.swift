//
//  PDFReportBuilder.swift
//  WithdrawBird
//
//  Renders a flock-health report (vaccinations, treatments, withdrawal,
//  held product) to a shareable PDF using UIGraphicsPDFRenderer.
//

import UIKit

enum PDFReportBuilder {

    static func makeReport(data: AppData) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792, margin: CGFloat = 40
        let format = UIGraphicsPDFRendererFormat()
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH), format: format)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("WithdrawBird-Report.pdf")

        let amber = UIColor(red: 0xE0/255, green: 0x98/255, blue: 0x2A/255, alpha: 1)
        let red = UIColor(red: 0xE5/255, green: 0x48/255, blue: 0x4D/255, alpha: 1)
        let green = UIColor(red: 0x4F/255, green: 0xB3/255, blue: 0x6B/255, alpha: 1)
        let ink = UIColor(red: 0x3A/255, green: 0x2C/255, blue: 0x12/255, alpha: 1)
        let gray = UIColor(red: 0x6E/255, green: 0x5A/255, blue: 0x2C/255, alpha: 1)

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageH - margin {
                        ctx.beginPage()
                        y = margin
                    }
                }
                func draw(_ text: String, font: UIFont, color: UIColor, indent: CGFloat = 0) {
                    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                    let rect = CGRect(x: margin + indent, y: y, width: pageW - 2 * margin - indent, height: 1000)
                    let size = (text as NSString).boundingRect(
                        with: CGSize(width: rect.width, height: 1000),
                        options: [.usesLineFragmentOrigin], attributes: attrs, context: nil)
                    newPageIfNeeded(size.height + 4)
                    (text as NSString).draw(in: CGRect(x: margin + indent, y: y, width: rect.width, height: size.height + 4), withAttributes: attrs)
                    y += size.height + 4
                }
                func spacer(_ h: CGFloat) { y += h }
                func sectionTitle(_ t: String) {
                    spacer(8)
                    newPageIfNeeded(30)
                    draw(t, font: .systemFont(ofSize: 16, weight: .bold), color: amber)
                    let line = UIBezierPath()
                    line.move(to: CGPoint(x: margin, y: y))
                    line.addLine(to: CGPoint(x: pageW - margin, y: y))
                    amber.setStroke(); line.lineWidth = 1; line.stroke()
                    spacer(6)
                }

                // Header
                draw("Withdraw Bird — Flock Health Report", font: .systemFont(ofSize: 22, weight: .heavy), color: ink)
                draw("Generated \(Date().mediumDate)", font: .systemFont(ofSize: 11, weight: .regular), color: gray)
                draw("Indicative only — follow drug labels and veterinary advice.", font: .italicSystemFont(ofSize: 9), color: gray)
                spacer(6)

                // Per-flock breakdown
                if data.flocks.isEmpty {
                    draw("No flocks recorded yet.", font: .systemFont(ofSize: 12), color: gray)
                }

                for flock in data.flocks {
                    sectionTitle(flock.name)
                    draw("Purpose: \(flock.purpose.label) · Birds: \(flock.count) · Age: \(flock.ageDescription) · Tracking: \(flock.trackLevel.label)",
                         font: .systemFont(ofSize: 11), color: gray)

                    // Sale status
                    for product in flock.purpose.products {
                        let status = WithdrawalEngine.saleStatus(flockId: flock.id, product: product, in: data.treatments)
                        let label = status.isClean ? "CLEAN — sellable" : "ON WITHDRAWAL — do not sell"
                        draw("• \(product.label): \(label)", font: .systemFont(ofSize: 11, weight: .semibold),
                             color: status.isClean ? green : red, indent: 8)
                    }

                    // Active withdrawals
                    let clocks = WithdrawalEngine.activeClocks(flockId: flock.id, in: data.treatments)
                    if !clocks.isEmpty {
                        draw("Active withdrawals:", font: .systemFont(ofSize: 11, weight: .semibold), color: ink, indent: 8)
                        for c in clocks {
                            draw("– \(c.drugName) · \(c.product.label): \(c.daysRemaining) day(s) left → clears \(c.clearDate.shortDate)",
                                 font: .systemFont(ofSize: 10), color: red, indent: 16)
                        }
                    }

                    // Treatments
                    let ts = data.treatments(for: flock.id)
                    if !ts.isEmpty {
                        draw("Treatments:", font: .systemFont(ofSize: 11, weight: .semibold), color: ink, indent: 8)
                        for t in ts {
                            draw("– \(t.startDate.shortDate): \(t.drugName), \(t.dose), \(t.route.label), \(t.courseDays)d (egg \(t.eggWithdrawalDays)d / meat \(t.meatWithdrawalDays)d)",
                                 font: .systemFont(ofSize: 10), color: gray, indent: 16)
                        }
                    }

                    // Vaccinations
                    let vs = data.vaccinations(for: flock.id)
                    if !vs.isEmpty {
                        draw("Vaccinations:", font: .systemFont(ofSize: 11, weight: .semibold), color: ink, indent: 8)
                        for v in vs {
                            draw("– \(v.vaccineName): \(v.status.label) · due \(v.dueDate.shortDate)",
                                 font: .systemFont(ofSize: 10), color: gray, indent: 16)
                        }
                    }

                    // Holds
                    let hs = data.holds(for: flock.id).filter { !$0.isReleased }
                    if !hs.isEmpty {
                        draw("Product on hold:", font: .systemFont(ofSize: 11, weight: .semibold), color: red, indent: 8)
                        for h in hs {
                            draw("– \(h.product.label): \(h.quantity) → release \(h.releaseDate.shortDate)",
                                 font: .systemFont(ofSize: 10), color: red, indent: 16)
                        }
                    }
                    spacer(6)
                }
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }
}
