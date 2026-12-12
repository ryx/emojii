#!/usr/bin/env swift
//
//  emojii.swift
//  Converts emoji (or any image file) into ASCII art (monochrome, ASCII
//  with ANSI colour, or half-block 24-bit colour) and prints it to the
//  console.
//
//  macOS only. System frameworks only (CoreGraphics + CoreText + Darwin):
//  no packages, no font downloads, no AppKit.
//
//  Run as a script : swift emojii.swift 🐷
//  Compile         : swiftc -O emojii.swift -o emojii
//
//  Examples        : ./emojii 🐷
//                    ./emojii 🐷 🍕 ❤ --width 50
//                    ./emojii 🐷 --color --width 60
//                    ./emojii 🐷 --8bit --width 60
//                    ./emojii 🚀 --ramp " .o*@"
//                    ./emojii 🐷 --flip
//                    ./emojii --input photo.png --width 60
//

import CoreGraphics
import CoreText
import Darwin
import Foundation
import ImageIO

// MARK: - Configuration

/// Tool version. Bump this with every change; see "Version History" in
/// the README and `./emojii --version`.
let VERSION = "1.3"

/// Light -> dense ramp for monochrome output. Plain ASCII, so it prints
/// correctly in any terminal.
let DEFAULT_RAMP = " .:-=+*#%@"

/// Terminal cell height/width ratio. Used by the monochrome pipeline only;
/// the colour pipeline compensates automatically (half blocks).
let DEFAULT_CELL_ASPECT: CGFloat = 0.5

/// Default internal render size (px) and output width (columns).
let DEFAULT_SIZE = 256
let DEFAULT_WIDTH = 40

/// Accepted range for the internal render size.
let MIN_RENDER_SIZE = 32
let MAX_RENDER_SIZE = 512

/// System font that provides the emoji glyphs.
let EMOJI_FONT_NAME = "Apple Color Emoji"

/// Ink contributed by the silhouette alone, so that light coloured emoji
/// (ghosts, clouds, milk) stay visible.
let SILHOUETTE: Float = 0.35

/// Safety cap for the intermediate bitmap.
let MAX_CANVAS_SIDE = 2048

/// Pixels with alpha at or below this value count as empty (colour mode).
let ALPHA_CUTOFF: UInt8 = 8

/// ANSI escape prefix.
let ESC = "\u{1B}"

// MARK: - Colour mode selection

/// Which flavour of output to produce. Colour is off by default and must
/// be enabled explicitly with --color or --8bit.
enum OutputMode {
    case ascii    // default; --no-color: plain ASCII ramp art
    case color    // --color: ASCII ramp art coloured with ANSI codes
    case blocks   // --8bit: half-block characters, 24-bit colour
}

// MARK: - Errors

enum RenderError: Error, CustomStringConvertible {
    case unsupportedGlyph(String)
    case renderingFailed(String)
    case imageLoadFailed(String)

    var description: String {
        switch self {
        case .unsupportedGlyph(let text):
            return "no glyph for \"\(text)\" in \(EMOJI_FONT_NAME)"
        case .renderingFailed(let reason):
            return "rendering failed: \(reason)"
        case .imageLoadFailed(let reason):
            return "could not load image: \(reason)"
        }
    }
}

// MARK: - Data types

/// One RGBA pixel. Colours are un-premultiplied: alpha and colour are
/// independent, so empty pixels can be recognised by alpha alone.
struct Pixel {
    var r: UInt8 = 0
    var g: UInt8 = 0
    var b: UInt8 = 0
    var a: UInt8 = 0
}

/// The raw bitmap of one rendered glyph. Row 0 is the first row of the
/// bitmap buffer.
struct Bitmap {
    let width: Int
    let height: Int
    let pixels: [Pixel]
}

/// 2-D grid of ink values, 0.0 (blank) ... 1.0 (densest).
///
/// Row order: row 0 is the FIRST ROW OF THE BITMAP BUFFER. Orientation is
/// corrected per glyph with `flipVertical(_:)` before multi-glyph sequences
/// are composed, so the bottom alignment stays consistent.
struct Grid {
    let width: Int
    let height: Int
    var cells: [Float]

    subscript(x: Int, y: Int) -> Float {
        get { cells[y * width + x] }
        set { cells[y * width + x] = newValue }
    }

    var peak: Float {
        cells.max() ?? 0
    }
}

/// 2-D grid of coloured pixels (colour mode).
struct PixelGrid {
    let width: Int
    let height: Int
    var pixels: [Pixel]

    subscript(x: Int, y: Int) -> Pixel {
        pixels[y * width + x]
    }

    var hasInk: Bool {
        pixels.contains { $0.a > ALPHA_CUTOFF }
    }
}

// MARK: - Glyph lookup

/// CTFontCreateWithName is non-optional in current SDKs and substitutes a
/// default font when the name is unknown, so the glyphs are validated
/// afterwards instead of the font object.
func emojiFont(pointSize: CGFloat) -> CTFont {
    CTFontCreateWithName(EMOJI_FONT_NAME as CFString, pointSize, nil)
}

