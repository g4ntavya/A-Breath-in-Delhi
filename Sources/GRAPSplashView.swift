import SwiftUI

/// Full-screen splash walkthrough of GRAP stages I–IV.
/// Swipeable cards with dramatic reveals, matching the SplashFactsView style.
struct GRAPSplashView: View {
    @Bindable var vm: SimulationViewModel
    @State private var currentIndex = 0
    @State private var headerVisible = false
    @State private var measuresVisible = false

    private let stages = grapStages

    var body: some View {
        ZStack {
            // Background tint
            stages[currentIndex].color.opacity(0.10)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: currentIndex)

            VStack(spacing: 0) {

                // Close button
                HStack {
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        vm.showGRAPSplash = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Spacer()

                // Progress dots
                HStack(spacing: 8) {
                    ForEach(0..<stages.count, id: \.self) { i in
                        Capsule()
                            .fill(i == currentIndex ? stages[currentIndex].color : Color.primary.opacity(0.15))
                            .frame(width: i == currentIndex ? 24 : 8, height: 6)
                            .animation(.spring(response: 0.3), value: currentIndex)
                    }
                }
                .padding(.bottom, 24)

                // Stage header
                VStack(spacing: 8) {
                    Image(systemName: stages[currentIndex].icon)
                        .font(.system(size: 36))
                        .foregroundStyle(stages[currentIndex].color)
                        .symbolEffect(.bounce, value: currentIndex)

                    Text(stages[currentIndex].stage)
                        .font(.system(size: 52, weight: .black, design: .serif))
                        .foregroundStyle(stages[currentIndex].color.gradient)

                    Text(stages[currentIndex].aqiRange)
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundStyle(stages[currentIndex].color.opacity(0.8))

                    Text(stages[currentIndex].severity)
                        .font(.system(size: 13, weight: .bold))
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(.secondary)
                }
                .opacity(headerVisible ? 1 : 0)
                .offset(y: headerVisible ? 0 : 20)
                .padding(.bottom, 24)

                // Measures list
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(stages[currentIndex].measures.enumerated()), id: \.offset) { idx, measure in
                        HStack(alignment: .top, spacing: 10) {
                            Text("•")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(stages[currentIndex].color)
                            Text(measure)
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .opacity(measuresVisible ? 1 : 0)
                .offset(y: measuresVisible ? 0 : 12)

                // Real-world note
                Text(stages[currentIndex].realWorldNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 16)
                    .padding(.horizontal, 4)
                    .opacity(measuresVisible ? 1 : 0)

                Spacer()
                Spacer()

                // Bottom action
                if currentIndex < stages.count - 1 {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        advance()
                    } label: {
                        Text("Next Stage →")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(stages[currentIndex].color)
                    .glassEffect()
                } else {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        vm.showGRAPSplash = false
                    } label: {
                        Text("Back to Your Exposure →")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .glassEffect()
                }

                if currentIndex < stages.count - 1 {
                    Button {
                        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        vm.showGRAPSplash = false
                    } label: {
                        Text("Skip")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 10)
                }

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 28)
        }
        .onAppear { animateIn() }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if value.translation.width < -30, currentIndex < stages.count - 1 {
                        advance()
                    } else if value.translation.width > 30, currentIndex > 0 {
                        goBack()
                    }
                }
        )
    }

    private func advance() {
        withAnimation(.easeOut(duration: 0.2)) {
            headerVisible = false
            measuresVisible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            currentIndex += 1
            animateIn()
        }
    }

    private func goBack() {
        withAnimation(.easeOut(duration: 0.2)) {
            headerVisible = false
            measuresVisible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            currentIndex -= 1
            animateIn()
        }
    }

    private func animateIn() {
        headerVisible = false
        measuresVisible = false
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
            headerVisible = true
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.4)) {
            measuresVisible = true
        }
    }
}
