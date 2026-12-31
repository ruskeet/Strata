import SwiftUI

enum Palette: String, Codable, CaseIterable {
  case ember = "Afterglow"
  case fjord = "Fjord"
  case iris = "Ultraviolet"
  case dune = "Oasis"
  case midnight = "Eclipse"
  case pine = "Boreal"
  case mist = "Porcelain"
  case rose = "Sakura"
  var swatches: [Int] {
    let hex: [Int]
    switch self {
    case .ember: hex = [0x402654, 0xe76574, 0xffbc74, 0xffefb5, 0xd86059, 0x331937, 0x100f24]
    case .fjord: hex = [0x092540, 0x43899a, 0xd9dec2, 0xfff8d3, 0x4c9091, 0x143348, 0x061625]
    case .iris: hex = [0x211448, 0x8856d1, 0xff9ec6, 0xffd5ec, 0xb069be, 0x352267, 0x100d2b]
    case .dune: hex = [0x236267, 0xb6c4a0, 0xffd38f, 0xfff4be, 0xe39857, 0x874238, 0x281931]
    case .midnight: hex = [0x03051a, 0x1f3768, 0x6482ae, 0xeafaff, 0x375983, 0x111830, 0x040611]
    case .pine: hex = [0x061d31, 0x137668, 0xe5d487, 0xffefb5, 0x389180, 0x123742, 0x04151b]
    case .mist: hex = [0x586579, 0xa7b7c8, 0xffebd5, 0xfff9f2, 0xa39599, 0x404459, 0x181725]
    case .rose: hex = [0x613970, 0xfa98aa, 0xffddbe, 0xfffbed, 0xf3909e, 0x942f62, 0x310f37]
    }
    return hex
  }
  var colors: [CGColor] { Self.convert(swatches) }
  static func convert(_ hex: [Int]) -> [CGColor] {
    hex.map {
      CGColor(
        srgbRed: CGFloat($0 >> 16) / 255, green: CGFloat($0 >> 8 & 255) / 255,
        blue: CGFloat($0 & 255) / 255, alpha: 1)
    }
  }
}

enum Format: String, Codable, CaseIterable {
  case wide = "Desktop"
  case tall = "Phone"
  case square = "Square"
  case ultra = "Ultrawide"
  case laptop = "Laptop"
  var size: CGSize {
    switch self {
    case .ultra: return CGSize(width: 5120, height: 2160)
    case .laptop: return CGSize(width: 3840, height: 2400)
    case .wide: return CGSize(width: 3840, height: 2160)
    case .tall: return CGSize(width: 2160, height: 3840)
    case .square: return CGSize(width: 3000, height: 3000)
    }
  }
}

struct Landscape: Codable, Equatable {
  var seed = 427
  var palette = Palette.ember
  var layers = 7.0
  var relief = 0.64
  var sun = 0.66
  var stars = true
  var format = Format.wide

  var custom: [Int]?
  var altitude = 0.32
  var radius = 0.125
  var glow = 0.46
  var density = 0.55
  var duration = 10.0
  var wind = 0.22
  var effects: Set<Effect> = [.clouds, .twinkle, .drift, .birds, .mist]
  var weather = Weather.clear
  var camera = Camera()
  var colors: [CGColor] { Palette.convert(custom ?? palette.swatches) }
  var title: String { custom == nil ? palette.rawValue : "Custom" }