/// Glyphs CoreText can use for the given text. Sequences (ZWJ, flags)
/// produce several glyphs, which are placed next to each other later on.
func usableGlyphs(for text: String, in font: CTFont) -> [CGGlyph] {
    let units = Array(text.utf16)
    guard !units.isEmpty else { return [] }

    var result = [CGGlyph](repeating: 0, count: units.count)
    units.withUnsafeBufferPointer { characters in
        result.withUnsafeMutableBufferPointer { targets in
            _ = CTFontGetGlyphsForCharacters(font, characters.baseAddress!,
                                             targets.baseAddress!, units.count)
        }
    }
    return result.filter { $0 != 0 }
}

// MARK: - Rasterising

/// Renders a single glyph into an RGBA bitmap.
///
/// The canvas is sized from the glyph's bounding box, so only the glyph's
/// own pixels are rasterised and scanned. Note: CTFontGetBoundingRectsForGlyphs
/// returns the combined bounding rect as its result (not a Bool).
func rasterize(glyph: CGGlyph, font: CTFont, pixelSize: Int) -> Bitmap? {
    let padding = max(8, pixelSize / 8)

    var glyphCopy = glyph
    var rectStorage = CGRect.null
    let bounds = CTFontGetBoundingRectsForGlyphs(font, .default,
                                                 &glyphCopy, &rectStorage, 1)

    let canvasWidth: Int
    let canvasHeight: Int
    let drawOrigin: CGPoint

    if !bounds.isNull, bounds.width > 0, bounds.height > 0 {
        canvasWidth = min(MAX_CANVAS_SIDE, Int(ceil(bounds.width)) + padding * 2)
        canvasHeight = min(MAX_CANVAS_SIDE, Int(ceil(bounds.height)) + padding * 2)
        // Shift the glyph so its ink starts at (padding, padding).
        drawOrigin = CGPoint(x: CGFloat(padding) - bounds.minX,
                             y: CGFloat(padding) - bounds.minY)
    } else {
        // Fallback for fonts that report no bounds: generous square canvas.
        canvasWidth = min(MAX_CANVAS_SIDE, pixelSize * 4)
        canvasHeight = min(MAX_CANVAS_SIDE, pixelSize * 4)
        drawOrigin = CGPoint(x: CGFloat(pixelSize), y: CGFloat(pixelSize))
    }

    guard let context = CGContext(data: nil, width: canvasWidth, height: canvasHeight,
                                  bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue:
                                      CGImageAlphaInfo.premultipliedLast.rawValue)) else {
        return nil
    }

    let glyphs: [CGGlyph] = [glyph]
    let positions: [CGPoint] = [drawOrigin]
    glyphs.withUnsafeBufferPointer { glyphBuffer in
        positions.withUnsafeBufferPointer { positionBuffer in
            CTFontDrawGlyphs(font, glyphBuffer.baseAddress!,
                             positionBuffer.baseAddress!, 1, context)
        }
    }

    guard let data = context.data else { return nil }
    let bytesPerRow = context.bytesPerRow
    let buffer = data.bindMemory(to: UInt8.self,
                                 capacity: bytesPerRow * canvasHeight)

    var pixels = [Pixel](repeating: Pixel(), count: canvasWidth * canvasHeight)
    for y in 0..<canvasHeight {
        let rowStart = y * bytesPerRow          // natural buffer order, no flip
        for x in 0..<canvasWidth {
            let source = rowStart + x * 4
            let alpha = buffer[source + 3]
            var pixel = Pixel()
            pixel.a = alpha
            if alpha > 0 {
                // Reverse premultiplication: colours independent of alpha.
                pixel.r = UInt8(min(255, Int(buffer[source]) * 255 / Int(alpha)))
                pixel.g = UInt8(min(255, Int(buffer[source + 1]) * 255 / Int(alpha)))
                pixel.b = UInt8(min(255, Int(buffer[source + 2]) * 255 / Int(alpha)))
            }
            pixels[y * canvasWidth + x] = pixel
        }
    }
    return Bitmap(width: canvasWidth, height: canvasHeight, pixels: pixels)
}

// MARK: - Monochrome pipeline

/// Converts a bitmap into ink values: the silhouette keeps a base amount of
/// ink, dark details become denser.
func inkGrid(from bitmap: Bitmap) -> Grid {
    var cells = [Float](repeating: 0, count: bitmap.pixels.count)
    for (index, pixel) in bitmap.pixels.enumerated() {
        guard pixel.a > 4 else { continue }
        let luminance = (0.299 * Float(pixel.r)
                       + 0.587 * Float(pixel.g)
                       + 0.114 * Float(pixel.b)) / 255
        let darkness = max(0, min(1, 1 - luminance))
        cells[index] = (Float(pixel.a) / 255)
            * (SILHOUETTE + (1 - SILHOUETTE) * darkness)
    }
    return crop(Grid(width: bitmap.width, height: bitmap.height, cells: cells))
}

