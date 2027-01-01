import SwiftUI
import UIKit

struct ContentView: View {
    @State private var pet = Pet.load()
    @State private var watching = false
    @State private var bounce = false
    @State private var effect = ""
    @State private var videoProblem: String?
    @Environment(\.scenePhase) private var scenePhase

    private let clock = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private let monkey: UIImage =
        Data(base64Encoded: monkeyPNG).flatMap { UIImage(data: $0) } ?? UIImage()

    var body: some View {
        ZStack {
            LinearGradient(colors: pet.asleep ? [.black, .indigo] : [.cyan, .green],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                header
                if !watching { stats }
                Spacer(minLength: 0)
                Text(watching ? "📺 I am the video now" : (videoProblem ?? pet.mood))
                    .multilineTextAlignment(.center)
                    .font(.title3.bold())
                    .padding(10)
                    .background(.thinMaterial, in: Capsule())
                monkeyView
                Spacer(minLength: 0)
                buttons
            }
            .padding()
        }
        .onReceive(clock) { _ in tick() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { tick() } else { pet.save() }
        }
    }

    private var header: some View {
        VStack(spacing: 2) {
            Text("Capuchin").font(.largeTitle.bold())
            Text("\(pet.stage) · Level \(pet.level)").font(.headline)
            Text(countdown).font(.subheadline.monospacedDigit())
            if !watching {
                Button("▶️ Play video now") { startVideo() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .foregroundColor(.white)
        .shadow(radius: 3)
    }

    private var countdown: String {
        if watching { return "Video time!" }
        let s = max(0, Int(pet.nextVideo.timeIntervalSinceNow.rounded(.up)))
        return String(format: "Next video in %d:%02d", s / 60, s % 60)
    }

    private var stats: some View {
        VStack(spacing: 6) {
            bar("🍌 Food", pet.food)
            bar("🎾 Fun", pet.fun)
            bar("⚡️ Energy", pet.energy)
            bar("🫧 Clean", pet.clean)
        }
        .padding(10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func bar(_ name: String, _ value: Double) -> some View {
        HStack {
            Text(name).frame(width: 90, alignment: .leading)
            ProgressView(value: value, total: 100)
                .tint(value < 25 ? .red : .purple)
        }
        .font(.subheadline)
    }

    // While the video plays, his whole body is replaced by the flat video.
    private var monkeyView: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                if watching {
                    // TikTok's player is laid out at 325 x 578, then scaled to fit.
                    let scale = min(geo.size.width / 325, geo.size.height / 578)
                    TikTokPlayer(onEnded: stopVideo)
                        .frame(width: 325, height: 578)
                        .scaleEffect(scale)
                        .frame(width: 325 * scale, height: 578 * scale)
                        .transition(.scale(scale: 0.05, anchor: .bottom))
                } else {
                    ZStack {
                        Image(uiImage: monkey)
                            .resizable()
                            .scaledToFit()
                            .onTapGesture { act("❤️") { $0.play() } }
                        Text(effect)
                            .font(.system(size: 60))
                            .position(x: side * 0.80, y: side * 0.18)
                    }
                    .frame(width: side, height: side)
                    .scaleEffect(pet.size * (bounce ? 1.07 : 1.0), anchor: .bottom)
                    .transition(.scale(scale: 0.05, anchor: .bottom))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(minHeight: 220)
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                button("Feed") { act("🍌") { $0.feed() } }
                button("Play") { act("🎾") { $0.play() } }
                button("Wash") { act("🫧") { $0.wash() } }
                button(pet.asleep ? "Wake" : "Sleep") { act("💤") { $0.asleep.toggle() } }
            }
        }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).bold().frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(watching)
    }

    private func act(_ emoji: String, _ change: (inout Pet) -> Void) {
        let before = (pet.xp, pet.asleep)
        change(&pet)
        guard before != (pet.xp, pet.asleep) else { return }
        pet.save()
        effect = emoji
        withAnimation(.spring(response: 0.2, dampingFraction: 0.4)) { bounce = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation { bounce = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { effect = "" }
    }

    private func tick() {
        guard scenePhase == .active else { return }
        pet.update()
        if !watching && Date() >= pet.nextVideo { startVideo() }
        pet.save()
    }

    private func startVideo() {
        pet.asleep = false
        videoProblem = nil
        withAnimation(.easeInOut(duration: 0.5)) { watching = true }
    }

    /// The next 5 minutes start counting when this video is over.
    private func stopVideo(_ problem: String?) {
        guard watching else { return }
        videoProblem = problem
        withAnimation(.easeInOut(duration: 0.5)) { watching = false }
        pet.nextVideo = Date().addingTimeInterval(Pet.videoInterval)
        if problem == nil { pet.fun = min(100, pet.fun + 15) }
        pet.save()
    }
}