  func draw(_ c: CGContext, size: CGSize, phase: Double = 0) {
    let phase = phase - floor(phase)
    let angle = phase * 2 * Double.pi
    c.saveGState()
    defer { c.restoreGState() }
    c.clip(to: CGRect(origin: .zero, size: size))
    let w = size.width
    let h = size.height
    let unit = min(w, h)
    let colors = self.colors
    let shot = camera.sample(phase)
    c.translateBy(x: -w * (shot.zoom - 1) * shot.x, y: -h * (shot.zoom - 1) * shot.y)
    c.scaleBy(x: shot.zoom, y: shot.zoom)
    let sky = Atmosphere(context: c, size: size, phase: phase, art: self, colors: colors)
    var state = UInt64(truncatingIfNeeded: seed)
    func random() -> CGFloat {
      state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return CGFloat(state >> 32) / 4_294_967_296
    }
    func gradient(_ stops: [CGColor]) -> CGGradient {
      CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops as CFArray,
        locations: nil)!
    }
    func vertical(_ stops: [CGColor], _ start: CGFloat, _ end: CGFloat) {
      c.drawLinearGradient(
        gradient(stops), start: CGPoint(x: 0, y: start), end: CGPoint(x: 0, y: end),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    vertical(Array(colors.prefix(3)), 0, h * 0.57)
    if effects.contains(.aurora) { sky.aurora() }
    if stars {
      c.setFillColor(colors[3])
      for i in 0..<Int(440 * density) {
        let x = random() * w
        let y = random() * h * 0.4
        let r = unit * (0.00045 + random() * 0.0013)
        let shimmer = effects.contains(.twinkle) ? 0.6 + 0.4 * sin(angle * 3 + CGFloat(i) * 91) : 1
        c.setAlpha((1 - y / (h * 0.4)) * random() * shimmer)
        c.fillEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
      }
      c.setAlpha(1)
    }
    state = UInt64(truncatingIfNeeded: seed)
    if effects.contains(.meteors) { sky.meteors() }
    let offset = effects.contains(.orbit) ? 0.09 : 0
    let center = CGPoint(
      x: w * (sun + offset * sin(angle)), y: h * (altitude + offset * cos(angle)))
    let radius = unit * self.radius
    let glow = gradient([colors[3].copy(alpha: self.glow)!, colors[3].copy(alpha: 0)!])
    c.drawRadialGradient(
      glow, startCenter: center, startRadius: radius, endCenter: center, endRadius: radius * 3.2,
      options: [])
    c.setFillColor(colors[3])
    c.fillEllipse(
      in: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))

    if effects.contains(.clouds) { sky.clouds() }
    if effects.contains(.birds) { sky.birds() }
    for i in 0..<Int(layers) {
      let t = CGFloat(i) / (layers - 1)
      let base = h * (0.46 + t * 0.455)
      let phases = (0..<8).map { _ in random() * 6.283 }
      let ridge = CGMutablePath()
      ridge.move(to: CGPoint(x: 0, y: h))
      for j in 0...1200 {
        let x = CGFloat(j) / 1200
        let u = x + (effects.contains(.drift) ? sin(angle) * 0.024 * (0.2 + t) : 0)
        var wave = 0.0
        var frequency = 6.0
        var amplitude = 0.109
        for phase in phases {
          wave += sin(u * frequency + phase) * amplitude
          frequency *= 2.19
          amplitude *= 0.49
        }
        let valley = 0.065 - abs(u - sun) * 0.25
        let y = base + h * relief * (wave + valley * (1 - t))
        ridge.addLine(to: CGPoint(x: x * w, y: y))
      }
      ridge.addLine(to: CGPoint(x: w, y: h))
      ridge.closeSubpath()
      c.saveGState()
      c.addPath(ridge)
      c.clip()
      func shade(_ depth: CGFloat) -> CGColor {
        let index = depth < 0.6 ? 4 : 5
        let a = colors[index].components!
        let b = colors[index + 1].components!
        let f = min(1, max(0, index == 4 ? depth / 0.6 : (depth - 0.6) / 0.4))
        let rgb = (0...2).map { a[$0] * (1 - f) + b[$0] * f }
        return CGColor(srgbRed: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1)
      }
      vertical([shade(t - 0.07), shade(t + 0.17)], base - h * 0.08, base + h * 0.18)
      c.restoreGState()
      if effects.contains(.mist) && i % 2 == 0 { sky.mist(base, t) }
    }
    if effects.contains(.lake) { sky.lake() }
    if weather != .clear { sky.particles() }
  }

  static var recipes: [(String, Landscape)] {
    var night = Landscape(seed: 31, palette: .midnight)
    night.effects = [.twinkle, .meteors, .aurora, .lake, .mist]
    night.radius = 0.068
    night.camera.end = Shot(zoom: 1.18, x: 0.8, y: 0.2)
    var winter = Landscape(seed: 541, palette: .mist)
    winter.weather = .snow
    winter.effects = [.clouds, .mist, .drift]
    var storm = Landscape(seed: 840, palette: .fjord)
    storm.effects = [.clouds, .lake, .mist]
    storm.weather = .rain
    storm.wind = -0.65
    var petals = Landscape(seed: 352, palette: .rose)
    petals.weather = .petals
    petals.effects = [.orbit, .birds, .mist, .clouds]
    var forest = Landscape(seed: 98, palette: .pine)
    forest.weather = .fireflies
    forest.effects = [.lake, .drift, .twinkle, .mist]
    return [
      ("Golden hour", Landscape()), ("Polar lights", night), ("First snow", winter),
      ("Monsoon", storm), ("Hanami", petals), ("Firefly bay", forest),
    ]
  }
}