/// Trims the empty border around the glyph.
func crop(_ grid: Grid, threshold: Float = 0.04) -> Grid {
    guard grid.width > 0, grid.height > 0 else { return grid }

    var minX = grid.width, maxX = -1, minY = grid.height, maxY = -1
    for y in 0..<grid.height {
        for x in 0..<grid.width where grid[x, y] > threshold {
            if x < minX { minX = x }
            if x > maxX { maxX = x }
            if y < minY { minY = y }
            if y > maxY { maxY = y }
        }
    }
    guard maxX >= minX, maxY >= minY else { return grid }

    let newWidth = maxX - minX + 1
    let newHeight = maxY - minY + 1
    var cells = [Float](repeating: 0, count: newWidth * newHeight)
    for y in 0..<newHeight {
        for x in 0..<newWidth {
            cells[y * newWidth + x] = grid[x + minX, y + minY]
        }
    }
    return Grid(width: newWidth, height: newHeight, cells: cells)
}

/// Reverses the vertical row order of a grid.
///
/// This is the single place where the orientation is corrected. It is
/// applied per glyph before multi-glyph sequences are composed.
func flipVertical(_ grid: Grid) -> Grid {
    guard grid.width > 0, grid.height > 0 else { return grid }

    var cells = grid.cells
    for y in 0..<grid.height / 2 {
        let top = y * grid.width
        let bottom = (grid.height - 1 - y) * grid.width
        for x in 0..<grid.width {
            cells.swapAt(top + x, bottom + x)
        }
    }
    return Grid(width: grid.width, height: grid.height, cells: cells)
}

/// Places several glyph grids next to each other, bottom aligned.
func placeSideBySide(_ grids: [Grid], gap: Int) -> Grid {
    guard !grids.isEmpty else { return Grid(width: 0, height: 0, cells: []) }

    let height = grids.map { $0.height }.max() ?? 0
    let totalWidth = grids.reduce(0) { $0 + $1.width } + gap * (grids.count - 1)
    guard height > 0, totalWidth > 0 else {
        return Grid(width: 0, height: 0, cells: [])
    }

    var cells = [Float](repeating: 0, count: totalWidth * height)
    var cursor = 0
    for grid in grids {
        let rowOffset = height - grid.height          // bottom aligned
        for y in 0..<grid.height {
            for x in 0..<grid.width {
                cells[(rowOffset + y) * totalWidth + cursor + x] = grid[x, y]
            }
        }
        cursor += grid.width + gap
    }
    return Grid(width: totalWidth, height: height, cells: cells)
}

/// Box-filter downsample to the requested character width.
/// `aspect` is the cell height/width ratio of the terminal font.
func downsample(_ grid: Grid, targetWidth: Int, aspect: CGFloat) -> Grid {
    guard grid.width > 0, grid.height > 0, targetWidth > 0 else { return grid }

    let targetHeight = max(1, Int((CGFloat(targetWidth) * CGFloat(grid.height)
                                   / CGFloat(grid.width) * aspect).rounded()))
    var cells = [Float](repeating: 0, count: targetWidth * targetHeight)

    for ty in 0..<targetHeight {
        let y0 = ty * grid.height / targetHeight
        let y1 = max(y0 + 1, (ty + 1) * grid.height / targetHeight)
        for tx in 0..<targetWidth {
            let x0 = tx * grid.width / targetWidth
            let x1 = max(x0 + 1, (tx + 1) * grid.width / targetWidth)

            var sum: Float = 0
            var count: Float = 0
            for y in y0..<min(y1, grid.height) {
                for x in x0..<min(x1, grid.width) {
                    sum += grid[x, y]
                    count += 1
                }
            }
            cells[ty * targetWidth + tx] = count > 0 ? sum / count : 0
        }
    }
    return Grid(width: targetWidth, height: targetHeight, cells: cells)
}

/// Auto-contrast: stretches the ink range so the darkest cell becomes fully dense.
func normalize(_ grid: inout Grid) {
    let peak = grid.peak
    guard peak > 0, peak < 1 else { return }
    for index in grid.cells.indices {
        grid.cells[index] = min(grid.cells[index] / peak, 1)
    }
}

func asciiLines(from grid: Grid, ramp: [Character], invert: Bool) -> [String] {
    let steps = ramp.count - 1
    var lines: [String] = []
    lines.reserveCapacity(grid.height)

    for y in 0..<grid.height {
        var line = String()
        line.reserveCapacity(grid.width)
        for x in 0..<grid.width {
            var value = grid[x, y]
            if invert { value = 1 - value }
            let index = min(max(Int((value * Float(steps)).rounded()), 0), steps)
            line.append(ramp[index])
        }
        lines.append(line)
    }
    return lines
}

