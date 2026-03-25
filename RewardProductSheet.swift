import SwiftUI

struct RewardProductSheet: View {
    let product: AdminProductRow
    let onSaved: () async -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var isReward: Bool
    @State private var rewardPoints: String
    @State private var rewardIsActive: Bool
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(
        product: AdminProductRow,
        onSaved: @escaping () async -> Void
    ) {
        self.product = product
        self.onSaved = onSaved
        _isReward = State(initialValue: product.isReward)
        _rewardPoints = State(initialValue: product.rewardPoints.map(String.init) ?? "")
        _rewardIsActive = State(initialValue: product.rewardIsActive)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(product.title)
                            .font(.custom("Unbounded", size: 15))
                            .foregroundStyle(.black)

                        Text(String(format: "%.2f zł", product.price))
                            .font(.custom("Unbounded", size: 12))
                            .foregroundStyle(.gray)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Produkt")
                }

                Section {
                    Toggle("Доступний за бали", isOn: $isReward)

                    if isReward {
                        TextField("Кількість балів", text: $rewardPoints)
                            .keyboardType(.numberPad)

                        Toggle("Показувати в каталозі нагород", isOn: $rewardIsActive)
                    }
                } header: {
                    Text("Nagroda")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Nagroda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Zapisywanie..." : "Zapisz") {
                        Task {
                            await save()
                        }
                    }
                    .disabled(isSaving)
                }
            }
        }
    }

    private func save() async {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        do {
            if isReward {
                guard let points = Int(rewardPoints.trimmingCharacters(in: .whitespacesAndNewlines)),
                      points > 0 else {
                    errorMessage = "Введи коректну кількість балів"
                    return
                }

                try await AdminProductsViewModel.updateReward(
                    productId: product.id,
                    isReward: true,
                    rewardPoints: points,
                    rewardIsActive: rewardIsActive
                )
            } else {
                try await AdminProductsViewModel.updateReward(
                    productId: product.id,
                    isReward: false,
                    rewardPoints: nil,
                    rewardIsActive: false
                )
            }

            await onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
