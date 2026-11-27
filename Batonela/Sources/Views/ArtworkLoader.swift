import SwiftUI
import UIKit

enum ArtworkLoader {
    private static let cache = NSCache<NSString, UIImage>()
    private static let pathIndex: [String: URL] = buildPathIndex()

    private static func buildPathIndex() -> [String: URL] {
        var index: [String: URL] = [:]
        let supported: Set<String> = ["png", "jpg", "jpeg", "webp"]
        guard let root = Bundle.main.resourceURL?.appendingPathComponent("Artworks"),
              let enumerator = FileManager.default.enumerator(
                  at: root,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              ) else {
            return index
        }
        for case let fileURL as URL in enumerator where supported.contains(fileURL.pathExtension.lowercased()) {
            let stem = fileURL.deletingPathExtension().lastPathComponent
            index[stem] = fileURL
            // Also index by relative path under Artworks/ (e.g. "01_simple_petals/tulip.png")
            let relPath = fileURL.path.replacingOccurrences(of: root.path + "/", with: "")
            index[relPath] = fileURL
        }
        return index
    }

    static func image(for level: FlowerLevel) -> UIImage? {
        if let rel = level.artworkRelativePath, let img = image(named: rel) {
            return img
        }
        return image(named: level.artworkName)
    }

    static func image(named key: String) -> UIImage? {
        if let cached = cache.object(forKey: key as NSString) {
            return cached
        }
        if let url = pathIndex[key], let img = UIImage(contentsOfFile: url.path) {
            cache.setObject(img, forKey: key as NSString)
            return img
        }
        if let img = UIImage(named: key) {
            cache.setObject(img, forKey: key as NSString)
            return img
        }
        return nil
    }

    static func sliceImages(for level: FlowerLevel, rows: Int, cols: Int) -> [UIImage] {
        guard let full = image(for: level), let cg = full.cgImage else {
            return []
        }
        let width = CGFloat(cg.width)
        let height = CGFloat(cg.height)
        let sliceW = width / CGFloat(cols)
        let sliceH = height / CGFloat(rows)

        var slices: [UIImage] = []
        slices.reserveCapacity(rows * cols)
        for r in 0..<rows {
            for c in 0..<cols {
                let rect = CGRect(
                    x: CGFloat(c) * sliceW,
                    y: CGFloat(r) * sliceH,
                    width: sliceW,
                    height: sliceH
                )
                if let cropped = cg.cropping(to: rect) {
                    slices.append(UIImage(cgImage: cropped, scale: full.scale, orientation: full.imageOrientation))
                }
            }
        }
        return slices
    }
}