/// Places several ASCII blocks next to each other.
func compose(_ blocks: [[String]], separator: String = "   ") -> String {
    let widths = blocks.map { block in block.map { $0.count }.max() ?? 0 }
    let height = blocks.map { $0.count }.max() ?? 0
    var lines: [String] = []

    for row in 0..<height {
        var parts: [String] = []
        for (index, block) in blocks.enumerated() {
            let text = row < block.count ? block[row] : ""
            parts.append(text + String(repeating: " ",
                                       count: max(0, widths[index] - text.count)))
        }
        var line = parts.joined(separator: separator)
        while line.hasSuffix(" ") { line.removeLast() }
        lines.append(line)
    }
    return lines.joined(separator: "\n")
}

// MARK: - Colour pipeline

/// Trims the transparent border around the glyph.
func crop(_ grid: PixelGrid, threshold: UInt8 = ALPHA_CUTOFF) -> PixelGrid {
    guard grid.width > 0, grid.height > 0 else { return grid }

    var minX = grid.width, maxX = -1, minY = grid.height, maxY = -1
    for y in 0..<grid.height {
        for x in 0..<grid.width where grid[x, y].a > threshold {
            if x < minX { minX = x }
            if x > maxX { maxX = x }
            if y < minY { minY = y }
            if y > maxY { maxY = y }
        }
    }
    guard maxX >= minX, maxY >= minY else { return grid }

    let newWidth = maxX - minX + 1
    let newHeight = maxY - minY + 1
    var pixels = [Pixel](repeating: Pixel(), count: newWidth * newHeight)
    for y in 0..<newHeight {
        for x in 0..<newWidth {
            pixels[y * newWidth + x] = grid[x + minX, y + minY]
        }
    }
    return PixelGrid(width: newWidth, height: newHeight, pixels: pixels)
}

/// Reverses the vertical row order of a pixel grid.
func flipVertical(_ grid: PixelGrid) -> PixelGrid {
    guard grid.width > 0, grid.height > 0 else { return grid }

    var pixels = grid.pixels   // copy before swapping in place
    for y in 0..<grid.height / 2 {
        let top = y * grid.width
        let bottom = (grid.height - 1 - y) * grid.width
        for x in 0..<grid.width {
            pixels.swapAt(top + x, bottom + x)
        }
    }
    return PixelGrid(width: grid.width, height: grid.height, pixels: pixels)
}

/// Places several pixel grids next to each other, bottom aligned.
func placeSideBySide(_ grids: [PixelGrid], gap: Int) -> PixelGrid {
    guard !grids.isEmpty else {
        return PixelGrid(width: 0, height: 0, pixels: [])
    }

    let height = grids.map { $0.height }.max() ?? 0
    let totalWidth = grids.reduce(0) { $0 + $1.width } + gap * (grids.count - 1)
    guard height > 0, totalWidth > 0 else {
        return PixelGrid(width: 0, height: 0, pixels: [])
    }

    var pixels = [Pixel](repeating: Pixel(), count: totalWidth * height)
    var cursor = 0
    for grid in grids {
        let rowOffset = height - grid.height          // bottom aligned
        for y in 0..<grid.height {
            for x in 0..<grid.width {
                pixels[(rowOffset + y) * totalWidth + cursor + x] = grid[x, y]
            }
        }
        cursor += grid.width + gap
    }
    return PixelGrid(width: totalWidth, height: height, pixels: pixels)
}

/// Area-average downsample to the requested number of terminal columns.
/// Each terminal line encodes two pixel rows (half blocks), so the sampled
/// grid needs about twice as many rows as the output will have lines.
func sample(_ grid: PixelGrid, targetWidth: Int) -> PixelGrid {
    guard grid.width > 0, grid.height > 0, targetWidth > 0 else { return grid }

    let targetHeight = max(2, Int((CGFloat(targetWidth) * CGFloat(grid.height)
                                   / CGFloat(grid.width)).rounded()))
    var pixels = [Pixel](repeating: Pixel(), count: targetWidth * targetHeight)

    for ty in 0..<targetHeight {
        let y0 = ty * grid.height / targetHeight
        let y1 = max(y0 + 1, (ty + 1) * grid.height / targetHeight)
        for tx in 0..<targetWidth {
            let x0 = tx * grid.width / targetWidth
            let x1 = max(x0 + 1, (tx + 1) * grid.width / targetWidth)

            var sumR = 0, sumG = 0, sumB = 0, sumA = 0
            var count = 0
            for y in y0..<min(y1, grid.height) {
                for x in x0..<min(x1, grid.width) {
                    let pixel = grid[x, y]
                    sumR += Int(pixel.r); sumG += Int(pixel.g)
                    sumB += Int(pixel.b); sumA += Int(pixel.a)
                    count += 1
                }
            }
            if count > 0 {
                pixels[ty * targetWidth + tx] = Pixel(
                    r: UInt8(sumR / count), g: UInt8(sumG / count),
                    b: UInt8(sumB / count), a: UInt8(sumA / count))
            }
        }
    }
    return PixelGrid(width: targetWidth, height: targetHeight, pixels: pixels)
}

