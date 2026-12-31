import SwiftUI

@main
struct StrataApp: App {
  var body: some Scene {
    Window("Strata", id: "studio") {
      Studio().preferredColorScheme(.dark)
    }
    .windowStyle(.hiddenTitleBar)
    .defaultSize(width: 1210, height: 790)
    .commands { CommandGroup(replacing: .undoRedo) {} }
    Settings {
      Preferences().frame(width: 380).padding(20)
    }
  }
}

struct Preferences: View {
  @AppStorage("autoplay") var autoplay = true
  @AppStorage("previewFPS") var fps = 24
  @AppStorage("pauseBackground") var pauseBackground = true
  var body: some View {
    Form {
      Toggle("Play on launch", isOn: $autoplay)
      Toggle("Pause in background", isOn: $pauseBackground)
      Picker("Preview rate", selection: $fps) {
        ForEach([12, 24, 30], id: \.self) { Text("\($0) fps") }
      }
      Text("Reduce Motion starts the preview paused. Export uses its own frame rate.").font(
        .caption
      ).foregroundStyle(.secondary)
    }
  }
}

enum Panel: String, CaseIterable {
  case scenes = "Scenes"
  case design = "Design"
  case motion = "Motion"
  case camera = "Camera"
}

extension Color {
  static let coral = Color(red: 1, green: 0.68, blue: 0.47)
}

struct Studio: View {
  @State private var session = Session()
  @State private var panel = Panel.scenes
  @State private var playing = false
  @State private var position = 0.0
  @State private var anchor = Date()
  @State private var showExport = false
  @State private var showWallpaper = false
  @State private var showSave = false
  @State private var name = ""
  @State private var focus = false
  @State private var resume = false
  @State private var seeking = false
  @Environment(\.accessibilityReduceMotion) var reduceMotion
  @Environment(\.scenePhase) var scenePhase
  @AppStorage("autoplay") var autoplay = true
  @AppStorage("previewFPS") var fps = 24
  @AppStorage("pauseBackground") var pauseBackground = true
  @AppStorage("movieEdge") var edge = 1920
  @AppStorage("movieFPS") var movieFPS = 24
  @AppStorage("scale") var scale = 1.0
  @AppStorage("movie") var movie = false

  private var art: Landscape { session.art }
  private var running: Bool {
    playing && (!pauseBackground || scenePhase == .active) && !session.busy
  }
  func time(_ date: Date) -> Double {
    (position + max(0, date.timeIntervalSince(anchor)) / art.duration).truncatingRemainder(
      dividingBy: 1)
  }
  var now: Double { running ? time(Date()) : position }
  func seek(_ phase: Double) {
    seeking = running
    playing = false
    position = phase
  }

