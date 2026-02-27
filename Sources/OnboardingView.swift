import SwiftUI

struct OnboardingView: View {
    @Bindable var vm: SimulationViewModel
    @State private var phase = 0
    @State private var selectedProfile: UserProfile?
    @State private var factIndex = 0
    @State private var numberVisible = false
    @State private var barsVisible = false
    @State private var taglineVisible = false
    @FocusState private var nameFieldFocused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Spacer(minLength: 50)

                // Phase 0: Shock value — Delhi vs the world
                hookSection
                    .padding(.bottom, 36)

                // Scrolling facts strip
                if phase >= 1 {
                    factsStrip
                        .padding(.bottom, 28)
                        .transition(.opacity.combined(with: .offset(y: 16)))
                }

                // Phase 1: Profile cards
                if phase >= 1 {
                    profileSection
                        .padding(.bottom, 24)
                        .transition(.opacity.combined(with: .offset(y: 16)))
                }

                // Context message
                if phase >= 1, let p = selectedProfile {
                    contextBubble(for: p)
                        .padding(.bottom, 24)
                        .transition(.opacity.combined(with: .offset(y: 12)))
                }

                Spacer(minLength: 130)
            }
            .padding(.horizontal, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            bottomAction
                .padding(.horizontal, 24)
                .padding(.bottom, 34)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.15)) {
                numberVisible = true
            }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.5)) {
                barsVisible = true
            }
            withAnimation(.easeOut(duration: 0.5).delay(0.9)) {
                taglineVisible = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                withAnimation(.easeOut(duration: 0.5)) { phase = 1 }
            }
        }
    }

    // MARK: - The Hook

    private var hookSection: some View {
        VStack(spacing: 20) {
            // Big scary number
            VStack(spacing: 6) {
                Text("250")
                    .font(.system(size: 80, weight: .black, design: .rounded))
                    .foregroundStyle(.red.gradient)

                Text("µg/m³ PM2.5")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text("Average winter day in Delhi")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .opacity(numberVisible ? 1 : 0)
            .offset(y: numberVisible ? 0 : 18)

            // vs WHO — city comparison bars
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 14) {
                    // Delhi (main bar)
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(.red.gradient)
                            .frame(width: 36, height: barsVisible ? 140 : 0)
                        Text("Delhi")
                            .font(.system(size: 10, weight: .bold))
                        Text("250")
                            .font(.system(size: 11, weight: .black, design: .rounded).monospacedDigit())
                            .foregroundStyle(.red)
                    }

                    ForEach(Array(cityComparisons.dropFirst().enumerated()), id: \.element.id) { index, city in
                        let h = max(8, 140 * (city.avgPM25 / 250))
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(city.avgPM25.aqiColor.gradient.opacity(0.7))
                                .frame(height: barsVisible ? h : 0)
                            Text(city.flag)
                                .font(.system(size: 13))
                            Text("\(Int(city.avgPM25))")
                                .font(.system(size: 9, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .opacity(barsVisible ? 1 : 0)
                    }

                    // WHO safe
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(.green.gradient)
                            .frame(height: barsVisible ? max(6, 140 * (15.0 / 250.0)) : 0)
                        Text("WHO")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.green)
                        Text("15")
                            .font(.system(size: 9, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.green)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(barsVisible ? 1 : 0)
                }
                .frame(height: 200)
                .padding(.horizontal, 4)
            }

            Text("Delhi's air is **16× above** the WHO safe limit")
                .font(.system(size: 15, weight: .regular, design: .serif))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .opacity(taglineVisible ? 1 : 0)
                .offset(y: taglineVisible ? 0 : 8)
        }
    }

    // MARK: - Facts strip

    private var factsStrip: some View {
        VStack(spacing: 10) {
            let fact = delhiFacts[factIndex % delhiFacts.count]

            HStack(spacing: 12) {
                Image(systemName: fact.icon)
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 3) {
                    Text(fact.text)
                        .font(.caption)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("— \(fact.source)")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 14))
            .contentTransition(.opacity)
            .id(factIndex)

            Button {
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                withAnimation(.easeInOut(duration: 0.3)) {
                    factIndex = (factIndex + 1) % delhiFacts.count
                }
            } label: {
                Label("Another fact", systemImage: "arrow.clockwise")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.orange)
            }
        }
    }

    // MARK: - Profile (liquid glass buttons)

    private var profileSection: some View {
        VStack(spacing: 14) {
            Text("I am a...")
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(.secondary)

            Text("This adjusts how your body responds to pollution")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(UserProfile.allCases) { prof in
                    profileTile(prof)
                }
            }
        }
    }

    private func profileTile(_ prof: UserProfile) -> some View {
        let selected = selectedProfile == prof
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.easeInOut(duration: 0.25)) {
                selectedProfile = prof
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: prof.icon)
                    .font(.title2)
                    .foregroundStyle(selected ? .orange : .primary)
                Text(prof.displayName)
                    .font(.subheadline.weight(.semibold))
                Text(prof.description)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .glassEffect(.regular, in: .rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(selected ? Color.orange : Color.clear, lineWidth: selected ? 2.5 : 0)
            )
            .scaleEffect(selected ? 1.03 : 1.0)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Context

    private func contextBubble(for prof: UserProfile) -> some View {
        let msg: String = switch prof {
        case .adult: "As a healthy adult you breathe ~10,000 liters of air daily. In Delhi, that means inhaling millions of tiny particles."
        case .child: "Children breathe 30% faster per kilogram. Their developing lungs absorb far more pollution than an adult's."
        case .elderly: "Reduced lung clearance means particles stay longer. Sensitivity is 1.4× that of a young adult."
        case .asthma: "Your airways react 1.8× more to PM2.5 than a healthy adult. Every outdoor minute matters more."
        }

        return Text(msg)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(14)
            .glassEffect(.regular, in: .rect(cornerRadius: 12))
    }

    // MARK: - Bottom

    private var bottomAction: some View {
        Group {
            if selectedProfile != nil {
                Button {
                    if let p = selectedProfile {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.smooth(duration: 0.5)) { vm.selectProfile(p) }
                    }
                } label: {
                    Text("See what you're breathing →")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .glassEffect()
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4), value: selectedProfile != nil)
    }
}
