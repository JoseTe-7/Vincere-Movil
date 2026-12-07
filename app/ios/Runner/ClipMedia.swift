import AVFoundation
import CoreImage
import CoreVideo
import Flutter
import UIKit

/// Native iOS implementation of the Viewer media channels. It deliberately uses AVFoundation
/// rather than an Android/Media3 or FFmpeg dependency so the export flow is available on iPhone.
enum ClipMedia {
  struct Label {
    let name: String
    let color: Int
  }

  struct Stroke {
    let color: Int
    let points: [CGPoint]
  }

  static func thumbnail(videoPath: String, outputPath: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .utility).async {
      do {
        let asset = AVURLAsset(url: URL(fileURLWithPath: videoPath))
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 640, height: 640)
        let seconds = min(max(asset.duration.seconds * 0.1, 0), 1.0)
        let cgImage = try generator.copyCGImage(
          at: CMTime(seconds: seconds, preferredTimescale: 600), actualTime: nil)
        guard let data = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.82) else {
          throw mediaError("No se pudo codificar la miniatura")
        }
        try makeParentDirectory(for: outputPath)
        try data.write(to: URL(fileURLWithPath: outputPath), options: .atomic)
        DispatchQueue.main.async { result(outputPath) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "thumbnail_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Burns the same optional intros, labels/title and five-second notes slide used by Android.
  static func overlay(
    input: String,
    output: String,
    title: String,
    tags: [Label],
    introVideos: [String],
    introSlides: [[String: Any]] = [],
    notes: String,
    notesAfterClip: Bool,
    showTitle: Bool,
    showTags: Bool,
    includeWatermark: Bool = true,
    notesTemplate: String = "tactical_board",
    notesBackgroundColor: Int = Int(0xff071426),
    notesAccentColor: Int = Int(0xff25c3e8),
    notesTextColor: Int = Int(0xffeaf2fa),
    notesBackgroundImagePath: String? = nil,
    notesLogoPath: String? = nil,
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      let work = URL(fileURLWithPath: output).deletingLastPathComponent()
        .appendingPathComponent(".vincere-export-\(UUID().uuidString)", isDirectory: true)
      do {
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let source = URL(fileURLWithPath: input)
        guard FileManager.default.fileExists(atPath: source.path) else {
          throw mediaError("El vídeo original no existe")
        }
        var sequence: [String] = []
        for (index, intro) in introVideos.enumerated() {
          let url = URL(fileURLWithPath: intro)
          guard FileManager.default.fileExists(atPath: url.path),
            (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) > 0
          else { throw mediaError("No se encuentra un vídeo de introducción: \(intro)") }
          if includeWatermark {
            let markedURL = work.appendingPathComponent("intro-marked-\(index).mp4")
            try renderOverlayVideo(inputPath: url.path, outputURL: markedURL, title: "", tags: [], strokes: [], startMs: nil, endMs: nil, includeWatermark: true)
            sequence.append(markedURL.path)
          } else {
            sequence.append(url.path)
          }
        }
        for (index, slide) in introSlides.enumerated() {
          guard let path = slide["path"] as? String,
            FileManager.default.fileExists(atPath: path),
            ((try? URL(fileURLWithPath: path).resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) > 0
          else { throw mediaError("No se encuentra el contenido de intro") }
          let isVideo = slide["isVideo"] as? Bool ?? false
          if isVideo {
            let customLogoPath = slide["logoPath"] as? String
            let introTitle = slide["title"] as? String ?? ""
            if includeWatermark || !introTitle.isEmpty || customLogoPath != nil {
              let markedURL = work.appendingPathComponent("intro-slide-marked-\(index).mp4")
              try renderOverlayVideo(
                inputPath: path, outputURL: markedURL, title: introTitle, tags: [], strokes: [],
                startMs: nil, endMs: nil, includeWatermark: includeWatermark,
                customLogoPath: customLogoPath)
              sequence.append(markedURL.path)
            } else {
              sequence.append(path)
            }
          } else {
            let imageIntroURL = work.appendingPathComponent("intro-image-\(index).mp4")
            try createNotesVideo(
              sourcePath: input,
              title: slide["title"] as? String ?? "Presentación",
              notes: " ",
              outputURL: imageIntroURL,
              template: slide["template"] as? String ?? "tactical_board",
              backgroundColor: (slide["backgroundColor"] as? NSNumber)?.intValue ?? Int(0xff071426),
              accentColor: (slide["accentColor"] as? NSNumber)?.intValue ?? Int(0xff25c3e8),
              textColor: (slide["textColor"] as? NSNumber)?.intValue ?? Int(0xffeaf2fa),
              backgroundImagePath: path,
              logoPath: slide["logoPath"] as? String,
              includeWatermark: includeWatermark)
            sequence.append(imageIntroURL.path)
          }
        }

        let hasNotes = !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        var notesPath: String?
        if hasNotes {
          let noteURL = work.appendingPathComponent("notes.mp4")
          try createNotesVideo(
            sourcePath: input, title: title, notes: notes, outputURL: noteURL,
            template: notesTemplate, backgroundColor: notesBackgroundColor,
            accentColor: notesAccentColor, textColor: notesTextColor,
            backgroundImagePath: notesBackgroundImagePath, logoPath: notesLogoPath,
            includeWatermark: includeWatermark)
          notesPath = noteURL.path
        }
        if let notesPath, !notesAfterClip { sequence.append(notesPath) }

        var clipPath = input
        if includeWatermark || (showTitle && !title.isEmpty) || (showTags && !tags.isEmpty) {
          let renderedURL = work.appendingPathComponent("clip-overlay.mp4")
          try renderOverlayVideo(
            inputPath: input,
            outputURL: renderedURL,
            title: showTitle ? title : "",
            tags: showTags ? tags : [],
            strokes: [],
            startMs: nil,
            endMs: nil,
            includeWatermark: includeWatermark)
          clipPath = renderedURL.path
        }
        sequence.append(clipPath)
        if let notesPath, notesAfterClip { sequence.append(notesPath) }

        try concatSync(inputs: sequence, outputPath: output)
        try verifyOutput(output)
        try? FileManager.default.removeItem(at: work)
        DispatchQueue.main.async { result(output) }
      } catch {
        try? FileManager.default.removeItem(at: work)
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "overlay_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Trims the source without changing it and burns the same labels plus drawing strokes.
  static func trimAnnotate(
    input: String,
    output: String,
    startMs: Int64,
    endMs: Int64,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    includeWatermark: Bool = true,
    result: @escaping FlutterResult
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        guard startMs >= 0, endMs > startMs else { throw mediaError("El intervalo de recorte no es válido") }
        try renderOverlayVideo(
          inputPath: input,
          outputURL: URL(fileURLWithPath: output),
          title: title,
          tags: tags,
          strokes: strokes,
          startMs: startMs,
          endMs: endMs,
          includeWatermark: includeWatermark)
        try verifyOutput(output)
        DispatchQueue.main.async { result(output) }
      } catch {
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "trim_annotate_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  /// Joins heterogeneous MP4s using a video composition. This re-encodes once to a common frame
  /// size, avoiding the incompatible-track failure of a sample-copy muxer when intros differ.
  static func concat(inputs: [String], output: String, result: @escaping FlutterResult) {
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try concatSync(inputs: inputs, outputPath: output)
        try verifyOutput(output)
        DispatchQueue.main.async { result(nil) }
      } catch {
        try? FileManager.default.removeItem(atPath: output)
        DispatchQueue.main.async {
          result(FlutterError(code: "concat_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private static func renderOverlayVideo(
    inputPath: String,
    outputURL: URL,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    startMs: Int64?,
    endMs: Int64?,
    includeWatermark: Bool = true,
    customLogoPath: String? = nil
  ) throws {
    if includeWatermark && brandMark() == nil {
      throw mediaError("No se pudo cargar el logo oficial de VincereHandball")
    }
    let sourceURL = URL(fileURLWithPath: inputPath)
    guard FileManager.default.fileExists(atPath: sourceURL.path) else {
      throw mediaError("El vídeo original no existe")
    }
    try makeParentDirectory(for: outputURL.path)
    try? FileManager.default.removeItem(at: outputURL)
    let asset = AVURLAsset(url: sourceURL)
    guard let videoTrack = asset.tracks(withMediaType: .video).first else {
      throw mediaError("El archivo no contiene una pista de vídeo")
    }
    let natural = videoTrack.naturalSize.applying(videoTrack.preferredTransform)
    let width = max(2, Int(abs(natural.width).rounded(.up)))
    let height = max(2, Int(abs(natural.height).rounded(.up)))
    let overlayImage = makeOverlayImage(
      size: CGSize(width: CGFloat(width), height: CGFloat(height)), title: title, tags: tags,
      strokes: strokes, includeWatermark: includeWatermark, customLogoPath: customLogoPath)
    let overlayCI = CIImage(image: overlayImage)
    let videoComposition = AVMutableVideoComposition(
      asset: asset,
      applyingCIFiltersWithHandler: { request in
        guard let overlayCI else {
          request.finish(with: request.sourceImage, context: nil)
          return
        }
        let extent = request.sourceImage.extent
        let positioned = overlayCI.transformed(
          by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
        request.finish(with: positioned.composited(over: request.sourceImage), context: nil)
      })
    let measuredFPS = videoTrack.nominalFrameRate > 0 ? Int(videoTrack.nominalFrameRate.rounded()) : 30
    let sourceFPS = Int32(min(120, max(1, measuredFPS)))
    videoComposition.frameDuration = CMTime(value: 1, timescale: sourceFPS)

    guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality) else {
      throw mediaError("No se pudo preparar el exportador de vídeo")
    }
    exporter.outputURL = outputURL
    exporter.outputFileType = .mp4
    exporter.shouldOptimizeForNetworkUse = true
    exporter.videoComposition = videoComposition
    let duration = asset.duration
    if let startMs, let endMs {
      let start = CMTime(milliseconds: startMs)
      let requestedEnd = CMTime(milliseconds: endMs)
      let end = CMTimeCompare(requestedEnd, duration) < 0 ? requestedEnd : duration
      guard CMTimeCompare(end, start) > 0 else { throw mediaError("El recorte queda fuera de la duración del vídeo") }
      exporter.timeRange = CMTimeRange(start: start, end: end)
    }
    try runExport(exporter)
    try verifyOutput(outputURL.path)
  }

  private static func concatSync(inputs: [String], outputPath: String) throws {
    guard !inputs.isEmpty else { throw mediaError("No hay vídeos para unir") }
    if inputs.count == 1 {
      let source = URL(fileURLWithPath: inputs[0])
      let target = URL(fileURLWithPath: outputPath)
      guard FileManager.default.fileExists(atPath: source.path) else {
        throw mediaError("No se encuentra el vídeo que se va a exportar")
      }
      try makeParentDirectory(for: outputPath)
      if source.standardizedFileURL == target.standardizedFileURL { return }
      try? FileManager.default.removeItem(at: target)
      try FileManager.default.copyItem(at: source, to: target)
      return
    }
    let composition = AVMutableComposition()
    guard let outputVideo = composition.addMutableTrack(
      withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
      throw mediaError("No se pudo crear la pista de vídeo")
    }
    let outputAudio = composition.addMutableTrack(
      withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)

    var cursor = CMTime.zero
    var renderSize: CGSize?
    var renderArea: CGFloat = 0
    for path in inputs {
      let url = URL(fileURLWithPath: path)
      guard FileManager.default.fileExists(atPath: url.path) else {
        throw mediaError("No se encuentra uno de los vídeos que se van a unir: \(path)")
      }
      let asset = AVURLAsset(url: url)
      guard let sourceVideo = asset.tracks(withMediaType: .video).first else {
        throw mediaError("Uno de los archivos no contiene vídeo: \(url.lastPathComponent)")
      }
      let duration = sourceVideo.timeRange.duration
      guard CMTimeCompare(duration, .zero) > 0 else {
        throw mediaError("Uno de los vídeos tiene duración cero: \(url.lastPathComponent)")
      }
      let range = CMTimeRange(start: sourceVideo.timeRange.start, duration: duration)
      do {
        try outputVideo.insertTimeRange(range, of: sourceVideo, at: cursor)
      } catch {
        throw mediaError("No se pudo añadir \(url.lastPathComponent): \(error.localizedDescription)")
      }
      if let sourceAudio = asset.tracks(withMediaType: .audio).first,
        let outputAudio {
        let audioTrackDuration = sourceAudio.timeRange.duration
        let audioDuration = CMTimeCompare(audioTrackDuration, duration) < 0 ? audioTrackDuration : duration
        if CMTimeCompare(audioDuration, .zero) > 0 {
          try outputAudio.insertTimeRange(
            CMTimeRange(start: sourceAudio.timeRange.start, duration: audioDuration),
            of: sourceAudio,
            at: cursor)
        }
      }

      let bounds = CGRect(origin: .zero, size: sourceVideo.naturalSize)
        .applying(sourceVideo.preferredTransform).standardized
      let orientedSize = CGSize(width: max(2, abs(bounds.width)), height: max(2, abs(bounds.height)))
      // Intros and generated slides may appear before the match clip in the sequence. Choose
      // the largest source dimensions, not automatically the first item, so a low-resolution
      // intro cannot force the main recording to be exported at a smaller resolution/aspect.
      let cap = 1920.0 / max(orientedSize.width, orientedSize.height)
      let scale = min(1.0, cap)
      let candidateSize = CGSize(
        width: max(2, (orientedSize.width * scale).rounded(.down)),
        height: max(2, (orientedSize.height * scale).rounded(.down)))
      let candidateArea = candidateSize.width * candidateSize.height
      if candidateArea > renderArea {
        renderSize = candidateSize
        renderArea = candidateArea
      }
      cursor = CMTimeAdd(cursor, duration)
    }

    guard CMTimeCompare(cursor, .zero) > 0, let size = renderSize else {
      throw mediaError("No se ha podido determinar la duración o resolución del vídeo final")
    }

    let videoComposition = AVMutableVideoComposition()
    videoComposition.renderSize = size
    let outputFPS = inputs.reduce(Int32(30)) { current, path in
      let asset = AVURLAsset(url: URL(fileURLWithPath: path))
      let measuredFPS = asset.tracks(withMediaType: .video).first.map {
        $0.nominalFrameRate > 0 ? Int($0.nominalFrameRate.rounded()) : 30
      } ?? 30
      let rate = Int32(min(120, max(1, measuredFPS)))
      return max(current, rate)
    }
    videoComposition.frameDuration = CMTime(value: 1, timescale: outputFPS)
    var instructions: [AVMutableVideoCompositionInstruction] = []
    var elapsed = CMTime.zero
    for path in inputs {
      let asset = AVURLAsset(url: URL(fileURLWithPath: path))
      guard let source = asset.tracks(withMediaType: .video).first else { continue }
      let duration = source.timeRange.duration
      let segmentRange = CMTimeRange(start: elapsed, duration: duration)
      let instruction = AVMutableVideoCompositionInstruction()
      instruction.timeRange = segmentRange
      instruction.backgroundColor = UIColor.black.cgColor
      let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: outputVideo)
      let transform = fitTransform(track: source, renderSize: size)
      layer.setTransform(transform, at: elapsed)
      instruction.layerInstructions = [layer]
      instructions.append(instruction)
      elapsed = CMTimeAdd(elapsed, duration)
    }
    videoComposition.instructions = instructions

    let outputURL = URL(fileURLWithPath: outputPath)
    try makeParentDirectory(for: outputPath)
    try? FileManager.default.removeItem(at: outputURL)
    guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
      throw mediaError("No se pudo preparar la unión de vídeos")
    }
    exporter.outputURL = outputURL
    exporter.outputFileType = .mp4
    exporter.shouldOptimizeForNetworkUse = true
    exporter.videoComposition = videoComposition
    try runExport(exporter)
  }

  private static func fitTransform(track: AVAssetTrack, renderSize: CGSize) -> CGAffineTransform {
    let preferred = track.preferredTransform
    let rawBounds = CGRect(origin: .zero, size: track.naturalSize).applying(preferred).standardized
    let sourceSize = CGSize(width: max(1, abs(rawBounds.width)), height: max(1, abs(rawBounds.height)))
    let scale = min(renderSize.width / sourceSize.width, renderSize.height / sourceSize.height)
    let dx = (renderSize.width - sourceSize.width * scale) / 2
    let dy = (renderSize.height - sourceSize.height * scale) / 2
    return preferred
      .concatenating(CGAffineTransform(translationX: -rawBounds.minX, y: -rawBounds.minY))
      .concatenating(CGAffineTransform(scaleX: scale, y: scale))
      .concatenating(CGAffineTransform(translationX: dx, y: dy))
  }

  private static func createNotesVideo(
    sourcePath: String,
    title: String,
    notes: String,
    outputURL: URL,
    template: String,
    backgroundColor: Int,
    accentColor: Int,
    textColor: Int,
    backgroundImagePath: String?,
    logoPath: String?,
    includeWatermark: Bool = true
  ) throws {
    if includeWatermark && brandMark() == nil {
      throw mediaError("No se pudo cargar el logo oficial de VincereHandball")
    }
    let source = AVURLAsset(url: URL(fileURLWithPath: sourcePath))
    guard let track = source.tracks(withMediaType: .video).first else {
      throw mediaError("No se puede crear la diapositiva: el clip no tiene vídeo")
    }
    let transformed = track.naturalSize.applying(track.preferredTransform)
    let maxDimension = max(abs(transformed.width), abs(transformed.height))
    let factor = min(1.0, 1280.0 / max(1.0, maxDimension))
    let width = evenDimension(abs(transformed.width) * factor)
    let height = evenDimension(abs(transformed.height) * factor)
    let orientedSize = CGSize(width: CGFloat(width), height: CGFloat(height))
    let image = makeNotesImage(
      size: orientedSize, title: title, notes: notes, template: template,
      backgroundColor: backgroundColor, accentColor: accentColor, textColor: textColor,
      backgroundImagePath: backgroundImagePath, logoPath: logoPath,
      includeWatermark: includeWatermark)
    try writeStillVideo(image: image, outputURL: outputURL, size: orientedSize)
  }

  private static func writeStillVideo(image: UIImage, outputURL: URL, size: CGSize) throws {
    try makeParentDirectory(for: outputURL.path)
    try? FileManager.default.removeItem(at: outputURL)
    let width = evenDimension(size.width)
    let height = evenDimension(size.height)
    let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
    let settings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: width,
      AVVideoHeightKey: height,
      AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 3_000_000],
    ]
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
    input.expectsMediaDataInRealTime = false
    let attributes: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: width,
      kCVPixelBufferHeightKey as String: height,
      kCVPixelBufferCGImageCompatibilityKey as String: true,
      kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
    ]
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input, sourcePixelBufferAttributes: attributes)
    guard writer.canAdd(input) else { throw mediaError("No se pudo crear la pista de la diapositiva") }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? mediaError("No se pudo iniciar la diapositiva") }
    writer.startSession(atSourceTime: .zero)
    guard let pool = adaptor.pixelBufferPool else { throw mediaError("No hay memoria para generar la diapositiva") }

    do {
      for frame in 0..<150 {
        let deadline = Date().addingTimeInterval(10)
        while !input.isReadyForMoreMediaData {
          if Date() > deadline { throw mediaError("Tiempo agotado al generar la diapositiva de notas") }
          Thread.sleep(forTimeInterval: 0.005)
        }
        var optionalBuffer: CVPixelBuffer?
        let status = CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &optionalBuffer)
        guard status == kCVReturnSuccess, let buffer = optionalBuffer else {
          throw mediaError("No se pudo reservar memoria para la diapositiva")
        }
        try draw(image: image, into: buffer, width: width, height: height)
        let presentationTime = CMTime(value: Int64(frame), timescale: 30)
        guard adaptor.append(buffer, withPresentationTime: presentationTime) else {
          throw writer.error ?? mediaError("No se pudo escribir un fotograma de la diapositiva")
        }
      }
      input.markAsFinished()
      try finishWriter(writer)
    } catch {
      writer.cancelWriting()
      throw error
    }
  }

