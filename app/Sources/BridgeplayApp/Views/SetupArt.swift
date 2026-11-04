import AppKit
import SwiftUI
import BridgeplayUI

// bridgeplay.dev's motifs, shared by the Status hero and the Guide: an aurora of the brand
// gradient, a faint grid and the wall of game covers. Reduce Motion freezes them on a still frame.

// MARK: - Backdrop

// The brand gradient as a slow aurora. `lean` (0...1) moves the bright pool along the
// bottom edge; the Setup Assistant shifts it per step so moving on is felt.
struct Aurora: View {
    let t: Double
    var lean: Float = 0.5

    var body: some View {
        MeshGradient(
            width: 3, height: 3,
            points: [
                [0, 0], [0.5, 0], [1, 0],
                [0, 0.45 + wave(1, 0.31)], [0.5 + wave(2, 0.27), 0.5 + wave(3, 0.23)], [1, 0.55 + wave(4, 0.29)],
                [0, 1], [0.35 + 0.3 * lean + wave(5, 0.21), 1], [1, 1],
            ],
            colors: [
                .black, .black, .black,
                BP.violet.opacity(0.42), .black, BP.blue.opacity(0.30),
                BP.violet.opacity(0.18), BP.pink.opacity(0.34), BP.blue.opacity(0.16),
            ],
            smoothsColors: true
        )
        .blur(radius: 20)
        .animation(.easeInOut(duration: 0.9), value: lean)
    }

    private func wave(_ seed: Double, _ speed: Double) -> Float {
        Float(sin(t * speed + seed) * 0.09)
    }
}

struct GridLines: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            let step: CGFloat = 24
            var x: CGFloat = 0
            while x <= size.width { path.move(to: CGPoint(x: x, y: 0)); path.addLine(to: CGPoint(x: x, y: size.height)); x += step }
            var y: CGFloat = 0
            while y <= size.height { path.move(to: CGPoint(x: 0, y: y)); path.addLine(to: CGPoint(x: size.width, y: y)); y += step }
            context.stroke(path, with: .color(.white.opacity(0.045)), lineWidth: 0.5)
        }
        .mask(RadialGradient(colors: [.white, .clear], center: .init(x: 0.5, y: 0.4), startRadius: 10, endRadius: 260))
    }
}

// MARK: - Steps

// Check your Mac: the hero's games marquee, turned on its side. Two columns of covers drift
// in opposite directions under the aurora.
struct GameWall: View {
    let t: Double
    @State private var covers = GameCovers.shared

    var body: some View {
        let images = covers.images
        GeometryReader { proxy in
            // Wider and taller than the rail, so the tilt never shows an empty corner.
            let wallWidth = proxy.size.width * 1.5
            let wallHeight = proxy.size.height * 1.5
            let columns = 4
            let gap: CGFloat = 8
            let cardWidth = (wallWidth - gap * CGFloat(columns - 1)) / CGFloat(columns)
            HStack(alignment: .top, spacing: gap) {
                ForEach(0..<columns, id: \.self) { column in
                    let picks = images.enumerated().filter { $0.offset % columns == column }.map(\.element)
                    self.column(picks.isEmpty ? images : picks, width: cardWidth, gap: gap, visible: wallHeight,
                                speed: column % 2 == 0 ? 12 + Double(column) : -(10 + Double(column)),
                                phase: Double(column) * 0.37)
                }
            }
            .frame(width: wallWidth, height: wallHeight, alignment: .top)
            .clipped()
            .rotationEffect(.degrees(-10))
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .overlay {
            LinearGradient(stops: [.init(color: .black.opacity(0.85), location: 0), .init(color: .black.opacity(0.15), location: 0.22),
                                   .init(color: .black.opacity(0.1), location: 0.55), .init(color: .black.opacity(0.95), location: 0.86)],
                           startPoint: .top, endPoint: .bottom)
        }
        .padding(.bottom, -70)
        .opacity(images.isEmpty ? 0 : 1)
        .animation(.easeOut(duration: 0.6), value: images.count)
        .task { await covers.load() }
    }

    private func column(_ images: [NSImage], width: CGFloat, gap: CGFloat, visible: CGFloat, speed: Double, phase: Double) -> some View {
        let height = width * 1.5
        let span = CGFloat(max(images.count, 1)) * (height + gap)
        // Enough copies that a full span of scrolling still fills the wall.
        let copies = images.isEmpty ? 0 : Int((visible / span).rounded(.up)) + 2
        let travel = (t * speed + phase * Double(span)).truncatingRemainder(dividingBy: Double(span))
        let shift = CGFloat(travel < 0 ? travel + Double(span) : travel)
        return VStack(spacing: gap) {
            ForEach(0..<(images.count * copies), id: \.self) { index in
                Image(nsImage: images[index % images.count])
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 1))
            }
        }
        .offset(y: -shift)
        .frame(width: width, alignment: .top)
    }
}

