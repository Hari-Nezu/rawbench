import Foundation
import ImageIO
import CoreGraphics

struct RawMetadata {
    var pixelWidth: Int
    var pixelHeight: Int
    var cameraModel: String?
    var captureDate: Date?
}

struct EmbeddedThumbnail {
    var image: CGImage
    var width: Int { image.width }
    var height: Int { image.height }
}

enum RawProbeError: Error {
    case sourceCreationFailed
    case propertiesUnavailable
    case thumbnailUnavailable
}

enum RawProbe {
    static func metadata(of url: URL) throws -> RawMetadata {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw RawProbeError.sourceCreationFailed
        }
        guard let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else {
            throw RawProbeError.propertiesUnavailable
        }
        let width = props[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = props[kCGImagePropertyPixelHeight] as? Int ?? 0
        let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any]
        let model = tiff?[kCGImagePropertyTIFFModel] as? String
        let dateStr = exif?[kCGImagePropertyExifDateTimeOriginal] as? String
        let date = dateStr.flatMap(parseExifDate(_:))
        return RawMetadata(pixelWidth: width, pixelHeight: height, cameraModel: model, captureDate: date)
    }

    /// 埋め込みJPEGプレビューを「最大サイズで」取得する。
    /// `kCGImageSourceCreateThumbnailFromImageAlways=false` で RAW 内の埋め込みを優先。
    static func embeddedPreview(of url: URL, maxPixel: Int = 4096) throws -> EmbeddedThumbnail {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw RawProbeError.sourceCreationFailed
        }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: false,
            kCGImageSourceCreateThumbnailFromImageIfAbsent: false,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            throw RawProbeError.thumbnailUnavailable
        }
        return EmbeddedThumbnail(image: cg)
    }

    private static func parseExifDate(_ s: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.date(from: s)
    }
}
