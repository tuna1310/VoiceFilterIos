import Foundation
import CoreGraphics
import UIKit

/// Deterministic pure-CoreGraphics 3D Isometric AR Renderer shared by BOTH
/// the live SwiftUI Canvas preview and the offline AVVideoCompositing MP4 renderer.
public enum IsometricSceneRenderer {
    // Official palette aligned with original Voice Filter & VoiceFilterAdr
    private static let runwayLime = UIColor(red: 174 / 255.0, green: 234 / 255.0, blue: 0 / 255.0, alpha: 1.0)
    private static let runwayLimeLight = UIColor(red: 198 / 255.0, green: 255 / 255.0, blue: 0 / 255.0, alpha: 1.0)
    private static let runwayBevel1 = UIColor(red: 85 / 255.0, green: 122 / 255.0, blue: 96 / 255.0, alpha: 1.0)
    private static let runwayBevel2 = UIColor(red: 55 / 255.0, green: 71 / 255.0, blue: 79 / 255.0, alpha: 1.0)

    private static let foxOrange = UIColor(red: 1.0, green: 109 / 255.0, blue: 0.0, alpha: 1.0)
    private static let foxTopOrange = UIColor(red: 1.0, green: 152 / 255.0, blue: 0.0, alpha: 1.0)
    private static let foxSideOrange = UIColor(red: 230 / 255.0, green: 81 / 255.0, blue: 0.0, alpha: 1.0)
    private static let foxEarDark = UIColor(red: 191 / 255.0, green: 54 / 255.0, blue: 12 / 255.0, alpha: 1.0)

    private static let gateWood = UIColor(red: 196 / 255.0, green: 154 / 255.0, blue: 108 / 255.0, alpha: 1.0)
    private static let gateWoodSide = UIColor(red: 161 / 255.0, green: 124 / 255.0, blue: 80 / 255.0, alpha: 1.0)
    private static let gateWoodTop = UIColor(red: 220 / 255.0, green: 193 / 255.0, blue: 158 / 255.0, alpha: 1.0)
    private static let gateDoorway = UIColor(red: 93 / 255.0, green: 64 / 255.0, blue: 55 / 255.0, alpha: 1.0)

    public static func renderChallengeOverlay(
        in context: CGContext,
        size: CGSize,
        timeSeconds: Double,
        currentWord: String?,
        currentPhonetic: String?,
        nextWord: String?,
        gateProgress: CGFloat,
        isRunning: Bool,
        isGateSuccess: Bool,
        isGateFailure: Bool
    ) {
        let width = size.width
        let height = size.height
        guard width > 0, height > 0 else { return }

        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        let u = max(width / 390.0, 1.0)
        let speed: Double = isRunning ? 166.0 : 71.0
        let roadOffset = CGFloat(fmod(timeSeconds * speed, 100.0))
        let bobbing = isRunning ? CGFloat(sin(timeSeconds * 12.0) * 3.5) * u : 0.0
        let failureShake = isGateFailure ? CGFloat(sin(timeSeconds * 52.0) * 8.0) * u : 0.0

        // 1. Diagonal Isometric Lime Runway
        drawIsometricRunway(in: context, width: width, height: height, u: u, roadOffset: roadOffset)

        // 2. Mascot Position
        let jumpY = isGateSuccess ? -16.0 * u : 0.0
        let charBaseX = width * 0.31
        let charBaseY = height * 0.77 + bobbing + jumpY

        // 3. Gate Path
        let startGateX = width * 0.86
        let startGateY = height * 0.43
        let targetGateX = width * 0.44
        let targetGateY = height * 0.73

        let clampedProgress = min(max(gateProgress, 0.0), 1.0)
        let extraAfter = gateProgress > 1.0 ? (gateProgress - 1.0) : 0.0

        let gateX = startGateX + (targetGateX - startGateX) * clampedProgress - (width * 0.36 * extraAfter) + failureShake
        let gateY = startGateY + (targetGateY - startGateY) * clampedProgress + (height * 0.24 * extraAfter)
        let gateScale = 0.74 + 0.36 * clampedProgress

        if gateProgress <= 1.0, let word = currentWord, !word.isEmpty {
            drawWordGate(
                in: context,
                gateX: gateX,
                gateY: gateY,
                u: u,
                scale: gateScale,
                wordText: word,
                phoneticText: currentPhonetic,
                isPassed: false,
                isSuccess: isGateSuccess,
                isFailure: isGateFailure
            )
        }

        // 4. Cube Fox Mascot
        drawCubeFox(in: context, charX: charBaseX, charY: charBaseY, u: u, scale: 1.0, isHappy: isGateSuccess)

        if gateProgress > 1.0, let word = currentWord, !word.isEmpty {
            drawWordGate(
                in: context,
                gateX: gateX,
                gateY: gateY,
                u: u,
                scale: gateScale,
                wordText: word,
                phoneticText: currentPhonetic,
                isPassed: true,
                isSuccess: isGateSuccess,
                isFailure: isGateFailure
            )
        }

        // 5. Distant Next Gate Preview
        if gateProgress >= 0.65, let next = nextWord, !next.isEmpty {
            let nextProg = ((gateProgress - 0.65) / 0.35) * 0.28
            let nx = startGateX + (targetGateX - startGateX) * nextProg
            let ny = startGateY + (targetGateY - startGateY) * nextProg
            drawWordGate(
                in: context,
                gateX: nx,
                gateY: ny,
                u: u,
                scale: 0.52 + 0.25 * nextProg,
                wordText: next,
                phoneticText: nil,
                isPassed: false,
                isSuccess: false,
                isFailure: false
            )
        }
    }

