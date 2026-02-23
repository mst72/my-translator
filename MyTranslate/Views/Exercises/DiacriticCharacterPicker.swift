import SwiftUI

/// A horizontal strip of clickable special characters for a given language.
/// Hidden automatically if the language has no special characters.
struct DiacriticCharacterPicker: View {
    let languageCode: String
    let onSelect: (String) -> Void

    private var characters: [String] {
        DiacriticService.characters(for: languageCode)
    }

    var body: some View {
        if !characters.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(characters, id: \.self) { char in
                        Button(char) { onSelect(char) }
                            .buttonStyle(.bordered)
                            .font(.system(.body, design: .monospaced))
                            .frame(minWidth: 28)
                    }
                }
                .padding(.horizontal, 4)
            }
            .frame(height: 36)
        }
    }
}
