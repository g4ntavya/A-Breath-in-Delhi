import SwiftUI

@main
struct DelhiAirApp: App {
    @State private var vm = SimulationViewModel()
    @State private var showLaunchSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Dynamic gradient background — shifts color based on AQI severity
                LinearGradient(
                    colors: showLaunchSplash
                        ? [Color(red: 0.15, green: 0.05, blue: 0.08), Color(red: 0.08, green: 0.03, blue: 0.05)]
                        : vm.showOnboarding || vm.showSplashFacts
                            ? [.red.opacity(0.15), .orange.opacity(0.05), .clear]
                            : vm.severity.gradientColors,
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.0), value: vm.severity.level)
                .animation(.easeInOut(duration: 0.8), value: showLaunchSplash)

                if showLaunchSplash {
                    LaunchSplashView()
                        .transition(.opacity)
                } else {
                    Group {
                        if vm.showOnboarding {
                            OnboardingView(vm: vm)
                                .transition(.blurReplace)
                        } else if vm.showSplashFacts {
                            SplashFactsView(vm: vm)
                                .transition(.blurReplace)
                        } else {
                            MainSimulationView(vm: vm)
                                .transition(.blurReplace)
                        }
                    }
                    .animation(.smooth(duration: 0.6), value: vm.showOnboarding)
                    .animation(.smooth(duration: 0.6), value: vm.showSplashFacts)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                    withAnimation(.easeInOut(duration: 0.6)) {
                        showLaunchSplash = false
                    }
                }
            }
        }
    }
}

// MARK: - Launch Splash

struct LaunchSplashView: View {
    @State private var titleVisible = false
    @State private var subtitleVisible = false
    @State private var particlePhase: Double = 0

    var body: some View {
        ZStack {
            // Subtle floating particle dots
            Canvas { context, size in
                let w = size.width, h = size.height
                for i in 0..<18 {
                    let seed = Double(i)
                    let x = (sin(seed * 1.3 + particlePhase * 0.7) * 0.4 + 0.5) * w
                    let y = (cos(seed * 0.9 + particlePhase * 0.5) * 0.4 + 0.5) * h
                    let r = 1.5 + sin(seed * 2.1 + particlePhase) * 0.8
                    let opacity = 0.08 + sin(seed * 1.7 + particlePhase * 0.6) * 0.05
                    context.fill(
                        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                        with: .color(.white.opacity(opacity))
                    )
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 16) {
                Spacer()

                VStack(spacing: 8) {
                    Text("A Breath")
                        .font(.system(size: 42, weight: .bold, design: .serif))
                        .foregroundStyle(.white)

                    Text("in Delhi")
                        .font(.system(size: 42, weight: .light, design: .serif))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .opacity(titleVisible ? 1 : 0)
                .offset(y: titleVisible ? 0 : 12)

                Text("personal exposure simulator")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .tracking(3)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.35))
                    .opacity(subtitleVisible ? 1 : 0)

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                particlePhase = .pi * 2
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
                titleVisible = true
            }
            withAnimation(.easeOut(duration: 0.6).delay(0.8)) {
                subtitleVisible = true
            }
        }
    }
}
