import SwiftUI
import UIKit

enum ArtworkLoader {
    private static let cache = NSCache<NSString, UIImage>()
    private static let pathIndex: [String: URL] = buildPathIndex()

    private static func buildPathIndex() -> [String: URL] {
        var index: [String: URL] = [:]
        guard let root = Bundle.main.resourceURL?.appendingPathComponent("Artworks"),
              let enumerator = FileManager.default.enumerator(
                  at: root,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              ) else {
            return index
        }
        for case let fileURL as URL in enumerator where fileURL.pathExtension.lowercased() == "png" {
            let key = fileURL.deletingPathExtension().lastPathComponent
            index[key] = fileURL
        }
        return index
    }

    static func image(named name: String) -> UIImage? {
        if let cached = cache.object(forKey: name as NSString) {
            return cached
        }
        if let url = pathIndex[name], let img = UIImage(contentsOfFile: url.path) {
            cache.setObject(img, forKey: name as NSString)
            return img
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Artworks"),
           let img = UIImage(contentsOfFile: url.path) {
            cache.setObject(img, forKey: name as NSString)
            return img
        }
        if let img = UIImage(named: name) {
            cache.setObject(img, forKey: name as NSString)
            return img
        }
        return nil
    }

    static func sliceImages(named name: String, rows: Int, cols: Int) -> [UIImage] {
        guard let full = image(named: name), let cg = full.cgImage else {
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
