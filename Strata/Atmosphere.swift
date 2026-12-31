import CoreGraphics
import Foundation

enum Effect: String, Codable, CaseIterable {
  case drift = "Ridge parallax"
  case orbit = "Solar orbit"
  case twinkle = "Twinkling stars"
  case aurora = "Aurora"
  case meteors = "Meteor shower"
  case clouds = "Cloud bands"
  case birds = "Migrating birds"
  case mist = "Valley mist"
  case lake = "Rippling lake"
}
enum Weather: String, Codable, CaseIterable {
  case clear = "Clear"
  case rain = "Rain"
  case snow = "Snow"
  case fireflies = "Fireflies"
  case petals = "Petals"
  case embers = "Embers"
}

struct Shot: Codable, Equatable {
  var zoom = 1.0, x = 0.5, y = 0.5
}

struct Camera: Codable, Equatable {
  var start = Shot(), end = Shot()
  // Cosine interpolation brings both keyframes to rest before reversing.
  func sample(_ phase: Double) -> Shot {
    let t = (1 - cos(phase * 2 * .pi)) / 2
    func mix(_ a: Double, _ b: Double) -> Double { a + t * (b - a) }
    return Shot(zoom: mix(start.zoom, end.zoom), x: mix(start.x, end.x), y: mix(start.y, end.y))
  }
}

struct Atmosphere {
  let context: CGContext
  let size: CGSize
  let phase: Double
  let art: Landscape
  let colors: [CGColor]
  var w: Double { size.width }
  var h: Double { size.height }
  var unit: Double { min(w, h) }
  var angle: Double { phase * 2 * .pi }

