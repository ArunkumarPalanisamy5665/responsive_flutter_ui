// Vision OCR helper for magic_adaptive_ui.
//
// Reads an image, runs Apple's on-device text recognizer, and writes JSON to
// stdout. No network, no model download, no third-party dependency: the
// recognizer ships with macOS.
//
// Usage: vision_ocr <image-path> [--fast]
// Output: {"width":W,"height":H,"lines":[{"text":..,"x":..,"y":..,"w":..,"h":..,
//          "confidence":..,"words":[{"text":..,"x":..,...}]}]}
//
// Coordinates are pixels in the source image with the origin at the TOP-LEFT,
// which is what every UI toolkit uses. Vision reports normalised coordinates
// from the bottom-left, so both axes are converted here rather than in the
// caller.

import Foundation
import CoreGraphics
import ImageIO
import Vision

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(("vision_ocr: " + message + "\n").data(using: .utf8)!)
    exit(2)
}

func jsonString(_ s: String) -> String {
    // Foundation's JSONSerialization refuses bare fragments, so escape by hand.
    var out = "\""
    for scalar in s.unicodeScalars {
        switch scalar {
        case "\"": out += "\\\""
        case "\\": out += "\\\\"
        case "\n": out += "\\n"
        case "\r": out += "\\r"
        case "\t": out += "\\t"
        default:
            if scalar.value < 0x20 {
                out += String(format: "\\u%04x", scalar.value)
            } else {
                out.unicodeScalars.append(scalar)
            }
        }
    }
    return out + "\""
}

let args = Array(CommandLine.arguments.dropFirst())
guard let pathArg = args.first(where: { !$0.hasPrefix("--") }) else {
    fail("usage: vision_ocr <image-path> [--fast]")
}
let fastMode = args.contains("--fast")

let url = URL(fileURLWithPath: pathArg)
guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
    fail("could not decode image at \(pathArg)")
}

let pixelWidth = Double(image.width)
let pixelHeight = Double(image.height)

// Vision's accuracy on UI screenshots improves markedly when the glyphs are
// large; dashboard labels are often 11-13px. Upscaling before recognition
// costs a few hundred milliseconds and recovers small-caption text that is
// otherwise dropped entirely.
func upscaled(_ img: CGImage, factor: Int) -> CGImage {
    guard factor > 1 else { return img }
    let w = img.width * factor
    let h = img.height * factor
    guard let space = img.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
          let ctx = CGContext(data: nil, width: w, height: h,
                              bitsPerComponent: 8, bytesPerRow: 0,
                              space: space,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return img }
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    return ctx.makeImage() ?? img
}

let scale = (image.width < 900) ? 3 : 2
let target = upscaled(image, factor: scale)

let request = VNRecognizeTextRequest()
request.recognitionLevel = fastMode ? .fast : .accurate
request.usesLanguageCorrection = false  // UI labels are not prose; correction
                                        // turns "Pts" into "Pits".
request.minimumTextHeight = 0.0

// en-US is the default and the only language UI chrome is tested against;
// pinning it explicitly would pull in a deprecated API for no gain.

let handler = VNImageRequestHandler(cgImage: target, options: [:])
do {
    try handler.perform([request])
} catch {
    fail("recognition failed: \(error.localizedDescription)")
}

guard let observations = request.results else {
    print("{\"width\":\(Int(pixelWidth)),\"height\":\(Int(pixelHeight)),\"lines\":[]}")
    exit(0)
}

// Vision box (normalised, bottom-left origin) -> pixel rect, top-left origin.
func pixelRect(_ b: CGRect) -> (Int, Int, Int, Int) {
    let x = b.minX * pixelWidth
    let w = b.width * pixelWidth
    let h = b.height * pixelHeight
    let y = (1.0 - b.maxY) * pixelHeight
    return (Int(x.rounded()), Int(y.rounded()),
            Int(max(1, w.rounded())), Int(max(1, h.rounded())))
}

var lineJSON: [String] = []
for obs in observations {
    guard let candidate = obs.topCandidates(1).first else { continue }
    let text = candidate.string
    if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
    let (lx, ly, lw, lh) = pixelRect(obs.boundingBox)

    // Word-level boxes: a line such as "Revenue  $12,480" is two distinct UI
    // elements, and the caller needs to be able to separate a label from its
    // value by position.
    var wordJSON: [String] = []
    var cursor = text.startIndex
    for token in text.split(separator: " ", omittingEmptySubsequences: true) {
        guard let found = text.range(of: String(token), range: cursor..<text.endIndex) else { continue }
        cursor = found.upperBound
        if let wbox = try? candidate.boundingBox(for: found) {
            let (wx, wy, ww, wh) = pixelRect(wbox.boundingBox)
            wordJSON.append("{\"text\":\(jsonString(String(token))),\"x\":\(wx),\"y\":\(wy),\"w\":\(ww),\"h\":\(wh)}")
        }
    }

    lineJSON.append("{\"text\":\(jsonString(text)),\"x\":\(lx),\"y\":\(ly),\"w\":\(lw),\"h\":\(lh)," +
                    "\"confidence\":\(String(format: "%.4f", candidate.confidence))," +
                    "\"words\":[\(wordJSON.joined(separator: ","))]}")
}

print("{\"width\":\(Int(pixelWidth)),\"height\":\(Int(pixelHeight))," +
      "\"engine\":\"apple-vision\",\"lines\":[\(lineJSON.joined(separator: ","))]}")
