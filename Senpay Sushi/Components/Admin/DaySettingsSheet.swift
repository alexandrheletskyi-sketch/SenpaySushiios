import SwiftUI

struct DaySettingsSheet: View {
    let date: Date
    let state: AdminDayState
    let onSave: (SaveDaySettingsInput) async -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var openTime: String
    @State private var closeTime: String
    @State private var isClosed: Bool
    @State private var ordersEnabled: Bool
    @State private var note: String
    @State private var isSaving = false

    init(
        date: Date,
        state: AdminDayState,
        onSave: @escaping (SaveDaySettingsInput) async -> Void
    ) {
        self.date = date
        self.state = state
        self.onSave = onSave

        _openTime = State(initialValue: state.openTime.map { String($0.prefix(5)) } ?? "12:00")
        _closeTime = State(initialValue: state.closeTime.map { String($0.prefix(5)) } ?? "20:00")
        _isClosed = State(initialValue: state.isClosed)
        _ordersEnabled = State(initialValue: state.ordersEnabled)
        _note = State(initialValue: state.note ?? "")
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
            .navigationTitle("Ustawienia dnia")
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
                                SaveDaySettingsInput(
                                    date: date,
                                    openTime: openTime,
                                    closeTime: closeTime,
                                    isClosed: isClosed,
                                    ordersEnabled: ordersEnabled,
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
            Text("Konfiguracja wybranego dnia")
                .font(.custom("Unbounded", size: 16))
                .fontWeight(.bold)

            ToggleRow(title: "Dzień zamknięty", isOn: $isClosed)
            ToggleRow(title: "Przyjmowanie zamówień", isOn: $ordersEnabled)

            if !isClosed {
                VStack(spacing: 12) {
                    textField(title: "Otwarcie", text: $openTime, placeholder: "12:00")
                    textField(title: "Zamknięcie", text: $closeTime, placeholder: "20:30")
                }
            }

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

    private func textField(title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.black)

            TextField(placeholder, text: text)
                .font(.custom("Unbounded", size: 13))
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