    public static func renderPreviewCard(
        in context: CGContext,
        size: CGSize,
        word: String,
        phonetic: String?,
        accentColor: UIColor,
        isLarge: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 0, h > 0 else { return }

        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        let u = max(w / 220.0, 0.75)

        // Gradient background
        let colors = [
            accentColor.withAlphaComponent(0.92).cgColor,
            UIColor(red: 22 / 255.0, green: 50 / 255.0, blue: 92 / 255.0, alpha: 1.0).cgColor
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        }

        // Subtle polka dots
        context.setFillColor(UIColor.white.withAlphaComponent(0.14).cgColor)
        let spacing = 22.0 * u
        var y = spacing * 0.6
        while y < h * 0.65 {
            var x = spacing * 0.6
            while x < w {
                context.fillEllipse(in: CGRect(x: x - 1.6 * u, y: y - 1.6 * u, width: 3.2 * u, height: 3.2 * u))
                x += spacing
            }
            y += spacing
        }

        // Diagonal mini runway
        let p1 = CGPoint(x: -w * 0.2, y: h * 1.02)
        let p2 = CGPoint(x: w * 0.42, y: h * 0.50)
        let p3 = CGPoint(x: w * 1.25, y: h * 0.50)
        let p4 = CGPoint(x: w * 0.58, y: h * 1.02)

        context.saveGState()
        context.setFillColor(runwayBevel2.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: p1.x, y: p1.y + 18 * u))
        context.addLine(to: CGPoint(x: p4.x, y: p4.y + 18 * u))
        context.addLine(to: CGPoint(x: p3.x, y: p3.y + 18 * u))
        context.addLine(to: p3)
        context.addLine(to: p4)
        context.addLine(to: p1)
        context.closePath()
        context.fillPath()

        context.setFillColor(runwayLime.cgColor)
        context.beginPath()
        context.move(to: p1)
        context.addLine(to: p2)
        context.addLine(to: p3)
        context.addLine(to: p4)
        context.closePath()
        context.fillPath()
        context.restoreGState()