// MARK: - ANSI colour output

/// Terminal colour: none = the terminal's own default background.
enum Color: Equatable {
    case none
    case rgb(UInt8, UInt8, UInt8)
}

/// One terminal cell: a half-block character plus its colours.
struct ColorCell: Equatable {
    var character: Character
    var foreground: Color
    var background: Color
}

func colorOf(_ pixel: Pixel, invert: Bool) -> Color {
    if invert {
        return .rgb(UInt8(255 - Int(pixel.r)),
                    UInt8(255 - Int(pixel.g)),
                    UInt8(255 - Int(pixel.b)))
    }
    return .rgb(pixel.r, pixel.g, pixel.b)
}

/// Maps one pair of pixel rows (top, bottom) onto a single terminal cell
/// using half blocks: the upper half of the cell takes the foreground
/// colour, the lower half the background colour.
func colorCell(top: Pixel, bottom: Pixel, invert: Bool) -> ColorCell {
    let hasTop = top.a > ALPHA_CUTOFF
    let hasBottom = bottom.a > ALPHA_CUTOFF

    switch (hasTop, hasBottom) {
    case (false, false):
        return ColorCell(character: " ", foreground: .none, background: .none)
    case (true, false):
        return ColorCell(character: "▀", foreground: colorOf(top, invert: invert),
                         background: .none)
    case (false, true):
        return ColorCell(character: "▄", foreground: colorOf(bottom, invert: invert),
                         background: .none)
    case (true, true):
        let topColor = colorOf(top, invert: invert)
        let bottomColor = colorOf(bottom, invert: invert)
        if topColor == bottomColor {
            return ColorCell(character: "█", foreground: topColor, background: .none)
        }
        return ColorCell(character: "▀", foreground: topColor, background: bottomColor)
    }
}

/// Builds the escape sequence that sets both colours, starting from a reset
/// so that no previous state leaks in.
func sgrSequence(_ cell: ColorCell) -> String {
    var sequence = "\(ESC)[0m"
    if case let .rgb(r, g, b) = cell.foreground {
        sequence += "\(ESC)[38;2;\(r);\(g);\(b)m"
    }
    if case let .rgb(r, g, b) = cell.background {
        sequence += "\(ESC)[48;2;\(r);\(g);\(b)m"
    }
    return sequence
}

/// The reset sequence, emitted on its own when a line ends on a coloured cell.
let sgrReset = "\(ESC)[0m"

/// Converts a pixel grid into terminal lines. Every line encodes two pixel
/// rows with half blocks; escape codes are emitted only when the colours
/// change, which keeps the output compact.
///
/// Trailing blank cells are already trimmed here: if a line ended with the
/// terminal-default-background reset, the terminal would fill the rest of the
/// line with a coloured stripe. Each line is therefore closed with its own
/// reset after the last visible cell.
func colorLines(from grid: PixelGrid, invert: Bool) -> [String] {
    var lines: [String] = []

    var y = 0
    while y < grid.height {
        // Only the columns up to the last coloured pixel belong on this line.
        var lineEnd = -1
        for x in 0..<grid.width {
            let top = grid[x, y]
            let bottom = y + 1 < grid.height ? grid[x, y + 1] : top
            if !colorCell(top: top, bottom: bottom, invert: invert).character.isWhitespace {
                lineEnd = x
            }
        }
        guard lineEnd >= 0 else {
            lines.append("")
            y += 2
            continue
        }

        var line = String()
        line.reserveCapacity((lineEnd + 1) * 4)
        var lastCell: ColorCell?
        for x in 0...lineEnd {
            let top = grid[x, y]
            // Odd row count: repeat the last row so the image is not cut off.
            let bottom = y + 1 < grid.height ? grid[x, y + 1] : top
            let cell = colorCell(top: top, bottom: bottom, invert: invert)

            if cell != lastCell {
                line += sgrSequence(cell)
            }
            line.append(cell.character)
            lastCell = cell
        }
        // Close the line on its own reset so no colour leaks past the emoji.
        if let lastCell, lastCell.foreground != .none || lastCell.background != .none {
            line += sgrReset
        }
        lines.append(line)
        y += 2
    }
    return lines
}

// MARK: - Coloured ASCII output

