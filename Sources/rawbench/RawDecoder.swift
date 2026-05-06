import Foundation
import CoreImage
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

enum RawDecoderError: Error {
    case filterCreationFailed
    case renderFailed
}

struct RawDecoder {
    let context: CIContext

    init() {
        // GPUバックエンド既定。Phase 0 では計測ノイズを減らすためデフォルト設定。
        self.context = CIContext(options: nil)
    }

    /// CIRAWFilter でフルデコードして CGImage を返す。
    func fullDecode(url: URL) throws -> CGImage {
        guard let filter = CIRAWFilter(imageURL: url) else {
            throw RawDecoderError.filterCreationFailed
        }
        guard let output = filter.outputImage else {
            throw RawDecoderError.renderFailed
        }
        guard let cg = context.createCGImage(output, from: output.extent) else {
            throw RawDecoderError.renderFailed
        }
        return cg
    }

    /// ハーフサイズでのデコード (将来の三段ロケット中段の検証用)。
    func halfDecode(url: URL) throws -> CGImage {
        guard let filter = CIRAWFilter(imageURL: url) else {
            throw RawDecoderError.filterCreationFailed
        }
        filter.scaleFactor = 0.5
        guard let output = filter.outputImage,
              let cg = context.createCGImage(output, from: output.extent) else {
            throw RawDecoderError.renderFailed
        }
        return cg
    }
}

enum CGImageWriter {
    static func writePNG(_ image: CGImage, to url: URL) throws {
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        guard let dest else { throw RawDecoderError.renderFailed }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else { throw RawDecoderError.renderFailed }
    }
}
