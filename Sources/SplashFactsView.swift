import SwiftUI

/// Full-screen splash facts shown after profile selection, before the main simulation.
/// Each card is a dramatic, single-fact reveal with a big number + context.
struct SplashFactsView: View {
    @Bindable var vm: SimulationViewModel
    @State private var currentIndex = 0
    @State private var numberVisible = false
    @State private var textVisible = false

    private let facts = splashFacts

    var body: some View {
        ZStack {
            // Background tint
            facts[currentIndex].color.opacity(0.10)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.6), value: currentIndex)

            VStack(spacing: 0) {
                Spacer()

                // Progress dots
                HStack(spacing: 8) {
                    ForEach(0..<facts.count, id: \.self) { i in
                        Capsule()
                            .fill(i == currentIndex ? facts[currentIndex].color : Color.primary.opacity(0.15))
                            .frame(width: i == currentIndex ? 24 : 8, height: 6)
                            .animation(.spring(response: 0.3), value: currentIndex)
                    }
                }
                .padding(.bottom, 32)

                // The big number
                VStack(spacing: 6) {
                    Image(systemName: facts[currentIndex].icon)
                        .font(.system(size: 32))
                        .foregroundStyle(facts[currentIndex].color)
                        .symbolEffect(.bounce, value: currentIndex)
                        .padding(.bottom, 8)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(facts[currentIndex].bigNumber)
                            .font(.system(size: 72, weight: .black, design: .serif))
                            .foregroundStyle(facts[currentIndex].color.gradient)
                            .contentTransition(.numericText())

                        if !facts[currentIndex].unit.isEmpty {
                            Text(facts[currentIndex].unit)
                                .font(.system(size: 22, weight: .semibold, design: .serif))
                                .foregroundStyle(facts[currentIndex].color.opacity(0.7))
                        }
                    }
                    .opacity(numberVisible ? 1 : 0)
                    .offset(y: numberVisible ? 0 : 20)
                }
                .padding(.bottom, 20)

                // Headline + subtext
                VStack(spacing: 12) {
                    Text(facts[currentIndex].headline)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)

                    Text(facts[currentIndex].subtext)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 8)
                }
                .opacity(textVisible ? 1 : 0)
                .offset(y: textVisible ? 0 : 16)

                Spacer()
                Spacer()

                // Bottom action
                if currentIndex < facts.count - 1 {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        advance()
                    } label: {
                        Text("Next")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(facts[currentIndex].color)
                    .glassEffect()
                } else {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.smooth(duration: 0.5)) {
                            vm.showSplashFacts = false
                        }
                    } label: {
                        Text("See Your Exposure →")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .glassEffect()
                }

                // Skip button
                if currentIndex < facts.count - 1 {
                    Button {
                        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                        withAnimation(.smooth(duration: 0.5)) {
                            vm.showSplashFacts = false
                        }
                    } label: {
                        Text("Skip")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)
                }

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 32)
        }
        .onAppear { animateIn() }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if value.translation.width < -30, currentIndex < facts.count - 1 {
                        advance()
                    } else if value.translation.width > 30, currentIndex > 0 {
                        goBack()
                    }
                }
        )
    }

    private func advance() {
        withAnimation(.easeOut(duration: 0.2)) {
            numberVisible = false
            textVisible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            currentIndex += 1
            animateIn()
        }
    }

    private func goBack() {
        withAnimation(.easeOut(duration: 0.2)) {
            numberVisible = false
            textVisible = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            currentIndex -= 1
            animateIn()
        }
    }

    private func animateIn() {
        numberVisible = false
        textVisible = false
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) {
            numberVisible = true
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.35)) {
            textVisible = true
        }
    }
}
