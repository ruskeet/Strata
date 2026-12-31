import AVFoundation
import AppKit

extension Landscape {
  func image(size: CGSize, phase: Double) throws -> CGImage {
    guard
      let c = CGContext(
        data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw CocoaError(.fileWriteUnknown) }
    c.translateBy(x: 0, y: size.height)
    c.scaleBy(x: 1, y: -1)
    draw(c, size: size, phase: phase)
    guard let image = c.makeImage() else { throw CocoaError(.fileWriteUnknown) }
    return image
  }

  func save(to url: URL, phase: Double, scale: Double) throws {
    let size = CGSize(width: format.size.width * scale, height: format.size.height * scale)
    let bitmap = NSBitmapImageRep(cgImage: try image(size: size, phase: phase))
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
      throw CocoaError(.fileWriteUnknown)
    }
    try data.write(to: url, options: .atomic)
  }

  func movieSize(longEdge: Int) -> CGSize {
    let s = format.size
    let ratio = Double(longEdge) / max(s.width, s.height)
    func even(_ value: Double) -> Double { (value * ratio / 2).rounded() * 2 }
    return CGSize(width: even(s.width), height: even(s.height))
  }

  func movie(to url: URL, longEdge: Int, fps: Int, progress: @escaping @Sendable (Double) -> Void)
    async throws
  {
    // Keep any existing destination intact until the new movie is finalized.
    let temp = url.deletingLastPathComponent().appendingPathComponent(".\(UUID()).mp4")
    let manager = FileManager.default
    defer { try? manager.removeItem(at: temp) }
    let size = movieSize(longEdge: longEdge)
    let writer = try AVAssetWriter(outputURL: temp, fileType: .mp4)
    let settings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(size.width),
      AVVideoHeightKey: Int(size.height),
    ]
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    let attributes: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: Int(size.width),
      kCVPixelBufferHeightKey as String: Int(size.height),
      kCVPixelBufferCGImageCompatibilityKey as String: true,
      kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input, sourcePixelBufferAttributes: attributes)
    guard writer.canAdd(input) else { throw CocoaError(.fileWriteUnknown) }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    writer.startSession(atSourceTime: .zero)
    defer { if writer.status == .writing { writer.cancelWriting() } }
    let count = Int(duration) * fps
    for index in 0..<count {
      try Task.checkCancellation()
      while !input.isReadyForMoreMediaData {
        guard writer.status == .writing else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        try await Task.sleep(nanoseconds: 3_000_000)
      }
      try autoreleasepool {
        var pixel: CVPixelBuffer?
        guard let pool = adaptor.pixelBufferPool,
          CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixel) == kCVReturnSuccess, let pixel
        else { throw CocoaError(.fileWriteUnknown) }
        guard CVPixelBufferLockBaseAddress(pixel, []) == kCVReturnSuccess else {
          throw CocoaError(.fileWriteUnknown)
        }
        do {
          defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
          let info =
            CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
          guard
            let c = CGContext(
              data: CVPixelBufferGetBaseAddress(pixel), width: Int(size.width),
              height: Int(size.height), bitsPerComponent: 8,
              bytesPerRow: CVPixelBufferGetBytesPerRow(pixel),
              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)
          else { throw CocoaError(.fileWriteUnknown) }
          c.translateBy(x: 0, y: size.height)
          c.scaleBy(x: 1, y: -1)
          draw(c, size: size, phase: Double(index) / Double(count))
        }
        guard
          adaptor.append(
            pixel, withPresentationTime: CMTime(value: Int64(index), timescale: Int32(fps)))
        else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
      }
      progress(Double(index + 1) / Double(count))
    }
    input.markAsFinished()
    await writer.finishWriting()
    try Task.checkCancellation()
    guard writer.status == .completed else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    if manager.fileExists(atPath: url.path) {
      _ = try manager.replaceItemAt(url, withItemAt: temp)
    } else {
      try manager.moveItem(at: temp, to: url)
    }
  }
}
