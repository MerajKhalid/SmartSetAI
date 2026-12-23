#!/bin/bash
# Draws the app icons from the same Beebo as the coach screen.
# Usage: scripts/make-app-icon.sh
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
cat >"$work/main.swift" <<'SWIFT'
import AppKit
import SwiftUI

struct Icon: View {
    let background: Color
    let rings: Color
    var width = 960.0

    var body: some View {
        ZStack {
            background
            PlateRings(center: UnitPoint(x: 0.5, y: 0.52), spacing: 120, color: rings)
            BeeboFigure(pose: .lifting).frame(width: width).offset(y: 6)
        }
        .frame(width: 1024, height: 1024)
    }
}

@MainActor func save(_ icon: some View, to path: String) throws {
    let renderer = ImageRenderer(content: icon)
    renderer.isOpaque = true
    let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
    try data.write(to: URL(fileURLWithPath: path))
}

let teal = Color(red: 0, green: 0x6B / 255.0, blue: 0x80 / 255.0)
let night = Color(red: 0x0B / 255.0, green: 0x1D / 255.0, blue: 0x22 / 255.0)
let phone = "SmartSetAI/Assets.xcassets/AppIcon.appiconset/"
let light = Icon(background: teal, rings: .white.opacity(0.1))
try save(light, to: phone + "AppIcon.png")
// Smaller, as the watch cuts it to a circle.
let round = Icon(background: teal, rings: .white.opacity(0.1), width: 800)
try save(round, to: "SmartSetAIWatch/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
try save(Icon(background: night, rings: .white.opacity(0.06)), to: phone + "AppIcon-Dark.png")
// The system adds the color to this one.
try save(Icon(background: .black, rings: .white.opacity(0.06)).grayscale(1), to: phone + "AppIcon-Tinted.png")
SWIFT
swiftc -swift-version 6 -default-isolation MainActor -o "$work/icon" "$work/main.swift" Shared/DesignSystem/PlateRings.swift \
    SmartSetAI/Features/Beebo/{BeeboMood,BeeboPose,BeeboFigure}.swift
"$work/icon"
echo "Saved the icons."
