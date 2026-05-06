import Foundation
import CoreImage

// 使い方:
//   swift run Phase0 <RAWフォルダのパス> [--full] [--out /tmp/cull-phase0]
//
// デフォルトでは埋め込みJPEG計測のみ。--full でフル/ハーフデコードも実行。

let args = CommandLine.arguments
guard args.count >= 2 else {
    print("usage: Phase0 <folder> [--full] [--out <dir>]")
    exit(1)
}

let folder = URL(fileURLWithPath: args[1])
let runFull = args.contains("--full")
let outDir: URL = {
    if let i = args.firstIndex(of: "--out"), i + 1 < args.count {
        return URL(fileURLWithPath: args[i + 1])
    }
    return URL(fileURLWithPath: "/tmp/cull-phase0")
}()

try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let rawExts: Set<String> = ["arw", "cr2", "cr3", "nef", "raf", "orf", "dng", "rw2"]
let urls: [URL] = {
    let fm = FileManager.default
    guard let it = fm.enumerator(at: folder, includingPropertiesForKeys: nil) else { return [] }
    var out: [URL] = []
    for case let u as URL in it where rawExts.contains(u.pathExtension.lowercased()) {
        out.append(u)
    }
    return out.sorted { $0.lastPathComponent < $1.lastPathComponent }
}()

guard !urls.isEmpty else {
    print("no RAW files found in \(folder.path)")
    exit(1)
}

print("found \(urls.count) RAW files in \(folder.path)")
print("full decode: \(runFull), out: \(outDir.path)\n")
Phase0Report.printHeader()

let decoder = RawDecoder()
var results: [FileResult] = []

for url in urls {
    var r = FileResult(url: url, model: nil, pixelW: 0, pixelH: 0,
                       embeddedW: 0, embeddedH: 0,
                       embeddedMs: 0, fullDecodeMs: 0, halfDecodeMs: 0, error: nil)
    do {
        let meta = try RawProbe.metadata(of: url)
        r.model = meta.cameraModel
        r.pixelW = meta.pixelWidth
        r.pixelH = meta.pixelHeight

        let embed = try Benchmark.measure { try RawProbe.embeddedPreview(of: url) }
        r.embeddedMs = embed.ms
        r.embeddedW = embed.result.width
        r.embeddedH = embed.result.height
        // 埋め込みプレビューを目視確認用に1ファイルだけ書き出す
        if results.first(where: { $0.error == nil }) == nil {
            let dst = outDir.appendingPathComponent(url.deletingPathExtension().lastPathComponent + "_embed.png")
            try? CGImageWriter.writePNG(embed.result.image, to: dst)
        }

        if runFull {
            let half = try Benchmark.measure { try decoder.halfDecode(url: url) }
            r.halfDecodeMs = half.ms
            let full = try Benchmark.measure { try decoder.fullDecode(url: url) }
            r.fullDecodeMs = full.ms
            // 1枚目だけPNG書き出し
            if results.allSatisfy({ $0.fullDecodeMs == 0 }) {
                let dst = outDir.appendingPathComponent(url.deletingPathExtension().lastPathComponent + "_full.png")
                try? CGImageWriter.writePNG(full.result, to: dst)
            }
        }
    } catch {
        r.error = "\(error)"
    }
    Phase0Report.printRow(r)
    results.append(r)
}

// 並列での埋め込み取得 (項目6: 100枚連続スクロール想定)
let parallelMs: Double? = await {
    let probe = await Benchmark.measureAsync {
        await withTaskGroup(of: Void.self) { group in
            for url in urls {
                group.addTask {
                    _ = try? RawProbe.embeddedPreview(of: url)
                }
            }
        }
    }
    return probe.ms
}()

Phase0Report.printSummary(results, parallelMs: parallelMs)
