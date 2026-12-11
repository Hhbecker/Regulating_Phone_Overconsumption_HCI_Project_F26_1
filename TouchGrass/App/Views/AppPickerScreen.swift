//  AppPickerScreen.swift — the app picker in its own sheet with a title and Done button.

import SwiftUI
import FamilyControls

struct AppPickerScreen: View {
    @Binding var selection: FamilyActivitySelection
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle("Choose apps")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
        // Websites are ignored: drop them however the sheet is closed.
        .onDisappear(perform: removeWebsites)
    }

    private func removeWebsites() {
        if !selection.webDomainTokens.isEmpty {
            selection.webDomainTokens = []
        }
    }
}