/// Box-filter downsample of a pixel grid to the requested character width,
/// returning the ink grid plus the average colour of every cell. This is the
/// shared foundation of the --color mode: ASCII ramp characters, each tinted
/// with the colour of the emoji pixels underneath.
func downsampleColored(_ grid: PixelGrid, targetWidth: Int, aspect: CGFloat) -> (Grid, PixelGrid) {
    guard grid.width > 0, grid.height > 0, targetWidth > 0 else {
        return (Grid(width: 0, height: 0, cells: []),
                PixelGrid(width: 0, height: 0, pixels: []))
    }

    let targetHeight = max(1, Int((CGFloat(targetWidth) * CGFloat(grid.height)
                                   / CGFloat(grid.width) * aspect).rounded()))
    var ink = [Float](repeating: 0, count: targetWidth * targetHeight)
    var colors = [Pixel](repeating: Pixel(), count: targetWidth * targetHeight)

    for ty in 0..<targetHeight {
        let y0 = ty * grid.height / targetHeight
        let y1 = max(y0 + 1, (ty + 1) * grid.height / targetHeight)
        for tx in 0..<targetWidth {
            let x0 = tx * grid.width / targetWidth
            let x1 = max(x0 + 1, (tx + 1) * grid.width / targetWidth)

            var inkSum: Float = 0
            var sumR = 0, sumG = 0, sumB = 0, count = 0
            for y in y0..<min(y1, grid.height) {
                for x in x0..<min(x1, grid.width) {
                    let pixel = grid[x, y]
                    guard pixel.a > 4 else { continue }
                    let luminance = (0.299 * Float(pixel.r)
                                   + 0.587 * Float(pixel.g)
                                   + 0.114 * Float(pixel.b)) / 255
                    let darkness = max(0, min(1, 1 - luminance))
                    inkSum += (Float(pixel.a) / 255)
                        * (SILHOUETTE + (1 - SILHOUETTE) * darkness)
                    sumR += Int(pixel.r); sumG += Int(pixel.g); sumB += Int(pixel.b)
                    count += 1
                }
            }
            if count > 0 {
                ink[ty * targetWidth + tx] = inkSum / Float(count)
                colors[ty * targetWidth + tx] = Pixel(
                    r: UInt8(sumR / count), g: UInt8(sumG / count),
                    b: UInt8(sumB / count), a: 255)
            }
        }
    }
    return (Grid(width: targetWidth, height: targetHeight, cells: ink),
            PixelGrid(width: targetWidth, height: targetHeight, pixels: colors))
}

/// Converts ink + colour grids into terminal lines: one ASCII ramp character
/// per cell, tinted with the cell's average colour. Blank cells (no emoji
/// ink at all) stay uncoloured spaces.
func asciiColorLines(ink: Grid, colors: PixelGrid,
                    ramp: [Character], invert: Bool) -> [String] {
    let steps = ramp.count - 1
    var lines: [String] = []
    lines.reserveCapacity(ink.height)

    for y in 0..<ink.height {
        // Only the columns up to the last visible character belong on this line.
        var lineEnd = -1
        for x in 0..<ink.width where colors[x, y].a > ALPHA_CUTOFF {
            lineEnd = x
        }
        guard lineEnd >= 0 else {
            lines.append("")
            continue
        }

        var line = String()
        line.reserveCapacity((lineEnd + 1) * 8)
        var lastCell: ColorCell?
        for x in 0...lineEnd {
            let hasInk = colors[x, y].a > ALPHA_CUTOFF
            var value = ink[x, y]
            if invert { value = 1 - value }
            let index = min(max(Int((value * Float(steps)).rounded()), 0), steps)
            let character = hasInk ? ramp[index] : " "
            let foreground: Color = hasInk ? colorOf(colors[x, y], invert: false) : .none
            let cell = ColorCell(character: character, foreground: foreground,
                                 background: .none)

            if cell != lastCell && hasInk {
                line += sgrSequence(cell)
            }
            line.append(cell.character)
            if hasInk { lastCell = cell }
        }
        // Close the line on its own reset so no colour leaks past the emoji.
        if lastCell != nil {
            line += sgrReset
        }
        lines.append(line)
    }
    return lines
}

// MARK: - Shared pipeline

/// Renders an emoji into one bitmap per glyph. Sequences (ZWJ, flags)
/// produce several bitmaps that are placed next to each other later on.
func renderBitmaps(_ text: String, pixelSize: Int) throws -> [Bitmap] {
    let font = emojiFont(pointSize: CGFloat(pixelSize))
    let glyphs = usableGlyphs(for: text, in: font)
    guard !glyphs.isEmpty else { throw RenderError.unsupportedGlyph(text) }

    var bitmaps: [Bitmap] = []
    for glyph in glyphs {
        if let bitmap = rasterize(glyph: glyph, font: font, pixelSize: pixelSize) {
            bitmaps.append(bitmap)
        }
    }
    guard !bitmaps.isEmpty else {
        throw RenderError.renderingFailed("glyph produced no pixels")
    }
    return bitmaps
}

// MARK: - Image input