  var body: some View {
    HStack(spacing: 0) {
      VStack(spacing: 18) {
        if !focus { toolbar }
        TimelineView(.animation(minimumInterval: 1 / Double(fps), paused: !running)) { tick in
          let phase = running ? time(tick.date) : position
          VStack(spacing: 18) {
            Artwork(art: art, phase: phase)
              .clipShape(.rect(cornerRadius: focus ? 0 : 14))
              .shadow(color: .black.opacity(0.38), radius: 14, y: 8)
              .frame(maxWidth: .infinity, maxHeight: .infinity)
              .contentShape(Rectangle())
              .onTapGesture(count: 2) { focus.toggle() }
            if !focus { transport(phase) }
          }
        }
        if !focus { footer }
      }.padding(focus ? 0 : 24).padding(.top, focus ? 0 : 20)
      if !focus {
        Divider()
        Inspector(
          session: session, panel: $panel, seek: seek,
          save: {
            name = "\(art.title) · \(art.seed)"
            showSave = true
          }
        )
        .frame(width: 336).background(.white.opacity(0.036))
      }
    }
    .overlay(alignment: .topTrailing) {
      if focus {
        Button {
          focus = false
        } label: {
          Image(systemName: "arrow.down.right.and.arrow.up.left").padding(9)
        }
        .buttonStyle(.plain).background(.ultraThinMaterial, in: Circle()).padding(26).help(
          "Exit focus mode")
      }
    }
    .frame(minWidth: 960, minHeight: 660)
    .background(Color(white: 0.078).ignoresSafeArea())
    .tint(.coral)
    .onAppear { playing = autoplay && !reduceMotion }
    .onChange(of: running) { old, active in
      if old && !seeking { position = time(Date()) }
      seeking = false
      if active { anchor = Date() }
    }
    .onChange(of: art.duration) { old, _ in
      if running {
        let date = Date()
        position = (position + date.timeIntervalSince(anchor) / old).truncatingRemainder(
          dividingBy: 1)
        anchor = date
      }
    }
    .onChange(of: reduceMotion) { if reduceMotion { playing = false } }
    .onKeyPress(.space) {
      playing.toggle()
      return .handled
    }
    .onExitCommand { focus = false }
    .alert("Save scene", isPresented: $showSave) {
      TextField("Scene name", text: $name)
      Button("Cancel", role: .cancel) {}
      Button("Save") {
        session.favorites.insert(Favorite(name: name, art: art), at: 0)
        panel = .scenes
      }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
    .alert("Set desktop wallpaper?", isPresented: $showWallpaper) {
      Button("Cancel", role: .cancel) {}
      Button("Set wallpaper") { session.wallpaper(phase: position) }
    } message: {
      Text(
        "Use the paused frame on the display containing this window. A full-size PNG will be kept in Application Support."
      )
    }
    .alert(
      "Strata",
      isPresented: Binding(get: { session.error != nil }, set: { _ in session.error = nil })
    ) {
      Button("OK") {}
    } message: {
      Text(session.error ?? "")
    }
  }

  var toolbar: some View {
    HStack(spacing: 14) {
      Image(systemName: "mountain.2.fill").foregroundStyle(Color.coral).font(.title2)
      Text("Strata").font(.title2.bold())
      Divider().frame(height: 18)
      Button {
        session.undo()
      } label: {
        Image(systemName: "arrow.uturn.backward")
      }
      .disabled(!session.canUndo).keyboardShortcut("z").help("Undo")
      Button {
        session.redo()
      } label: {
        Image(systemName: "arrow.uturn.forward")
      }
      .disabled(!session.canRedo).keyboardShortcut("z", modifiers: [.command, .shift]).help("Redo")
      Spacer()
      Button {
        session.art.seed = Int.random(in: 1...999999)
      } label: {
        Label("Shuffle", systemImage: "shuffle")
      }.keyboardShortcut("r")
      Button {
        focus = true
      } label: {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
      }.keyboardShortcut("f", modifiers: [.command, .shift]).help("Focus mode")
      Button {
        seek(now)
        showExport = true
      } label: {
        Label("Export", systemImage: "square.and.arrow.up").fontWeight(.semibold).padding(
          .horizontal, 16
        ).padding(.vertical, 9)
          .foregroundStyle(.black).background(Color.coral, in: Capsule())
      }.keyboardShortcut("e").disabled(session.busy)
        .popover(isPresented: $showExport, arrowEdge: .bottom) { exportPanel }
    }.buttonStyle(.plain)
  }

  func transport(_ phase: Double) -> some View {
    HStack(spacing: 14) {
      Button {
        playing.toggle()
      } label: {
        Image(systemName: playing ? "pause.fill" : "play.fill").frame(width: 34, height: 34)
          .background(.white.opacity(0.1), in: Circle())
      }.buttonStyle(.plain).help("Play or pause")
      Button {
        seek(0)
      } label: {
        Image(systemName: "backward.end.fill")
      }.buttonStyle(.plain).help("First frame")
      Slider(
        value: Binding(get: { phase }, set: { seek($0) }), in: 0...1,
        onEditingChanged: { active in
          if active {
            resume = playing
            seek(phase)
          } else if resume {
            playing = true
          }
        }
      ).accessibilityLabel("Loop position")
      Text(String(format: "%04.1f / %02.0fs", phase * art.duration, art.duration)).font(
        .system(.caption, design: .monospaced))
    }
  }

  @ViewBuilder var footer: some View {
    HStack {
      if session.busy {
        ProgressView(value: session.progress > 0 ? session.progress : nil).progressViewStyle(
          .linear)
        Text(
          session.progress > 0
            ? session.progress.formatted(.percent.precision(.fractionLength(0))) : "Rendering…")
        if session.progress > 0 { Button("Cancel") { session.job?.cancel() } }
      } else if let url = session.output {
        Label("Saved", systemImage: "checkmark.circle.fill").foregroundStyle(.mint)
        Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        Spacer()
        Button("Dismiss") { session.output = nil }
      } else {
        Text(art.title).fontWeight(.semibold)
        Text("#\(String(art.seed))").foregroundStyle(.secondary)
        Spacer()
        Text("\(Int(art.format.size.width)) × \(Int(art.format.size.height))").monospacedDigit()
          .foregroundStyle(.secondary)
        Picker("Canvas", selection: Bindable(session).art.format) {
          ForEach(Format.allCases, id: \.self) { Text($0.rawValue) }
        }.labelsHidden().fixedSize()
      }
    }.frame(height: 30)
  }

  var exportPanel: some View {
    let size =
      movie
      ? art.movieSize(longEdge: edge)
      : CGSize(width: art.format.size.width * scale, height: art.format.size.height * scale)
    return VStack(alignment: .leading, spacing: 16) {
      Text("Export landscape").font(.headline)
      Picker("File", selection: $movie) {
        Text("PNG frame").tag(false)
        Text("MP4 loop").tag(true)
      }.labelsHidden().pickerStyle(.segmented)
      if movie {
        Picker("Long edge", selection: $edge) {
          ForEach([1280, 1920, 2560, 3840], id: \.self) { Text("\(String($0)) px") }
        }
        Picker("Frame rate", selection: $movieFPS) {
          ForEach([24, 30, 60], id: \.self) { Text("\($0) fps") }
        }
      } else {
        Picker("Scale", selection: $scale) {
          ForEach([0.25, 0.5, 1.0], id: \.self) { Text($0.formatted(.percent)) }
        }
      }
      Text(
        "\(Int(size.width)) × \(Int(size.height))  ·  "
          + (movie ? "\(Int(art.duration))s silent loop" : "Current frame")
      ).foregroundStyle(.secondary)
      Button(movie ? "Save movie…" : "Save image…") {
        showExport = false
        session.export(movie: movie, phase: position, scale: scale, edge: edge, fps: movieFPS)
      }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
      Divider()
      Button("Set current frame as wallpaper…") {
        showExport = false
        showWallpaper = true
      }
    }.padding(20).frame(width: 310)
  }
}

struct Artwork: View {
  let art: Landscape
  let phase: Double
  var body: some View {
    Canvas { context, size in
      context.withCGContext { art.draw($0, size: size, phase: phase) }
    }.aspectRatio(art.format.size, contentMode: .fit)
      .accessibilityLabel("\(art.title) landscape")
  }
}
