import AVFoundation
import AppKit

@main
struct Checks {
  static func main() async throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    let size = CGSize(width: 640, height: 360)
    for (name, art) in Landscape.recipes {
      let decoded = try JSONDecoder().decode(Landscape.self, from: JSONEncoder().encode(art))
      precondition(decoded == art)
      func pixels(_ phase: Double) throws -> Data {
        try decoded.image(size: size, phase: phase).dataProvider!.data! as Data
      }
      let first = try pixels(0)
      let last = try pixels(1)
      let middle = try pixels(0.35)
      precondition(first == last && first != middle)
      print("Loop and persistence passed for", name)
      if let samples = ProcessInfo.processInfo.environment["STRATA_SAMPLES"] {
        try art.save(
          to: URL(fileURLWithPath: samples).appendingPathComponent(name + ".png"), phase: 0.12,
          scale: 0.25)
      }
    }
    var scene = Landscape()
    for format in Format.allCases {
      scene.format = format
      let url = dir.appendingPathComponent("frame.png")
      try scene.save(to: url, phase: 0.25, scale: 1)
      let bitmap = NSBitmapImageRep(data: try Data(contentsOf: url))!
      precondition(
        bitmap.pixelsWide == Int(format.size.width) && bitmap.pixelsHigh == Int(format.size.height))
    }
    scene.duration = 2
    let url = dir.appendingPathComponent("movie.mp4")
    try await scene.movie(to: url, longEdge: 1280, fps: 24) { _ in }
    let asset = AVURLAsset(url: url)
    let duration = try await asset.load(.duration)
    let tracks = try await asset.loadTracks(withMediaType: .video)
    let actualSize = try await tracks[0].load(.naturalSize)
    precondition(abs(duration.seconds - 2) < 0.02 && actualSize == scene.movieSize(longEdge: 1280))
    let original = try Data(contentsOf: url)
    let task = Task { try await scene.movie(to: url, longEdge: 1280, fps: 24) { _ in } }
    task.cancel()
    do {
      try await task.value
      fatalError("Cancellation ignored")
    } catch is CancellationError {}
    let after = try Data(contentsOf: url)
    precondition(original == after)
    print("PNG sizes, MP4 dimensions, timing and cancellation passed")
  }
}
