//
//  OnboardingView.swift
//  Bulk_Alarms
//
//  Created by Sam Wilk on 6/29/26.
//

import SwiftUI

struct OnboardingView: View {

    let onFinish: () -> Void

    @State private var selectedPage = 0

    private let pages = [
        OnboardingPage(
            icon: "calendar",
            title: "Choose Your Dates",
            message: "Select every shift date you want alarms for."
        ),
        OnboardingPage(
            icon: "clock",
            title: "Add Alarm Times",
            message: "Create one or more alarm times for those dates."
        ),
        OnboardingPage(
            icon: "alarm",
            title: "Create Alarms",
            message: "Nurse Alarms combines your selected dates and times into scheduled alarms."
        ),
        OnboardingPage(
            icon: "speaker.wave.2.fill",
            title: "Keep Sound On",
            message: "Before bed, make sure your phone is not silenced so alarms can be heard."
        )
    ]

    private var isLastPage: Bool {
        selectedPage == pages.count - 1
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $selectedPage) {
                    ForEach(pages.indices, id: \.self) { index in
                        OnboardingPageView(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    primaryButtonTapped()
                } label: {
                    Text(isLastPage ? "Get Started" : "Next")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationTitle("Nurse Alarms")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip") {
                        onFinish()
                    }
                }
            }
        }
    }

    private func primaryButtonTapped() {
        if isLastPage {
            onFinish()
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPage += 1
            }
        }
    }
}

private struct OnboardingPageView: View {

    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            Image(systemName: page.icon)
                .font(.system(size: 58, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 8))

            VStack(spacing: 10) {
                Text(page.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(page.message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }

            Spacer()
            Spacer(minLength: 40)
        }
        .padding()
    }
}

private struct OnboardingPage {
    let icon: String
    let title: String
    let message: String
}

#Preview {
    OnboardingView { }
}