/// Loads an image file (PNG, JPEG, ...) and rasterises it into a bitmap,
/// scaled so its longest side matches `pixelSize`. The result feeds the
/// same pipelines as a rendered emoji glyph.
func loadBitmap(path: String, pixelSize: Int) throws -> Bitmap {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw RenderError.imageLoadFailed("cannot read \"\(path)\"")
    }

    let scale = CGFloat(pixelSize) / CGFloat(max(image.width, image.height))
    let targetWidth = max(1, Int((CGFloat(image.width) * scale).rounded()))
    let targetHeight = max(1, Int((CGFloat(image.height) * scale).rounded()))

    guard let context = CGContext(data: nil, width: targetWidth, height: targetHeight,
                                  bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue:
                                      CGImageAlphaInfo.premultipliedLast.rawValue)) else {
        throw RenderError.imageLoadFailed("cannot create a drawing context")
    }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))

    guard let data = context.data else {
        throw RenderError.imageLoadFailed("cannot read the drawing context")
    }
    let bytesPerRow = context.bytesPerRow
    let buffer = data.bindMemory(to: UInt8.self,
                                 capacity: bytesPerRow * targetHeight)

    var pixels = [Pixel](repeating: Pixel(), count: targetWidth * targetHeight)
    for y in 0..<targetHeight {
        let rowStart = y * bytesPerRow
        for x in 0..<targetWidth {
            let source = rowStart + x * 4
            let alpha = buffer[source + 3]
            var pixel = Pixel()
            pixel.a = alpha
            if alpha > 0 {
                // Reverse premultiplication: colours independent of alpha.
                pixel.r = UInt8(min(255, Int(buffer[source]) * 255 / Int(alpha)))
                pixel.g = UInt8(min(255, Int(buffer[source + 1]) * 255 / Int(alpha)))
                pixel.b = UInt8(min(255, Int(buffer[source + 2]) * 255 / Int(alpha)))
            }
            pixels[y * targetWidth + x] = pixel
        }
    }
    return Bitmap(width: targetWidth, height: targetHeight, pixels: pixels)
}

// MARK: - Command line

struct Options {
    var emojis: [String] = []
    var input: String?
    var width = DEFAULT_WIDTH
    var size = DEFAULT_SIZE
    var aspect = DEFAULT_CELL_ASPECT
    var invert = false
    var flip = false
    var mode = OutputMode.ascii
    var ramp = Array(DEFAULT_RAMP)
}

func printUsage() {
    let usage = """
    Usage: emojii [options] EMOJI ...
           emojii --input IMAGE [options]

    Options:
      -w, --width <N>     output width in terminal columns (default: \(DEFAULT_WIDTH))
      -s, --size <N>      internal render size in px (default: \(DEFAULT_SIZE))
      -a, --aspect <F>    cell height/width ratio, ASCII modes only (default: \(DEFAULT_CELL_ASPECT))
      -r, --ramp <CHARS>  light -> dense characters, ASCII modes only (default: "\(DEFAULT_RAMP)")
      -i, --invert        invert the output
      -f, --flip          reverse the row order (fixes upside-down output)
      -c, --color         ASCII output coloured with ANSI 24-bit codes
          --8bit          half-block output with ANSI 24-bit colour
          --no-color      plain ASCII output (default)
      -I, --input <FILE>  use an image file (PNG, JPEG, ...) instead of emoji
      -h, --help          show this help
      -v, --version       print the version and exit

    Output is plain ASCII by default; --color keeps the ASCII ramp but tints
    the characters with the emoji's own colours, --8bit switches to the
    half-block style. With --input, the image is treated like an emoji:
    all other options apply unchanged.

    Examples:
      emojii 🐷
      emojii 🐷 🍕 ❤ --width 50
      emojii 🐷 --color --width 60
      emojii 🐷 --8bit --width 60
      emojii 🚀 --no-color --ramp " .o*@" --invert
      emojii 🐷 --flip
      emojii --input photo.png --width 60
      emojii --input photo.png --8bit --width 80
    """
    FileHandle.standardOutput.write(Data((usage + "\n").utf8))
}

/// Prints the version line and exits with code 0.
func printVersion() -> Never {
    print("emojii \(VERSION)")
    exit(0)
}

/// Prints an error message plus usage and exits with code 2.
func fail(_ message: String) -> Never {
    if !message.isEmpty {
        FileHandle.standardError.write(Data((message + "\n").utf8))
    }
    printUsage()
    exit(2)
}