        // F1 stripes
        let stripes = 12
        for s in 0..<stripes {
            let t1 = CGFloat(s) / CGFloat(stripes)
            let t2 = (CGFloat(s) + 0.5) / CGFloat(stripes)
            let col = (s % 2 == 0) ? UIColor(red: 211 / 255.0, green: 47 / 255.0, blue: 47 / 255.0, alpha: 1.0) : UIColor.white
            context.setStrokeColor(col.cgColor)
            context.setLineWidth(4.0 * u)
            context.beginPath()
            context.move(to: CGPoint(x: p1.x + (p2.x - p1.x) * (1 - t1), y: p1.y + (p2.y - p1.y) * (1 - t1)))
            context.addLine(to: CGPoint(x: p1.x + (p2.x - p1.x) * (1 - t2), y: p1.y + (p2.y - p1.y) * (1 - t2)))
            context.strokePath()

            context.beginPath()
            context.move(to: CGPoint(x: p4.x + (p3.x - p4.x) * (1 - t1), y: p4.y + (p3.y - p4.y) * (1 - t1)))
            context.addLine(to: CGPoint(x: p4.x + (p3.x - p4.x) * (1 - t2), y: p4.y + (p3.y - p4.y) * (1 - t2)))
            context.strokePath()
        }

        drawWordGate(
            in: context,
            gateX: w * 0.52,
            gateY: h * 0.78,
            u: u * 0.78,
            scale: isLarge ? 1.05 : 0.92,
            wordText: word,
            phoneticText: phonetic,
            isPassed: false,
            isSuccess: false,
            isFailure: false
        )