// Covers for the wall: the games installed in this Mac's Steam, from Steam's own library
// cache. A Mac without them gets a fixed set from Steam's CDN, so no game art ships with
// Bridgeplay.
@MainActor
@Observable
final class GameCovers {
    static let shared = GameCovers()

    struct Cover {
        let image: NSImage
        let name: String?
    }

    private(set) var covers: [Cover] = []
    var images: [NSImage] { covers.map(\.image) }
    @ObservationIgnored private var started = false

    // Windows-only games shown on bridgeplay.dev.
    static let fallback = [1139900, 1151640, 1222700, 1364780, 1426210, 1778820, 1850570, 1888930,
                           1971870, 2001120, 2138710, 2651280, 292030, 2968420, 3405340, 3669870]

    func load() async {
        guard !started else { return }
        started = true
        let local = await Task.detached(priority: .utility) { Self.localCovers(limit: 16) }.value
        if local.count >= 6 {
            covers = local
            return
        }
        var fetched: [Cover] = local
        await withTaskGroup(of: NSImage?.self) { group in
            for id in Self.fallback {
                group.addTask {
                    guard let url = URL(string: "https://cdn.cloudflare.steamstatic.com/steam/apps/\(id)/library_600x900.jpg"),
                          let (data, response) = try? await URLSession.shared.data(from: url),
                          (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
                    return NSImage(data: data)
                }
            }
            for await image in group { if let image { fetched.append(Cover(image: image, name: nil)) } }
        }
        covers = fetched
    }

    nonisolated static func localCovers(limit: Int) -> [Cover] {
        let cache = SupportPaths.Steam.userData.appending(path: "appcache/librarycache")
        let fm = FileManager.default
        var titles: [String: String?] = [:]
        for library in PrefixStore.libraries() {
            let names = (try? fm.contentsOfDirectory(atPath: library.steamapps.path(percentEncoded: false))) ?? []
            for name in names where name.hasPrefix("appmanifest_") && name.hasSuffix(".acf") {
                let id = String(name.dropFirst("appmanifest_".count).dropLast(".acf".count))
                let text = try? String(contentsOf: library.steamapps.appending(path: name), encoding: .utf8)
                titles[id] = text.flatMap(Self.title(inManifest:))
            }
        }
        var images: [Cover] = []
        for id in titles.keys.sorted() {
            let folder = cache.appending(path: id)
            let direct = folder.appending(path: "library_600x900.jpg")
            var file: URL? = fm.fileExists(atPath: direct.path(percentEncoded: false)) ? direct : nil
            if file == nil, let subfolders = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
                file = subfolders.lazy.map { $0.appending(path: "library_600x900.jpg") }
                    .first { fm.fileExists(atPath: $0.path(percentEncoded: false)) }
            }
            if let file, let image = NSImage(contentsOf: file) { images.append(Cover(image: image, name: titles[id] ?? nil)) }
            if images.count == limit { break }
        }
        return images
    }

    // The "name" value of a Steam appmanifest_<id>.acf.
    nonisolated static func title(inManifest text: String) -> String? {
        for line in text.split(separator: "\n") {
            let fields = line.split(separator: "\"", omittingEmptySubsequences: true)
                .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if fields.count >= 2, fields[0] == "name" { return fields[1] }
        }
        return nil
    }
}