  private static func finishWriter(_ writer: AVAssetWriter) throws {
    let semaphore = DispatchSemaphore(value: 0)
    writer.finishWriting { semaphore.signal() }
    guard semaphore.wait(timeout: .now() + 60) == .success,
      writer.status == .completed else {
      throw writer.error ?? mediaError("No se pudo finalizar la diapositiva de notas")
    }
  }

  private static func draw(image: UIImage, into buffer: CVPixelBuffer, width: Int, height: Int) throws {
    let lockStatus = CVPixelBufferLockBaseAddress(buffer, [])
    guard lockStatus == kCVReturnSuccess else {
      throw mediaError("No se pudo bloquear el fotograma de la diapositiva")
    }
    defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
    guard let base = CVPixelBufferGetBaseAddress(buffer),
      let context = CGContext(
        data: base,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue),
      let cgImage = image.cgImage
    else { throw mediaError("No se pudo dibujar la diapositiva de notas") }
    context.clear(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
  }

  private static func makeOverlayImage(
    size: CGSize,
    title: String,
    tags: [Label],
    strokes: [Stroke],
    includeWatermark: Bool,
    customLogoPath: String? = nil
  ) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = false
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
      let cg = context.cgContext
      cg.clear(CGRect(origin: .zero, size: size))
      let scale = max(0.55, min(2.0, size.width / 1280.0))
      let margin = 28.0 * scale
      let top = 24.0 * scale
      let height = 50.0 * scale
      let horizontal = 18.0 * scale
      let radius = 12.0 * scale
      let fontSize = 25.0 * scale
      let font = UIFont.boldSystemFont(ofSize: fontSize)
      let textColor = UIColor.white
      var left = margin
      for tag in tags {
        let maxWidth = max(0, size.width * 0.58 - left - horizontal * 2)
        if maxWidth <= 0 { break }
        let text = fitted(tag.name, font: font, maxWidth: maxWidth)
        if text.isEmpty { continue }
        let textSize = (text as NSString).size(withAttributes: [.font: font])
        let boxWidth = textSize.width + horizontal * 2
        let rect = CGRect(x: left, y: top, width: boxWidth, height: height)
        let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
        color(fromARGB: tag.color).setFill()
        path.fill()
        let tagForeground = contrastingTextColor(for: color(fromARGB: tag.color))
        (text as NSString).draw(
          at: CGPoint(x: left + horizontal, y: top + (height - textSize.height) / 2),
          withAttributes: [.font: font, .foregroundColor: tagForeground])
        left += boxWidth + 10.0 * scale
      }
      let mark = includeWatermark ? brandMark() : nil
      let logoSize = mark == nil ? 0 : min(height * 1.08, size.width * 0.075)
      let logoLeft = size.width - margin - logoSize
      if !title.isEmpty {
        let right = logoSize > 0 ? logoLeft - 10 * scale : size.width - margin
        let maxWidth = max(0, min(size.width * 0.38 - margin - horizontal * 2, right - margin))
        let text = fitted(title, font: font, maxWidth: maxWidth)
        if !text.isEmpty {
          let textSize = (text as NSString).size(withAttributes: [.font: font])
          let boxWidth = textSize.width + horizontal * 2
          let rect = CGRect(x: right - boxWidth, y: top, width: boxWidth, height: height)
          UIBezierPath(roundedRect: rect, cornerRadius: radius).applyFill(UIColor(red: 6/255, green: 20/255, blue: 38/255, alpha: 0.9))
          (text as NSString).draw(
            at: CGPoint(x: rect.minX + horizontal, y: top + (height - textSize.height) / 2),
            withAttributes: [.font: font, .foregroundColor: textColor])
        }
      }
      if let mark, logoSize > 0 {
        let logoTop = top - (logoSize - height) / 2
        mark.draw(in: CGRect(x: logoLeft, y: logoTop, width: logoSize, height: logoSize))
      }
      if let path = customLogoPath, let customLogo = UIImage(contentsOfFile: path) {
        let maxWidth = min(size.width * 0.12, height * 2.2)
        let aspect = customLogo.size.width / max(1, customLogo.size.height)
        var logoWidth = maxWidth
        var logoHeight = logoWidth / aspect
        let maxHeight = size.height * 0.16
        if logoHeight > maxHeight {
          logoHeight = maxHeight
          logoWidth = logoHeight * aspect
        }
        let rect = CGRect(x: margin, y: size.height - margin - logoHeight, width: logoWidth, height: logoHeight)
        UIBezierPath(roundedRect: rect.insetBy(dx: -10 * scale, dy: -10 * scale), cornerRadius: 10 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.6))
        customLogo.draw(in: rect)
      }
      let strokeWidth = max(3, min(12, min(size.width, size.height) * 0.012))
      for stroke in strokes where !stroke.points.isEmpty {
        color(fromARGB: stroke.color).setStroke()
        let path = UIBezierPath()
        path.lineWidth = strokeWidth
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        let points = stroke.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
        path.move(to: points[0])
        for point in points.dropFirst() { path.addLine(to: point) }
        if points.count == 1 {
          path.addArc(withCenter: points[0], radius: strokeWidth / 2, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        }
        path.stroke()
      }
    }
  }

  private static func makeNotesImage(
    size: CGSize,
    title: String,
    notes: String,
    template: String,
    backgroundColor: Int,
    accentColor: Int,
    textColor: Int,
    backgroundImagePath: String?,
    logoPath: String?,
    includeWatermark: Bool
  ) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    return UIGraphicsImageRenderer(size: size, format: format).image { context in
      let bounds = CGRect(origin: .zero, size: size)
      let bg = color(fromARGB: backgroundColor)
      let accent = color(fromARGB: accentColor)
      let foreground = color(fromARGB: textColor)
      if let path = backgroundImagePath, let image = UIImage(contentsOfFile: path) {
        let factor = max(size.width / image.size.width, size.height / image.size.height)
        let drawSize = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        image.draw(in: CGRect(x: (size.width - drawSize.width) / 2,
                              y: (size.height - drawSize.height) / 2,
                              width: drawSize.width, height: drawSize.height))
        UIColor.black.withAlphaComponent(0.58).setFill()
        context.cgContext.fill(bounds)
      } else if template == "sports_card" {
        let colors = [bg.cgColor, accent.cgColor, bg.cgColor] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
          context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
        }
      } else {
        bg.setFill()
        context.cgContext.fill(bounds)
      }

      let scale = size.width / 1280.0
      if template == "tactical_board" {
        let court = bounds.insetBy(dx: size.width * 0.12, dy: size.height * 0.12)
        let path = UIBezierPath(roundedRect: court, cornerRadius: 8 * scale)
        path.lineWidth = 2 * scale
        UIColor.white.withAlphaComponent(0.22).setStroke()
        path.stroke()
        let center = UIBezierPath()
        center.move(to: CGPoint(x: size.width / 2, y: court.minY))
        center.addLine(to: CGPoint(x: size.width / 2, y: court.maxY))
        center.addArc(withCenter: CGPoint(x: size.width / 2, y: size.height / 2), radius: size.height * 0.18, startAngle: 0, endAngle: .pi * 2, clockwise: true)
        center.lineWidth = 2 * scale
        UIColor.white.withAlphaComponent(0.22).setStroke()
        center.stroke()
      }

      let compactTemplate = template == "minimal_dark" || template == "scoreboard_tv"
      let margin = (compactTemplate ? 42.0 : 68.0) * scale
      let card = bounds.insetBy(dx: margin, dy: margin)
      if !compactTemplate {
        UIBezierPath(roundedRect: card, cornerRadius: 28.0 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.88))
        let accentBar = CGRect(x: card.minX, y: card.minY, width: 8 * scale, height: card.height)
        UIBezierPath(roundedRect: accentBar, cornerRadius: 4 * scale).applyFill(accent)
      }
      let header = "VINCERE HANDBALL  /  NOTAS DEL ENTRENAMIENTO"
      if template == "scoreboard_tv" {
        // Broadcast-style strip: accent block with its label + the header on a dark bar.
        let bar = CGRect(x: card.minX, y: card.minY, width: card.width, height: 76 * scale)
        UIBezierPath(roundedRect: bar, cornerRadius: 14 * scale)
          .applyFill(UIColor(red: 7/255, green: 20/255, blue: 38/255, alpha: 0.94))
        let block = CGRect(x: bar.minX, y: bar.minY, width: 230 * scale, height: bar.height)
        UIBezierPath(roundedRect: block, cornerRadius: 14 * scale).applyFill(accent)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        accent.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let luma = 0.299 * red + 0.587 * green + 0.114 * blue
        let blockAttributes: [NSAttributedString.Key: Any] = [
          .font: UIFont.boldSystemFont(ofSize: 24 * scale),
          .foregroundColor: luma > 0.6 ? UIColor.black : UIColor.white,
        ]
        let blockLabel = "ANÁLISIS" as NSString
        let blockTextSize = blockLabel.size(withAttributes: blockAttributes)
        blockLabel.draw(
          at: CGPoint(x: block.midX - blockTextSize.width / 2, y: block.midY - blockTextSize.height / 2),
          withAttributes: blockAttributes)
        let headerAttributes: [NSAttributedString.Key: Any] = [
          .font: UIFont.boldSystemFont(ofSize: 22 * scale),
          .foregroundColor: accent,
        ]
        let headerTextSize = (header as NSString).size(withAttributes: headerAttributes)
        (header as NSString).draw(
          at: CGPoint(x: block.maxX + 24 * scale, y: bar.midY - headerTextSize.height / 2),
          withAttributes: headerAttributes)
      } else {
        (header as NSString).draw(
          at: CGPoint(x: card.minX + 48 * scale, y: card.minY + 42 * scale),
          withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22 * scale), .foregroundColor: accent])
      }
      let titleText = title.isEmpty ? "Análisis del clip" : title
      let titleRect = CGRect(x: card.minX + 56 * scale, y: card.minY + 92 * scale,
                             width: card.width - 112 * scale, height: 120 * scale)
      (titleText as NSString).draw(
        in: titleRect,
        withAttributes: [.font: UIFont.boldSystemFont(ofSize: 44 * scale),
                         .foregroundColor: foreground, .paragraphStyle: centeredParagraph()])
      let dividerY = titleRect.maxY + 24 * scale
      let divider = UIBezierPath(roundedRect: CGRect(x: card.minX + 88 * scale, y: dividerY,
                                                      width: card.width - 176 * scale, height: 2 * scale), cornerRadius: 1 * scale)
      divider.applyFill(accent.withAlphaComponent(0.75))
      let notesRect = CGRect(x: card.minX + 75 * scale, y: dividerY + 24 * scale,
                             width: card.width - 150 * scale,
                             height: max(40, card.maxY - dividerY - 100 * scale))
      (notes as NSString).draw(
        in: notesRect,
        withAttributes: [.font: UIFont.systemFont(ofSize: 30 * scale),
                         .foregroundColor: foreground, .paragraphStyle: centeredParagraph()])
      if let path = logoPath, let logo = UIImage(contentsOfFile: path) {
        let logoSize = 76 * scale
        logo.draw(in: CGRect(x: card.minX + 24 * scale,
                             y: card.minY + 18 * scale, width: logoSize, height: logoSize))
      }
      if includeWatermark, let mark = brandMark() {
        let markSize = 58 * scale
        mark.draw(in: CGRect(x: size.width - 28 * scale - markSize,
                             y: 24 * scale, width: markSize, height: markSize))
      }
    }
  }

  private static func brandMark() -> UIImage? {
    let assetRelativePath = "flutter_assets/assets/branding/vincere_mark.png"
    var candidates: [URL] = [
      Bundle.main.bundleURL.appendingPathComponent(assetRelativePath),
      Bundle.main.bundleURL.appendingPathComponent("Frameworks/App.framework/" + assetRelativePath),
      Bundle.main.bundleURL.appendingPathComponent("App.framework/" + assetRelativePath),
    ]
    if let frameworks = Bundle.main.privateFrameworksURL {
      candidates.append(frameworks.appendingPathComponent("App.framework/" + assetRelativePath))
    }
    if let bundledPath = Bundle.main.path(
      forResource: "flutter_assets/assets/branding/vincere_mark",
      ofType: "png") {
      candidates.insert(URL(fileURLWithPath: bundledPath), at: 0)
    }
    for candidate in candidates where FileManager.default.fileExists(atPath: candidate.path) {
      if let image = UIImage(contentsOfFile: candidate.path) { return image }
    }
    return nil
  }

  private static func centeredParagraph() -> NSMutableParagraphStyle {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.lineBreakMode = .byWordWrapping
    return style
  }

  private static func fitted(_ text: String, font: UIFont, maxWidth: CGFloat) -> String {
    if maxWidth <= 0 { return "" }
    if (text as NSString).size(withAttributes: [.font: font]).width <= maxWidth { return text }
    var candidate = text
    while !candidate.isEmpty {
      candidate.removeLast()
      let test = candidate.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
      if (test as NSString).size(withAttributes: [.font: font]).width <= maxWidth { return test }
    }
    return ""
  }

  private static func contrastingTextColor(for color: UIColor) -> UIColor {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func linear(_ component: CGFloat) -> CGFloat {
      component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
    }
    let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    return luminance > 0.48 ? UIColor(red: 16/255, green: 32/255, blue: 51/255, alpha: 1) : .white
  }

  private static func color(fromARGB value: Int) -> UIColor {
    let unsigned = UInt32(bitPattern: Int32(truncatingIfNeeded: value))
    return UIColor(
      red: CGFloat((unsigned >> 16) & 0xff) / 255,
      green: CGFloat((unsigned >> 8) & 0xff) / 255,
      blue: CGFloat(unsigned & 0xff) / 255,
      alpha: CGFloat((unsigned >> 24) & 0xff) / 255)
  }

  private static func runExport(_ exporter: AVAssetExportSession) throws {
    let semaphore = DispatchSemaphore(value: 0)
    exporter.exportAsynchronously { semaphore.signal() }
    guard semaphore.wait(timeout: .now() + 15 * 60) == .success else {
      exporter.cancelExport()
      throw mediaError("Tiempo agotado durante la exportación de vídeo")
    }
    guard exporter.status == .completed else {
      throw exporter.error ?? mediaError("La exportación no ha terminado correctamente")
    }
  }

  private static func verifyOutput(_ path: String) throws {
    let file = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: path),
      (try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) > 0
    else { throw mediaError("No se ha generado un archivo MP4 válido") }
    let asset = AVURLAsset(url: file)
    guard asset.tracks(withMediaType: .video).first != nil,
      CMTimeCompare(asset.duration, .zero) > 0
    else { throw mediaError("El archivo exportado no contiene un vídeo reproducible") }
  }

  private static func makeParentDirectory(for path: String) throws {
    let parent = URL(fileURLWithPath: path).deletingLastPathComponent()
    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
  }

  private static func evenDimension(_ value: CGFloat) -> Int {
    let rounded = max(2, Int(value.rounded(.down)))
    return rounded.isMultiple(of: 2) ? rounded : rounded - 1
  }

  private static func mediaError(_ message: String) -> NSError {
    NSError(domain: "VincereHandball.ClipMedia", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
  }
}

private extension UIBezierPath {
  func applyFill(_ color: UIColor) {
    color.setFill()
    fill()
  }
}

private extension CMTime {
  init(milliseconds: Int64) {
    self.init(value: milliseconds, timescale: 1000)
  }
}
