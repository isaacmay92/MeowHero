import SwiftUI
import SpriteKit

@main
struct MeowHeroApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @StateObject private var game = GameEngine()
    @State private var stage = StageScene(size: CGSize(width: 844, height: 390))

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Back layer: the animated stage, on its own SpriteKit view at 30 fps.
                SpriteView(scene: stage, preferredFramesPerSecond: 30)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // Front layer: notes and keyboard, upper right, see-through.
                VStack {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 12) {
                            scoreBoard
                            if game.running && game.backingOn { muteButton }
                        }
                        Spacer()
                        NotePanel(game: game)
                            .frame(width: geo.size.width * 0.56, height: geo.size.height * 0.68)
                    }
                    Spacer()
                }
                .padding(8)

                if !game.running { menu }
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .onAppear {
            stage.scaleMode = .resizeFill
            stage.game = game
            game.onHit = { [stage] in stage.cheer() }
            game.onMiss = { [stage] in stage.wince() }
        }
    }

    private var scoreBoard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Score \(game.score)").font(.title2.bold())
            Text("Streak \(game.streak)")
            Text("Hit \(game.hits) / \(game.judged)")
            if game.running {
                Button("Stop") { game.stop() }.buttonStyle(.bordered)
            }
        }
        .padding(10)
        .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
    }

    // Under the score, half transparent so the stage shows through.
    private var muteButton: some View {
        Button { game.muted.toggle() } label: {
            Image(systemName: game.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .font(.title)
                .foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(Color.black, in: Circle())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(0.5)
        .accessibilityLabel(game.muted ? "Unmute backing track" : "Mute backing track")
    }

    private var menu: some View {
        VStack(spacing: 8) {
            Text("Meow Meow Sad").font(.largeTitle.bold())
            if game.micDenied {
                Text("Microphone is off. Turn it on in Settings > Meow Hero.")
                    .foregroundColor(.orange)
            }
            Picker("Speed", selection: $game.speed) {
                Text("50%").tag(0.5)
                Text("75%").tag(0.75)
                Text("Full").tag(1.0)
            }
            .pickerStyle(.segmented)
            .frame(width: 260)
            Toggle("Backing track", isOn: $game.backingOn)
                .frame(width: 260)
            if game.backingOn {
                Text("Wear headphones, or the mic will score the backing track.")
                    .font(.footnote)
                    .foregroundColor(.orange)
            }
            HStack {
                Text("Mic sensitivity")
                Slider(value: $game.sensitivity, in: 0...1).frame(width: 180)
            }
            Button("Play") { game.start() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .padding(16)
        .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 18))
    }
}
