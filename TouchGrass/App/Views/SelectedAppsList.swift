//  SelectedAppsList.swift — shows the apps and categories chosen in a rule.

import SwiftUI
import FamilyControls

struct SelectedAppsList: View {
    let selection: FamilyActivitySelection
    private let limit = 5

    var body: some View {
        let apps = Array(selection.applicationTokens)
        VStack(alignment: .leading, spacing: 8) {
            ForEach(apps.prefix(limit), id: \.self) { token in
                Label(token)
            }
            ForEach(Array(selection.categoryTokens), id: \.self) { token in
                Label(token)
            }
            if apps.count > limit {
                Text("+ \(apps.count - limit) more apps")
                    .font(.footnote)
                    .foregroundStyle(Color.tgMuted)
            }
        }
    }
}
