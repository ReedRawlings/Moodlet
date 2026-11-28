//
//  CrisisResourcesView.swift
//  Moodlet
//
//  "Get help now": crisis lines and a not-medical-care note.
//

import SwiftUI

struct CrisisResourcesView: View {
    var body: some View {
        List {
            Section {
                Text("If you're thinking about harming yourself, or you feel unsafe right now, please reach out to someone now. You don't have to go through it alone.")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextPrimary)
                    .padding(.vertical, 4)
            }

            Section {
                Text("If you or someone else is in immediate danger, call your local emergency number (911 in the US, 999 in the UK, 112 in the EU).")
                    .font(.subheadline)
                    .foregroundStyle(Color.moodletTextPrimary)
            } header: {
                Text("In an emergency")
            }

            Section {
                Link(destination: AppLinks.call988) {
                    Label("Call 988", systemImage: "phone.fill")
                }
                Link(destination: AppLinks.text988) {
                    Label("Text 988", systemImage: "message.fill")
                }
            } header: {
                Text("United States")
            } footer: {
                Text("The 988 Suicide & Crisis Lifeline is free, confidential and open 24/7.")
            }

            Section {
                Link(destination: AppLinks.findAHelpline) {
                    Label("Find a helpline near you", systemImage: "globe")
                }
            } header: {
                Text("Everywhere else")
            } footer: {
                Text("findahelpline.com lists free, confidential crisis lines by country.")
            }

            Section {
                Text("Moodlet is a self-reflection tool. It isn't a medical device and isn't a substitute for professional care. If your mood has been low for a while, a doctor or therapist can help.")
                    .font(.footnote)
                    .foregroundStyle(Color.moodletTextSecondary)
            }
        }
        .navigationTitle("Get Help Now")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        CrisisResourcesView()
    }
}
