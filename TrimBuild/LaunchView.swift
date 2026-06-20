//
//  LaunchView.swift
//  TrimBuild
//
//  Thematic splash: a blue trim line runs around the room perimeter while orange
//  45° miter markers flash at the corners. 3 animated layers + designed exit.
//  All loops are stopped on disappear to avoid background animation leaks.
//

import SwiftUI

struct LaunchView: View {
    var onFinish: () -> Void

    // Layer 1 — background
    @State private var bgIn = false
    @State private var glowAngle: Double = 0
    // Layer 2 — trim trace
    @State private var traceProgress: CGFloat = 0
    @State private var cornerPulse: CGFloat = 0
    // Layer 3 — logo / title
    @State private var logoShown = false
    @State private var exiting = false

    // lifecycle
    @State private var isVisible = false
    @State private var elapsed: Double = 0
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            // Layer 1: shifting background
            TB.bgGradient.ignoresSafeArea()
            AngularGradient(gradient: Gradient(colors: [
                TB.orangeGlow.opacity(0.0), TB.orangeGlow.opacity(0.5),
                TB.yellowGlow.opacity(0.3), TB.orangeGlow.opacity(0.0)]),
                center: .center)
                .frame(width: 520, height: 520)
                .blur(radius: 70)
                .rotationEffect(.degrees(glowAngle))
                .opacity(bgIn ? 0.8 : 0)
                .ignoresSafeArea()

            // Layer 2: room perimeter trim run
            PerimeterArt(shape: .lShape, progress: traceProgress, cornerPulse: cornerPulse)
                .frame(width: 280, height: 240)
                .opacity(bgIn ? 1 : 0)
                .scaleEffect(exiting ? 1.4 : 1)
                .offset(y: -30)

            // Layer 3: logo + wordmark
            VStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(TB.primaryGradient)
                        .frame(width: 92, height: 92)
                        .shadow(color: TB.orangeGlow, radius: 18, y: 8)
                    Image(systemName: "ruler.fill")
                        .font(.system(size: 42, weight: .black))
                        .foregroundColor(TB.onPrimary)
                        .rotationEffect(.degrees(-12))
                }
                VStack(spacing: 4) {
                    Text("Trim Build")
                        .font(.system(size: 30, weight: .heavy))
                        .foregroundColor(.white)
                    Text("Trace the room, nail the cuts.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(TB.trimLine)
                }
            }
            .offset(y: 120)
            .scaleEffect(logoShown ? (exiting ? 1.25 : 1) : 0.7)
            .opacity(logoShown ? 1 : 0)
        }
        .opacity(exiting ? 0 : 1)
        .onAppear { start() }
        .onDisappear { stop() }
    }

    private func start() {
        guard !isVisible else { return }
        isVisible = true
        elapsed = 0

        withAnimation(.easeOut(duration: 0.7)) { bgIn = true }
        withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) { glowAngle = 360 }
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: false)) { traceProgress = 1 }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { cornerPulse = 1 }

        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
            elapsed += 0.05
            if elapsed >= 1.4 && !logoShown {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { logoShown = true }
            }
            if elapsed >= 2.6 && !exiting {
                withAnimation(.easeIn(duration: 0.45)) { exiting = true }
                t.invalidate()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { onFinish() }
            }
        }
    }

    private func stop() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // reset every looping flag so nothing animates after the view leaves
        traceProgress = 0
        cornerPulse = 0
        glowAngle = 0
        bgIn = false
        logoShown = false
    }
}