        drawCubeFox(in: context, charX: w * 0.22, charY: h * 0.88, u: u * 0.70, scale: 0.9, isHappy: false)
    }

    // MARK: - Primitives

    private static func drawIsometricRunway(in context: CGContext, width: CGFloat, height: CGFloat, u: CGFloat, roadOffset: CGFloat) {
        let p1 = CGPoint(x: width * -0.18, y: height * 0.98)
        let p2 = CGPoint(x: width * 0.56, y: height * 0.44)
        let p3 = CGPoint(x: width * 1.24, y: height * 0.44)
        let p4 = CGPoint(x: width * 0.46, y: height * 0.98)

        let bevelDeep = 24.0 * u
        let bevelTop = 12.0 * u

        context.setFillColor(runwayBevel2.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: p1.x, y: p1.y + bevelDeep))
        context.addLine(to: CGPoint(x: p4.x, y: p4.y + bevelDeep))
        context.addLine(to: CGPoint(x: p3.x, y: p3.y + bevelDeep))
        context.addLine(to: p3)
        context.addLine(to: p4)
        context.addLine(to: p1)
        context.closePath()
        context.fillPath()

        context.setFillColor(runwayBevel1.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: p1.x, y: p1.y + bevelTop))
        context.addLine(to: CGPoint(x: p4.x, y: p4.y + bevelTop))
        context.addLine(to: CGPoint(x: p3.x, y: p3.y + bevelTop))
        context.addLine(to: p3)
        context.addLine(to: p4)
        context.addLine(to: p1)
        context.closePath()
        context.fillPath()

        context.setFillColor(runwayLime.cgColor)
        context.beginPath()
        context.move(to: p1)
        context.addLine(to: p2)
        context.addLine(to: p3)
        context.addLine(to: p4)
        context.closePath()
        context.fillPath()

        // Animated square road tiles
        for i in 0...12 {
            let t = fmod(CGFloat(i) * 80.0 + roadOffset * 10.0, 1000.0) / 1000.0
            let xLeft = p1.x + (p2.x - p1.x) * (1.0 - t)
            let yLeft = p1.y + (p2.y - p1.y) * (1.0 - t)
            let xRight = p4.x + (p3.x - p4.x) * (1.0 - t)
            let yRight = p4.y + (p3.y - p4.y) * (1.0 - t)

            let sqW = (14.0 + (1.0 - t) * 12.0) * u
            let sqH = (8.0 + (1.0 - t) * 6.0) * u
            let cx = (xLeft + xRight) / 2.0 + CGFloat((i % 3) - 1) * 26.0 * u
            let cy = (yLeft + yRight) / 2.0

            let tileColor = (i % 2 == 0) ? runwayLimeLight.withAlphaComponent(0.65) : UIColor.white.withAlphaComponent(0.35)
            context.setFillColor(tileColor.cgColor)
            context.fill(CGRect(x: cx - sqW / 2.0, y: cy - sqH / 2.0, width: sqW, height: sqH))
        }

        // F1 Red-White Curb Stripes
        let stripeCount = 20
        for s in 0..<stripeCount {
            let t1 = CGFloat(s) / CGFloat(stripeCount)
            let t2 = (CGFloat(s) + 0.5) / CGFloat(stripeCount)
            let sColor = (s % 2 == 0) ? UIColor(red: 211 / 255.0, green: 47 / 255.0, blue: 47 / 255.0, alpha: 1.0) : UIColor.white

            context.setStrokeColor(sColor.cgColor)
            context.setLineWidth(5.0 * u)

            context.beginPath()
            context.move(to: CGPoint(x: p1.x + (p2.x - p1.x) * (1.0 - t1), y: p1.y + (p2.y - p1.y) * (1.0 - t1)))
            context.addLine(to: CGPoint(x: p1.x + (p2.x - p1.x) * (1.0 - t2), y: p1.y + (p2.y - p1.y) * (1.0 - t2)))
            context.strokePath()

            context.beginPath()
            context.move(to: CGPoint(x: p4.x + (p3.x - p4.x) * (1.0 - t1), y: p4.y + (p3.y - p4.y) * (1.0 - t1)))
            context.addLine(to: CGPoint(x: p4.x + (p3.x - p4.x) * (1.0 - t2), y: p4.y + (p3.y - p4.y) * (1.0 - t2)))
            context.strokePath()
        }
    }

    private static func drawCubeFox(in context: CGContext, charX: CGFloat, charY: CGFloat, u: CGFloat, scale: CGFloat, isHappy: Bool) {
        let s = scale * u
        let bw = 46.0 * s
        let bh = 38.0 * s
        let bd = 30.0 * s

        // Ground shadow
        context.setFillColor(UIColor.black.withAlphaComponent(0.24).cgColor)
        context.fillEllipse(in: CGRect(x: charX - bw * 0.72, y: charY + bh * 0.12, width: bw * 1.45, height: 16.0 * s))

        // Tail
        context.setFillColor(foxSideOrange.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: charX - bw * 0.45, y: charY - bh * 0.25))
        context.addLine(to: CGPoint(x: charX - bw * 0.95, y: charY - bh * 0.55))
        context.addLine(to: CGPoint(x: charX - bw * 0.75, y: charY - bh * 0.85))
        context.addLine(to: CGPoint(x: charX - bw * 0.35, y: charY - bh * 0.45))
        context.closePath()
        context.fillPath()

        // Left 3D face
        context.setFillColor(foxSideOrange.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: charX - bw / 2, y: charY))
        context.addLine(to: CGPoint(x: charX - bw / 2 - bd * 0.65, y: charY - bd * 0.45))
        context.addLine(to: CGPoint(x: charX - bw / 2 - bd * 0.65, y: charY - bd * 0.45 - bh))
        context.addLine(to: CGPoint(x: charX - bw / 2, y: charY - bh))
        context.closePath()
        context.fillPath()

        // Top face
        context.setFillColor(foxTopOrange.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: charX - bw / 2, y: charY - bh))
        context.addLine(to: CGPoint(x: charX - bw / 2 - bd * 0.65, y: charY - bd * 0.45 - bh))
        context.addLine(to: CGPoint(x: charX + bw / 2 - bd * 0.65, y: charY - bd * 0.45 - bh))
        context.addLine(to: CGPoint(x: charX + bw / 2, y: charY - bh))
        context.closePath()
        context.fillPath()

        // Front face
        context.setFillColor(foxOrange.cgColor)
        context.fill(CGRect(x: charX - bw / 2, y: charY - bh, width: bw, height: bh))

        // Ears
        context.setFillColor(foxEarDark.cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: charX - bw * 0.36, y: charY - bh))
        context.addLine(to: CGPoint(x: charX - bw * 0.24, y: charY - bh - 16.0 * s))
        context.addLine(to: CGPoint(x: charX - bw * 0.08, y: charY - bh))
        context.closePath()
        context.fillPath()

        context.beginPath()
        context.move(to: CGPoint(x: charX + bw * 0.08, y: charY - bh))
        context.addLine(to: CGPoint(x: charX + bw * 0.24, y: charY - bh - 16.0 * s))
        context.addLine(to: CGPoint(x: charX + bw * 0.36, y: charY - bh))
        context.closePath()
        context.fillPath()

        // White snout + black nose
        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: charX + bw * 0.16, y: charY - bh * 0.48, width: 16.0 * s, height: 14.0 * s))
        context.setFillColor(UIColor(red: 28 / 255.0, green: 27 / 255.0, blue: 31 / 255.0, alpha: 1.0).cgColor)
        context.fillEllipse(in: CGRect(x: charX + bw * 0.32 - 3.5 * s, y: charY - bh * 0.40 - 3.5 * s, width: 7.0 * s, height: 7.0 * s))

        // Eyes
        if isHappy {
            context.setStrokeColor(UIColor(red: 28 / 255.0, green: 27 / 255.0, blue: 31 / 255.0, alpha: 1.0).cgColor)
            context.setLineWidth(2.6 * s)
            context.setLineCap(.round)
            context.beginPath()
            context.addArc(center: CGPoint(x: charX - bw * 0.14, y: charY - bh * 0.64), radius: 4.0 * s, startAngle: .pi, endAngle: 0, clockwise: false)
            context.strokePath()
            context.beginPath()
            context.addArc(center: CGPoint(x: charX + bw * 0.18, y: charY - bh * 0.64), radius: 4.0 * s, startAngle: .pi, endAngle: 0, clockwise: false)
            context.strokePath()
        } else {
            context.setFillColor(UIColor(red: 28 / 255.0, green: 27 / 255.0, blue: 31 / 255.0, alpha: 1.0).cgColor)
            context.fillEllipse(in: CGRect(x: charX - bw * 0.14 - 3.8 * s, y: charY - bh * 0.66 - 3.8 * s, width: 7.6 * s, height: 7.6 * s))
            context.fillEllipse(in: CGRect(x: charX + bw * 0.18 - 3.8 * s, y: charY - bh * 0.66 - 3.8 * s, width: 7.6 * s, height: 7.6 * s))

            context.setFillColor(UIColor.white.cgColor)
            context.fillEllipse(in: CGRect(x: charX - bw * 0.16 - 1.4 * s, y: charY - bh * 0.68 - 1.4 * s, width: 2.8 * s, height: 2.8 * s))
            context.fillEllipse(in: CGRect(x: charX + bw * 0.16 - 1.4 * s, y: charY - bh * 0.68 - 1.4 * s, width: 2.8 * s, height: 2.8 * s))
        }
    }

    private static func drawWordGate(
        in context: CGContext,
        gateX: CGFloat,
        gateY: CGFloat,
        u: CGFloat,
        scale: CGFloat,
        wordText: String,
        phoneticText: String?,
        isPassed: Bool,
        isSuccess: Bool,
        isFailure: Bool
    ) {
        let s = scale * u
        let gateW = 190.0 * s
        let gateH = 160.0 * s
        let doorW = 74.0 * s
        let doorH = 68.0 * s
        let thick = 26.0 * s
        let alpha: CGFloat = isPassed ? 0.6 : 1.0

        // Right 3D thickness
        context.setFillColor(gateWoodSide.withAlphaComponent(alpha).cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: gateX + gateW / 2, y: gateY))
        context.addLine(to: CGPoint(x: gateX + gateW / 2 + thick * 0.65, y: gateY - thick * 0.45))
        context.addLine(to: CGPoint(x: gateX + gateW / 2 + thick * 0.65, y: gateY - thick * 0.45 - gateH))
        context.addLine(to: CGPoint(x: gateX + gateW / 2, y: gateY - gateH))
        context.closePath()
        context.fillPath()

        // Top 3D face
        context.setFillColor(gateWoodTop.withAlphaComponent(alpha).cgColor)
        context.beginPath()
        context.move(to: CGPoint(x: gateX - gateW / 2, y: gateY - gateH))
        context.addLine(to: CGPoint(x: gateX - gateW / 2 + thick * 0.65, y: gateY - thick * 0.45 - gateH))
        context.addLine(to: CGPoint(x: gateX + gateW / 2 + thick * 0.65, y: gateY - thick * 0.45 - gateH))
        context.addLine(to: CGPoint(x: gateX + gateW / 2, y: gateY - gateH))
        context.closePath()
        context.fillPath()

        // Front wooden face with doorway cutout
        let frontPath = CGMutablePath()
        frontPath.move(to: CGPoint(x: gateX - gateW / 2, y: gateY))
        frontPath.addLine(to: CGPoint(x: gateX - doorW / 2, y: gateY))
        frontPath.addLine(to: CGPoint(x: gateX - doorW / 2, y: gateY - doorH))
        frontPath.addLine(to: CGPoint(x: gateX + doorW / 2, y: gateY - doorH))
        frontPath.addLine(to: CGPoint(x: gateX + doorW / 2, y: gateY))
        frontPath.addLine(to: CGPoint(x: gateX + gateW / 2, y: gateY))
        frontPath.addLine(to: CGPoint(x: gateX + gateW / 2, y: gateY - gateH))
        frontPath.addLine(to: CGPoint(x: gateX - gateW / 2, y: gateY - gateH))
        frontPath.closeSubpath()

        context.setFillColor(gateWood.withAlphaComponent(alpha).cgColor)
        context.addPath(frontPath)
        context.fillPath()

        // Doorway arch
        context.setFillColor(gateDoorway.cgColor)
        context.fill(CGRect(x: gateX - doorW / 2, y: gateY - doorH, width: doorW, height: doorH))

        // Signboard plaque on upper gate
        if !wordText.isEmpty {
            let margin = 10.0 * s
            let plaqueW = gateW - margin * 2
            let hasPhonetic = !(phoneticText ?? "").isEmpty
            let plaqueH = hasPhonetic ? 66.0 * s : 52.0 * s
            let plaqueTop = gateY - gateH + 12.0 * s
            let plaqueLeft = gateX - plaqueW / 2.0
            let plaqueRect = CGRect(x: plaqueLeft, y: plaqueTop, width: plaqueW, height: plaqueH)

            let bgColor: UIColor = isSuccess
                ? UIColor(red: 10 / 255.0, green: 77 / 255.0, blue: 40 / 255.0, alpha: 1.0)
                : (isFailure ? UIColor(red: 92 / 255.0, green: 10 / 255.0, blue: 24 / 255.0, alpha: 1.0) : UIColor(red: 30 / 255.0, green: 41 / 255.0, blue: 59 / 255.0, alpha: 0.92))
            let borderColor: UIColor = isSuccess
                ? UIColor(red: 0.0, green: 1.0, blue: 102 / 255.0, alpha: 1.0)
                : (isFailure ? UIColor(red: 1.0, green: 23 / 255.0, blue: 68 / 255.0, alpha: 1.0) : UIColor(red: 1.0, green: 224 / 255.0, blue: 130 / 255.0, alpha: 1.0))

            let plaquePath = UIBezierPath(roundedRect: plaqueRect, cornerRadius: 12.0 * s)
            context.setFillColor(bgColor.cgColor)
            context.addPath(plaquePath.cgPath)
            context.fillPath()

            context.setStrokeColor(borderColor.cgColor)
            context.setLineWidth(2.5 * s)
            context.addPath(plaquePath.cgPath)
            context.strokePath()

            let textColor: UIColor = isSuccess
                ? UIColor(red: 0.0, green: 1.0, blue: 102 / 255.0, alpha: 1.0)
                : (isFailure ? UIColor(red: 1.0, green: 82 / 255.0, blue: 82 / 255.0, alpha: 1.0) : .white)

            let maxW = plaqueW - 16.0 * s
            var fontSize = 34.0 * s
            var font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
            let measured = (wordText as NSString).size(withAttributes: [.font: font]).width
            if measured > maxW, measured > 0 {
                fontSize = max(fontSize * (maxW / measured), 15.0 * s)
                font = UIFont.systemFont(ofSize: fontSize, weight: .heavy)
            }

            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            paragraph.lineBreakMode = .byTruncatingTail

            let shadow = NSShadow()
            shadow.shadowColor = UIColor.black
            shadow.shadowBlurRadius = 4.0 * s
            shadow.shadowOffset = CGSize(width: 0, height: 2.0 * s)

            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: textColor,
                .paragraphStyle: paragraph,
                .shadow: shadow
            ]
            let textSize = (wordText as NSString).size(withAttributes: attrs)
            let centerY = hasPhonetic ? (plaqueTop + plaqueH * 0.36) : (plaqueTop + plaqueH * 0.50)
            let drawRect = CGRect(x: plaqueLeft + 8.0 * s, y: centerY - textSize.height / 2.0, width: maxW, height: textSize.height)
            (wordText as NSString).draw(in: drawRect, withAttributes: attrs)

            if let ipa = phoneticText, !ipa.isEmpty {
                var ipaSize = max(13.0 * s, 9.0)
                var ipaFont = UIFont.systemFont(ofSize: ipaSize, weight: .medium)
                let ipaMeasured = (ipa as NSString).size(withAttributes: [.font: ipaFont]).width
                if ipaMeasured > maxW, ipaMeasured > 0 {
                    ipaSize = max(ipaSize * (maxW / ipaMeasured), 8.0)
                    ipaFont = UIFont.systemFont(ofSize: ipaSize, weight: .medium)
                }
                let ipaAttrs: [NSAttributedString.Key: Any] = [
                    .font: ipaFont,
                    .foregroundColor: UIColor(red: 1.0, green: 224 / 255.0, blue: 130 / 255.0, alpha: 1.0),
                    .paragraphStyle: paragraph
                ]
                let ipaH = (ipa as NSString).size(withAttributes: ipaAttrs).height
                let ipaRect = CGRect(x: plaqueLeft + 6.0 * s, y: plaqueTop + plaqueH - ipaH - 7.0 * s, width: plaqueW - 12.0 * s, height: ipaH)
                (ipa as NSString).draw(in: ipaRect, withAttributes: ipaAttrs)
            }
        }

        // Decorative Torus Ring
        let torusColor: UIColor = isSuccess
            ? UIColor(red: 0.0, green: 1.0, blue: 102 / 255.0, alpha: 1.0)
            : (isFailure ? UIColor(red: 1.0, green: 23 / 255.0, blue: 68 / 255.0, alpha: 1.0) : UIColor(red: 142 / 255.0, green: 36 / 255.0, blue: 170 / 255.0, alpha: 1.0))
        let r = 16.0 * s
        let torusCenter = CGPoint(x: gateX - gateW * 0.58, y: gateY - gateH * 0.30)
        context.setStrokeColor(torusColor.cgColor)
        context.setLineWidth(6.0 * s)
        context.strokeEllipse(in: CGRect(x: torusCenter.x - r, y: torusCenter.y - r, width: r * 2, height: r * 2))

        if isSuccess {
            context.setStrokeColor(UIColor(red: 0.0, green: 1.0, blue: 102 / 255.0, alpha: 1.0).cgColor)
            context.setLineWidth(4.0 * s)
            context.addPath(frontPath)
            context.strokePath()
        } else if isFailure {
            context.setStrokeColor(UIColor(red: 1.0, green: 23 / 255.0, blue: 68 / 255.0, alpha: 1.0).cgColor)
            context.setLineWidth(4.0 * s)
            context.addPath(frontPath)
            context.strokePath()
        }
    }
}
