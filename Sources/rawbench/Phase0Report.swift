import Foundation

struct FileResult {
    var url: URL
    var model: String?
    var pixelW: Int
    var pixelH: Int
    var embeddedW: Int
    var embeddedH: Int
    var embeddedMs: Double
    var fullDecodeMs: Double
    var halfDecodeMs: Double
    var error: String?
}

enum Phase0Report {
    static func printHeader() {
        print("file\tmodel\tMP\tembed(ms)\tembedSize\tfull(ms)\thalf(ms)\terror")
    }

    static func printRow(_ r: FileResult) {
        let mp = String(format: "%.1f", Double(r.pixelW * r.pixelH) / 1_000_000)
        let embedSize = "\(r.embeddedW)x\(r.embeddedH)"
        let name = r.url.lastPathComponent
        let model = r.model ?? "-"
        print("\(name)\t\(model)\t\(mp)\t\(fmt(r.embeddedMs))\t\(embedSize)\t\(fmt(r.fullDecodeMs))\t\(fmt(r.halfDecodeMs))\t\(r.error ?? "")")
    }

    static func printSummary(_ rows: [FileResult], parallelMs: Double?) {
        let ok = rows.filter { $0.error == nil }
        guard !ok.isEmpty else {
            print("\n(no successful files)")
            return
        }
        let avgEmbed = ok.map { $0.embeddedMs }.reduce(0,+) / Double(ok.count)
        let avgFull  = ok.map { $0.fullDecodeMs }.reduce(0,+) / Double(ok.count)
        let avgHalf  = ok.map { $0.halfDecodeMs }.reduce(0,+) / Double(ok.count)

        print("\n--- Summary ---")
        print("files: \(rows.count) (ok: \(ok.count), error: \(rows.count - ok.count))")
        print(String(format: "avg embed:  %.1f ms  (target ≤ 50ms)", avgEmbed))
        print(String(format: "avg full :  %.1f ms  (target ≤ 1000ms)", avgFull))
        print(String(format: "avg half :  %.1f ms", avgHalf))
        if let p = parallelMs {
            print(String(format: "parallel embed (100枚換算): %.1f ms  (target ≤ 5000ms)", p * 100.0 / Double(rows.count)))
        }
    }

    private static func fmt(_ ms: Double) -> String {
        ms == 0 ? "-" : String(format: "%.1f", ms)
    }
}
