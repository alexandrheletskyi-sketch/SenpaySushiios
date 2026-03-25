import SwiftUI

struct SlotSettingsSheet: View {
    let date: Date
    let slot: AdminManagedSlot
    let onSave: (SaveSlotSettingsInput) async -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var isEnabled: Bool
    @State private var maxOrdersText: String
    @State private var forcedPriorityText: String
    @State private var note: String
    @State private var isSaving = false

    init(
        date: Date,
        slot: AdminManagedSlot,
        onSave: @escaping (SaveSlotSettingsInput) async -> Void
    ) {
        self.date = date
        self.slot = slot
        self.onSave = onSave

        _isEnabled = State(initialValue: slot.isEnabled)
        _maxOrdersText = State(initialValue: String(slot.maxOrders))
        _forcedPriorityText = State(initialValue: slot.forcedPriority.map(String.init) ?? "")
        _note = State(initialValue: slot.note ?? "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    editorCard
                }
                .padding(20)
            }
            .background(Color(.systemGray6).ignoresSafeArea())
            .navigationTitle(slot.time)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Anuluj") {
                        dismiss()
                    }
                    .font(.custom("Unbounded", size: 12))
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            isSaving = true
                            await onSave(
                                SaveSlotSettingsInput(
                                    date: date,
                                    time: slot.time,
                                    isEnabled: isEnabled,
                                    maxOrders: Int(maxOrdersText),
                                    forcedPriority: forcedPriorityText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : Int(forcedPriorityText),
                                    note: note
                                )
                            )
                            isSaving = false
                            dismiss()
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Zapisz")
                                .font(.custom("Unbounded", size: 12))
                        }
                    }
                }
            }
        }
    }

    private var editorCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Ustawienia slotu")
                .font(.custom("Unbounded", size: 16))
                .fontWeight(.bold)

            HStack {
                Text("Aktualne zamówienia: \(slot.currentOrders)")
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.gray)

                Spacer()
            }

            ToggleRow(title: "Slot aktywny", isOn: $isEnabled)

            field(title: "Max zamówień", text: $maxOrdersText, placeholder: "5", keyboard: .numberPad)

            field(title: "Priorytet", text: $forcedPriorityText, placeholder: "1", keyboard: .numberPad)

            VStack(alignment: .leading, spacing: 8) {
                Text("Notatka")
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.black)

                TextEditor(text: $note)
                    .font(.custom("Unbounded", size: 13))
                    .frame(height: 120)
                    .padding(10)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color(.systemGray4), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .scrollContentBackground(.hidden)
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func field(
        title: String,
        text: Binding<String>,
        placeholder: String,
        keyboard: UIKeyboardType
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.black)

            TextField(placeholder, text: text)
                .font(.custom("Unbounded", size: 13))
                .keyboardType(keyboard)
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }
}

private struct ToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.black)

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
    }
}
