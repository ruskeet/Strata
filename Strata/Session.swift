import SwiftUI
import UniformTypeIdentifiers

struct Favorite: Codable, Identifiable {
  var id = UUID()
  var name: String
  var art: Landscape
}

@MainActor @Observable
final class Session {
  private var undoStack = [Landscape]()
  private var redoStack = [Landscape]()
  private var restoring = false
  private var editing = false
  private var initial: Landscape?
  var canUndo: Bool { !undoStack.isEmpty }
  var canRedo: Bool { !redoStack.isEmpty }

  var art: Landscape = read("scene.v1") ?? Landscape() {
    didSet {
      guard art != oldValue else { return }
      if !restoring && !editing { record(oldValue) }
      if !editing { store(art, "scene.v1") }
    }
  }
  var favorites: [Favorite] = read("favorites.v1") ?? [] {
    didSet { store(favorites, "favorites.v1") }
  }
  var error: String?
  var output: URL?
  var progress = 0.0
  var job: Task<Void, Never>?
  var busy: Bool { job != nil }

  private static func read<T: Decodable>(_ key: String) -> T? {
    guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
    return try? JSONDecoder().decode(T.self, from: data)
  }
  private func store<T: Encodable>(_ value: T, _ key: String) {
    do { UserDefaults.standard.set(try JSONEncoder().encode(value), forKey: key) } catch {
      self.error = error.localizedDescription
    }
  }
  private func record(_ old: Landscape) {
    undoStack.append(old)
    if undoStack.count > 80 { undoStack.removeFirst() }
    redoStack.removeAll()
  }
  func drag(_ active: Bool) {
    if active {
      initial = art
    } else if let initial, initial != art {
      record(initial)
      store(art, "scene.v1")
    }
    editing = active
    if !active { initial = nil }
  }
  func undo() {
    guard let old = undoStack.popLast() else { return }
    restoring = true
    redoStack.append(art)
    art = old
    restoring = false
  }
  func redo() {
    guard let next = redoStack.popLast() else { return }
    restoring = true
    undoStack.append(art)
    art = next
    restoring = false
  }

  func export(movie: Bool, phase: Double, scale: Double, edge: Int, fps: Int) {
    guard !busy else { return }
    let panel = NSSavePanel()
    panel.allowedContentTypes = movie ? [.mpeg4Movie] : [.png]
    panel.nameFieldStringValue = "Strata-\(art.title)-\(art.seed)." + (movie ? "mp4" : "png")
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let snapshot = art
    output = nil
    progress = 0
    job = Task {
      defer { job = nil }
      do {
        if movie {
          try await snapshot.movie(to: url, longEdge: edge, fps: fps) { value in
            Task { @MainActor in self.progress = value }
          }
        } else {
          try await Task.detached { try snapshot.save(to: url, phase: phase, scale: scale) }.value
        }
        output = url
      } catch is CancellationError {} catch { self.error = error.localizedDescription }
    }
  }

  func wallpaper(phase: Double) {
    guard !busy, let screen = NSScreen.main else { return }
    let snapshot = art
    output = nil
    progress = 0
    job = Task {
      defer { job = nil }
      do {
        let folder = try FileManager.default.url(
          for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        ).appendingPathComponent("Strata/Wallpapers")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("\(UUID()).png")
        try await Task.detached { try snapshot.save(to: url, phase: phase, scale: 1) }.value
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [:])
        output = url
      } catch { self.error = error.localizedDescription }
    }
  }
}