  // Independent particle IDs keep each layer stable when other effects change.
  func noise(_ i: Int) -> Double {
    let n = sin(Double(i) * 127.1 + Double(art.seed) * 311.7) * 43758.5453
    return n - floor(n)
  }
  func wrap(_ x: Double) -> Double { x - floor(x) }
  func band(
    _ x: Double, _ y: Double, _ width: Double, _ height: Double, _ color: CGColor, _ opacity: Double
  ) {
    context.saveGState()
    defer { context.restoreGState() }
    context.translateBy(x: x, y: y)
    context.scaleBy(x: width, y: height)
    let stops = [color.copy(alpha: opacity)!, color.copy(alpha: 0)!]
    let gradient = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: stops as CFArray, locations: nil)!
    context.drawRadialGradient(
      gradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1, options: [])
  }
  func mist(_ base: Double, _ depth: Double) {
    band(
      w * (0.5 + 0.38 * sin(angle + depth * 7)), base + h * 0.05, w * 0.65, h * 0.082, colors[2],
      0.19)
  }
  func clouds() {
    for i in 0..<18 {
      let x = wrap(noise(i) + phase * (art.wind < 0 ? -1 : 1))
      let y = noise(i + 18) * 0.32 + 0.08
      band(
        (x * 1.8 - 0.4) * w, y * h, (0.11 + noise(i + 40) * 0.26) * w, 0.016 * h, colors[3], 0.18)
    }
  }
  func aurora() {
    context.saveGState()
    defer { context.restoreGState() }
    context.setBlendMode(.screen)
    for i in 0..<100 {
      let x = Double(i) / 99
      let y = 0.16 + sin(x * 7 + angle) * 0.044 + sin(x * 21 - angle) * 0.022
      let tint = CGColor(
        srgbRed: 0.19, green: 0.84, blue: 0.68 + 0.3 * sin(x * 6 + angle), alpha: 1)
      band(x * w, y * h, w * 0.027, h * (0.07 + noise(i) * 0.1), tint, 0.17)
    }
  }
  func meteors() {
    for i in 0..<5 {
      let t = wrap(phase + noise(i))
      guard t < 0.16 else { continue }
      let x = w * (noise(i + 12) - t)
      let y = h * (noise(i + 21) * 0.26 + t)
      context.setStrokeColor(colors[3].copy(alpha: sin(.pi * t / 0.16))!)
      context.setLineWidth(unit * 0.0016)
      context.strokeLineSegments(between: [
        CGPoint(x: x, y: y), CGPoint(x: x + w * 0.045, y: y - h * 0.045),
      ])
    }
  }
  func birds() {
    context.setStrokeColor(colors[5])
    context.setLineWidth(unit * 0.002)
    context.setLineCap(.round)
    for i in 0..<7 {
      let t = Double(i)
      let x = w * (wrap(phase + 0.38) * 1.5 - 0.25 - abs(t - 3) * 0.035)
      let y = h * (0.28 + t * 0.014 + 0.035 * sin(angle))
      let r = unit * 0.014
      let flap = sin(angle * 9 + t) * r * 0.54
      context.beginPath()
      context.move(to: CGPoint(x: x - r, y: y + flap))
      for j in 0...1 {
        let xx = x + Double(j) * r
        context.addQuadCurve(
          to: CGPoint(x: xx, y: y + (j == 0 ? 0 : flap)),
          control: CGPoint(x: xx - r / 2, y: y - r * 0.48))
      }
      context.strokePath()
    }
  }
  func lake() {
    let top = h * 0.736
    let gradient = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: [colors[4], colors[5], colors[6]] as CFArray, locations: nil)!
    context.drawLinearGradient(
      gradient, start: CGPoint(x: 0, y: top), end: CGPoint(x: 0, y: h), options: [])
    let sun = art.sun + (art.effects.contains(.orbit) ? 0.09 * sin(angle) : 0)
    for i in 0..<280 {
      let y = noise(i)
      let glint = i < 100
      let mid = glint ? sun + (noise(i + 300) - 0.5) * (0.06 + y * 0.28) : noise(i + 300)
      let x = mid + 0.012 * sin(angle * 2 + Double(i))
      let width = w * (0.002 + noise(i + 700) * 0.055) * (0.68 + 0.32 * cos(angle * 3 + Double(i)))
      let color = glint ? colors[3] : colors[2]
      context.setFillColor(color.copy(alpha: (glint ? 0.7 : 0.19) * (1 - y * 0.86))!)
      context.fillEllipse(
        in: CGRect(
          x: x * w - width / 2, y: top + y * (h - top), width: width, height: unit * 0.0025))
    }
  }
  func particles() {
    for i in 0..<Int(380 * art.density) {
      let d = noise(i + 500)
      let rising = art.weather == .embers || art.weather == .fireflies
      let cycles = art.weather == .rain ? 5.0 : (rising ? -1.0 : 1.0)
      let t = wrap(noise(i) + phase * cycles)
      let y = (t * 1.08 - 0.04) * h
      let sway = art.weather == .rain ? 0 : sin(angle * 2 + Double(i)) * 0.034
      let x = (wrap(noise(i + 1000) + art.wind * t * 0.3 + sway) * 1.1 - 0.05) * w
      let r = unit * (0.001 + d * 0.004)
      switch art.weather {
      case .rain:
        context.setStrokeColor(colors[3].copy(alpha: 0.16 + d * 0.33)!)
        context.setLineWidth(unit * 0.001)
        context.strokeLineSegments(between: [
          CGPoint(x: x, y: y), CGPoint(x: x + w * art.wind * 0.006, y: y + h * 0.022),
        ])
      case .snow:
        context.setFillColor(CGColor(gray: 1, alpha: 0.38 + d * 0.52))
        context.fillEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
      case .petals:
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.rotate(by: angle * 2 + d * 10)
        context.setFillColor(CGColor(srgbRed: 1, green: 0.69, blue: 0.8, alpha: 0.8))
        context.fillEllipse(in: CGRect(x: -r, y: -r, width: r * 3.4, height: r * 1.7))
        context.restoreGState()
      case .fireflies, .embers:
        let opacity = (0.55 + 0.45 * sin(angle * 3 + Double(i))) * sin(.pi * t)
        let tint =
          art.weather == .embers ? CGColor(srgbRed: 1, green: 0.39, blue: 0.1, alpha: 1) : colors[3]
        band(x, y, r * 3, r * 3, tint, opacity)
      case .clear: break
      }
    }
  }
}
