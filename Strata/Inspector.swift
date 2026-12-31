import SwiftUI

struct Inspector: View {
  @Bindable var session: Session
  @Binding var panel: Panel
  let seek: (Double) -> Void
  let save: () -> Void
  @State private var end = false
  @State private var deleting: Favorite?
  var art: Landscape { session.art }

  var body: some View {
    VStack(spacing: 16) {
      HStack {
        Text("Studio").font(.title3.bold())
        Spacer()
        Button("Reset") { session.art = Landscape() }.buttonStyle(.plain).foregroundStyle(
          .secondary)
        Button(action: save) { Label("Save", systemImage: "bookmark") }.keyboardShortcut("s")
      }
      Picker("Tools", selection: $panel) {
        ForEach(Panel.allCases, id: \.self) { Text($0.rawValue) }
      }.labelsHidden().pickerStyle(.segmented)
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          switch panel {
          case .scenes: scenes
          case .design: design
          case .motion: motion
          case .camera: camera
          }
        }.padding(3).padding(.bottom, 20).frame(maxWidth: .infinity, alignment: .leading)
      }.id(panel).scrollIndicators(.hidden)
    }.padding(.horizontal, 18).padding(.top, 49)
      .alert(
        "Remove saved scene?",
        isPresented: Binding(get: { deleting != nil }, set: { _ in deleting = nil }),
        presenting: deleting
      ) { item in
        Button("Cancel", role: .cancel) {}
        Button("Remove", role: .destructive) { session.favorites.removeAll { $0.id == item.id } }
      } message: { item in
        Text(item.name)
      }
  }
  func heading(_ text: String) -> some View {
    Text(text.uppercased()).font(.caption.bold()).tracking(1.3).foregroundStyle(.secondary)
  }
  @ViewBuilder var scenes: some View {
    heading("Starter collection")
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
      ForEach(Landscape.recipes, id: \.0) { name, scene in
        Button {
          var copy = scene
          copy.format = art.format
          session.art = copy
        } label: {
          VStack(alignment: .leading, spacing: 7) {
            Artwork(art: scene, phase: 0.12).clipShape(.rect(cornerRadius: 9))
            Text(name).font(.callout.weight(.medium))
          }
        }.buttonStyle(.plain)
      }
    }
    Divider()
    heading("My scenes · \(session.favorites.count)")
    if session.favorites.isEmpty {
      Text("Save a landscape with ⌘S to keep its colors, camera and motion together on this Mac.")
        .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
    LazyVStack {
      ForEach(session.favorites) { item in
        HStack {
          Button {
            session.art = item.art
          } label: {
            HStack {
              Artwork(art: item.art, phase: 0.12).frame(width: 58, height: 38).clipShape(
                .rect(cornerRadius: 5))
              Text(item.name).lineLimit(1)
              Spacer()
            }.contentShape(Rectangle())
          }
          Button {
            deleting = item
          } label: {
            Image(systemName: "trash")
          }.help("Remove scene")
        }.buttonStyle(.plain)
      }
    }
  }

  @ViewBuilder var design: some View {
    heading("Color story")
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
      ForEach(Palette.allCases, id: \.self) { p in
        Button {
          var copy = art
          copy.palette = p
          copy.custom = nil
          session.art = copy
        } label: {
          VStack(alignment: .leading, spacing: 5) {
            LinearGradient(
              colors: [0, 1, 2, 4, 5].map { Color(cgColor: p.colors[$0]) }, startPoint: .leading,
              endPoint: .trailing
            )
            .frame(height: 26).clipShape(.rect(cornerRadius: 6))
            .overlay(
              RoundedRectangle(cornerRadius: 8).inset(by: -2).stroke(
                art.custom == nil && art.palette == p ? .white : .clear, lineWidth: 1.5))
            Text(p.rawValue).font(.caption)
          }
        }.buttonStyle(.plain)
      }
    }
    DisclosureGroup("Edit seven colors") {
      ForEach(0..<7, id: \.self) { i in
        ColorPicker(
          [
            "Upper sky", "Sky", "Horizon", "Sun & stars", "Far ridge", "Middle ridge", "Foreground",
          ][i], selection: color(i), supportsOpacity: false)
      }
    }
    Divider()
    heading("Terrain")
    HStack {
      Text("Seed")
      TextField("Seed", value: $session.art.seed, format: .number.grouping(.never))
        .multilineTextAlignment(.trailing)
        .onChange(of: art.seed) { session.art.seed = min(999999, max(0, art.seed)) }
    }
    slider("Ridges", $session.art.layers, 3...12, 1)
    slider("Roughness", $session.art.relief)
    heading("Sky")
    slider("Sun position", $session.art.sun, 0.1...0.9)
    slider(
      "Sun height", Binding(get: { 1 - art.altitude }, set: { session.art.altitude = 1 - $0 }),
      0.5...0.9)
    slider("Sun radius", $session.art.radius, 0.02...0.25)
    slider("Halo", $session.art.glow)
    Toggle("Stars", isOn: $session.art.stars)
  }

  func color(_ i: Int) -> Binding<Color> {
    Binding(
      get: { Color(cgColor: art.colors[i]) },
      set: { value in
        guard let c = NSColor(value).usingColorSpace(.sRGB) else { return }
        var hex = art.custom ?? art.palette.swatches
        hex[i] =
          Int(round(c.redComponent * 255)) * 65536 + Int(round(c.greenComponent * 255)) * 256
          + Int(round(c.blueComponent * 255))
        session.art.custom = hex
      })
  }

  @ViewBuilder var motion: some View {
    heading("Loop")
    slider("Duration", $session.art.duration, 2...30, 1, " s")
    Picker("Weather", selection: $session.art.weather) {
      ForEach(Weather.allCases, id: \.self) { Text($0.rawValue) }
    }
    slider("Star & particle density", $session.art.density, 0.05...1)
    slider("Wind", $session.art.wind, -1...1)
    Divider()
    heading("Layers")
    ForEach(Effect.allCases, id: \.self) { effect in
      Toggle(
        effect.rawValue,
        isOn: Binding(
          get: { art.effects.contains(effect) },
          set: { active in
            if active {
              session.art.effects.insert(effect)
            } else {
              session.art.effects.remove(effect)
            }
          })
      ).toggleStyle(.switch).controlSize(.small).disabled(effect == .twinkle && !art.stars)
    }
    if !art.stars { Text("Enable Stars in Design to use twinkling.").foregroundStyle(.secondary) }
  }

  @ViewBuilder var camera: some View {
    let shot = end ? $session.art.camera.end : $session.art.camera.start
    heading("Camera keyframes")
    Text("The camera travels from A to B and back over one loop. Zoom in to move the focal point.")
      .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    HStack {
      ForEach([false, true], id: \.self) { key in
        Button {
          end = key
          seek(key ? 0.5 : 0)
        } label: {
          VStack {
            Artwork(art: art, phase: key ? 0.5 : 0).frame(maxWidth: .infinity, maxHeight: 110)
            Text(key ? "B · Midpoint" : "A · Start")
          }.padding(6).background(
            .white.opacity(end == key ? 0.14 : 0.04), in: .rect(cornerRadius: 9))
        }.buttonStyle(.plain)
      }
    }
    slider("Zoom", shot.zoom, 1...2.5)
    slider("Horizontal focus", shot.x).disabled(shot.wrappedValue.zoom == 1)
    slider("Vertical focus", shot.y).disabled(shot.wrappedValue.zoom == 1)
    Divider()
    Button("Slow push in") {
      session.art.camera = Camera(end: Shot(zoom: 1.3, x: art.sun, y: art.altitude))
    }
    Button("Pan across landscape") {
      session.art.camera = Camera(start: Shot(zoom: 1.35, x: 0), end: Shot(zoom: 1.35, x: 1))
    }
    Button("Reset camera") { session.art.camera = Camera() }
  }

  func slider(
    _ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double> = 0...1,
    _ step: Double = 0.01, _ unit: String = ""
  ) -> some View {
    VStack(spacing: 4) {
      HStack {
        Text(label)
        Spacer()
        Text(
          step == 1
            ? String(Int(value.wrappedValue)) + unit
            : value.wrappedValue.formatted(.percent.precision(.fractionLength(0)))
        )
        .monospacedDigit().foregroundStyle(.secondary)
      }
      Slider(
        value: Binding(
          get: { value.wrappedValue }, set: { value.wrappedValue = ($0 / step).rounded() * step }),
        in: range, onEditingChanged: session.drag
      )
      .accessibilityLabel(label)
    }
  }
}