func parseArguments(_ arguments: [String]) -> Options? {
    var options = Options()
    var index = 0

    while index < arguments.count {
        var argument = arguments[index]
        index += 1
        var inlineValue: String?

        // Accept "--width=50" in addition to "--width 50".
        if argument.hasPrefix("--"), let equals = argument.firstIndex(of: "=") {
            inlineValue = String(argument[argument.index(after: equals)...])
            argument = String(argument[argument.startIndex..<equals])
        }

        switch argument {
        case "-w", "--width", "-s", "--size", "-a", "--aspect", "-r", "--ramp",
             "-I", "--input":
            let raw: String
            if let inline = inlineValue {
                raw = inline
            } else if index < arguments.count {
                raw = arguments[index]
                index += 1
            } else {
                fail("missing value for \(argument)")
            }

            switch argument {
            case "-w", "--width":
                guard let value = Int(raw), value > 0 else { fail("invalid width: \(raw)") }
                options.width = value
            case "-s", "--size":
                guard let value = Int(raw), value > 0 else { fail("invalid size: \(raw)") }
                options.size = value
            case "-a", "--aspect":
                guard let value = Double(raw), value > 0.05, value < 4 else {
                    fail("invalid aspect: \(raw)")
                }
                options.aspect = CGFloat(value)
            case "-I", "--input":
                options.input = raw
            default:
                guard raw.count > 1 else { fail("ramp needs at least two characters") }
                options.ramp = Array(raw)
            }

        case "-i", "--invert":
            options.invert = true

        case "-f", "--flip":
            options.flip = true

        case "-c", "--color":
            options.mode = .color

        case "--8bit":
            options.mode = .blocks

        case "--no-color":
            options.mode = .ascii

        case "-h", "--help":
            printUsage()
            exit(0)

        case "-v", "--version":
            printVersion()

        default:
            if argument.hasPrefix("-") { fail("unknown option: \(argument)") }
            options.emojis.append(argument)
        }
    }
    // Emoji arguments or --input are both valid sources.
    return (options.emojis.isEmpty && options.input == nil) ? nil : options
}

// MARK: - Entry point

let arguments = Array(CommandLine.arguments.dropFirst())
guard let options = parseArguments(arguments) else {
    fail("no emoji given")
}

let renderSize = min(max(options.size, MIN_RENDER_SIZE), MAX_RENDER_SIZE)

let useColor = options.mode != .ascii
let useBlocks = options.mode == .blocks

var monoBlocks: [[String]] = []
var colorBlocks: [String] = []

// One bitmap per source: the --input image, or every emoji argument.
// A source that fails to load only produces a warning; the rest still render.
var sources: [(bitmap: Bitmap, label: String)] = []
if let path = options.input {
    do {
        sources.append((try loadBitmap(path: path, pixelSize: renderSize), path))
    } catch let error as RenderError {
        FileHandle.standardError.write(Data("warning: \(error.description)\n".utf8))
    } catch {
        FileHandle.standardError.write(Data("warning: \(error.localizedDescription)\n".utf8))
    }
}
for emoji in options.emojis {
    do {
        sources.append((try renderBitmaps(emoji, pixelSize: renderSize)[0], emoji))
    } catch let error as RenderError {
        FileHandle.standardError.write(Data("warning: \(error.description)\n".utf8))
    } catch {
        FileHandle.standardError.write(Data("warning: \(error.localizedDescription)\n".utf8))
    }
}

for source in sources {
    do {
        let bitmaps = [source.bitmap]

        if useColor {
            var grids = bitmaps.map {
                crop(PixelGrid(width: $0.width, height: $0.height, pixels: $0.pixels))
            }
            if options.flip {
                grids = grids.map(flipVertical)
            }
            let composed = grids.count == 1
                ? grids[0]
                : placeSideBySide(grids, gap: max(1, renderSize / 16))

            if useBlocks {
                let sampled = sample(composed, targetWidth: options.width)
                guard sampled.hasInk else {
                    throw RenderError.renderingFailed("glyph is blank")
                }
                colorBlocks.append(colorLines(from: sampled, invert: options.invert)
                                     .joined(separator: "\n"))
            } else {
                let (ink, colors) = downsampleColored(composed, targetWidth: options.width,
                                                      aspect: options.aspect)
                var normalized = ink
                normalize(&normalized)
                guard normalized.peak > 0.05 else {
                    throw RenderError.renderingFailed("glyph is blank")
                }
                colorBlocks.append(asciiColorLines(ink: normalized, colors: colors,
                                                   ramp: options.ramp,
                                                   invert: options.invert)
                                     .joined(separator: "\n"))
            }
        } else {
            var grids = bitmaps.map { inkGrid(from: $0) }
            if options.flip {
                grids = grids.map(flipVertical)
            }
            let composed = grids.count == 1
                ? grids[0]
                : placeSideBySide(grids, gap: max(1, renderSize / 16))
            guard composed.peak > 0.05 else {
                throw RenderError.renderingFailed("glyph is blank")
            }
            var sampled = downsample(composed, targetWidth: options.width,
                                     aspect: options.aspect)
            normalize(&sampled)
            monoBlocks.append(asciiLines(from: sampled, ramp: options.ramp,
                                         invert: options.invert))
        }
    } catch let error as RenderError {
        FileHandle.standardError.write(Data("warning: \(error.description)\n".utf8))
    } catch {
        FileHandle.standardError.write(Data("warning: \(error.localizedDescription)\n".utf8))
    }
}

guard !monoBlocks.isEmpty || !colorBlocks.isEmpty else { exit(1) }

if useColor {
    // Blank line between emoji, and a final reset so the shell prompt is
    // not left coloured.
    print(colorBlocks.joined(separator: "\n\n") + "\n\(ESC)[0m")
} else {
    print(compose(monoBlocks))
}
