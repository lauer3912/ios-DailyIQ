//
//  PaywallView.swift
//  DailyIQ
//
//  What's included in DailyIQAI. The app is a one-time App Store purchase,
//  so there is nothing to buy or restore here.
//

import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss

    private struct Feature: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let detail: String
        let tint: Color
    }

    private let features: [Feature] = [
        Feature(icon: "calendar.badge.clock", title: "Adaptive daily schedule",
                detail: "Tasks are arranged around your workday, energy and priorities.",
                tint: Color(uiColor: Theme.Colors.dataIndigo)),
        Feature(icon: "timer", title: "Focus sessions",
                detail: "A task-length timer that records the minutes you actually focused.",
                tint: Color(uiColor: Theme.Colors.primary)),
        Feature(icon: "chart.bar.fill", title: "Insights & streaks",
                detail: "Completion rate, focus minutes and a streak that updates as you finish tasks.",
                tint: Color(uiColor: Theme.Colors.dataTeal)),
        Feature(icon: "target", title: "Goals",
                detail: "Track goals and the tasks linked to them.",
                tint: Color(uiColor: Theme.Colors.dataOrange)),
        Feature(icon: "lock.shield.fill", title: "Private by default",
                detail: "Your schedule and focus data stay on your device.",
                tint: Color(uiColor: Theme.Colors.dataPurple)),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    hero
                    priceCard
                    featureList
                    disclaimer
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Color(uiColor: Theme.Colors.bgPrimary))
            .navigationTitle("Included in Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.subheadline.weight(.semibold))
                        .tint(Color(uiColor: Theme.Colors.primary))
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                Spacer()

                Text("ONE-TIME")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            Text("DailyIQAI Pro")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .padding(.top, 4)

            Text("Everything is included. No subscriptions, no credits, no account.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(uiColor: Theme.Colors.primary), Color(uiColor: Theme.Colors.primaryBright)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var priceCard: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("$9.99")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(Color(uiColor: Theme.Colors.textPrimary))

            Text("one-time purchase")
                .font(.footnote)
                .foregroundStyle(Color(uiColor: Theme.Colors.textSecondary))

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            Color(uiColor: Theme.Colors.surface),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(features) { feature in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feature.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(feature.tint)
                        .frame(width: 34, height: 34)
                        .background(feature.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(feature.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(uiColor: Theme.Colors.textPrimary))
                        Text(feature.detail)
                            .font(.footnote)
                            .foregroundStyle(Color(uiColor: Theme.Colors.textSecondary))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            Color(uiColor: Theme.Colors.surface),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var disclaimer: some View {
        Text("Purchases are handled by the App Store. Terms and Privacy Policy apply.")
            .font(.caption2)
            .foregroundStyle(Color(uiColor: Theme.Colors.textTertiary))
            .frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
    }
}

#Preview {
    PaywallView()
}
