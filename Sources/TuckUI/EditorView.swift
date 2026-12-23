import SwiftUI
import TuckCore

struct EditorView: View {
    @ObservedObject var model: EditorModel
    let save: () -> Void
    let cancel: () -> Void
    let delete: () -> Void
    @FocusState private var focus: Field?
    private enum Field { case secret, name }
    private var startsInText: Bool { model.text.isEmpty && !model.isSealed }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(model.heading, systemImage: model.type.symbol).font(.system(size: 13, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            content
            VStack(alignment: .leading, spacing: 5) {
                Text("Name")
                TextField("Name", text: $model.name, prompt: Text("Something you’d search for"))
                    .textFieldStyle(.roundedBorder).autocorrectionDisabled().focused($focus, equals: .name)
                if let error = model.error {
                    Text(error).font(.small).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This is a password")
                    Text(
                        model.password.isOn
                            ? (model.password.auto ? "Turned on because of the name. " : "")
                                + "Shown as dots in your list. Kept in Keychain on this Mac only, and never synced."
                            : "Turn on to hide it here and in your list."
                    )
                    .font(.small).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Switch(label: "This is a password", isOn: model.password.isOn) { model.flipPassword() }
            }
            HStack(spacing: 8) {
                if model.editing != nil { Button("Delete", role: .destructive, action: delete) }
                Spacer()
                Button("Cancel", action: cancel)
                Button("Save", action: save).buttonStyle(.borderedProminent)
            }
            .padding(.top, 2)
        }
        .font(.main).padding(18).frame(width: 380, alignment: .leading).card()
        .onAppear { if !startsInText { focus = .name } }
    }

    private var content: some View {
        let box = RoundedRectangle(cornerRadius: 6)
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("What to paste")
                Spacer()
                if model.password.isOn {
                    Button(model.isShown ? "Hide" : "Show") { model.toggleShown() }.controlSize(.small)
                }
            }
            .frame(height: 20)
            Group {
                if model.password.isOn, !model.isShown {
                    SecureField(
                        "What to paste", text: $model.text,
                        prompt: Text(model.isSealed ? Display.dots : "Paste or type it here")
                    )
                    .textFieldStyle(.plain).focused($focus, equals: .secret).padding(.horizontal, 8).padding(
                        .vertical, 7)
                } else {
                    PlainTextEditor(
                        text: $model.text, takesFocus: startsInText, onTab: { focus = .name },
                        onBackTab: { focus = .name }
                    )
                    .overlay(alignment: .topLeading) {
                        if model.text.isEmpty {
                            Text("Paste or type it here").foregroundStyle(.tertiary).padding(.horizontal, 8).padding(
                                .vertical, 7
                            )
                            .allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 64, maxHeight: 64, alignment: .topLeading)
            .background(Color.field, in: box).overlay { box.strokeBorder(Color.line).allowsHitTesting(false) }
        }
    }
}
