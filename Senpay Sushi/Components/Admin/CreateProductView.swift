import SwiftUI

struct CreateProductView: View {
    @State private var viewModel = CreateProductViewModel()
    @Environment(\.dismiss) private var dismiss

    var onCreated: (() async -> Void)?

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGray6)
                    .ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        header

                        if viewModel.isLoadingCategories {
                            loadingCard
                        } else {
                            formContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 30)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task {
                if viewModel.categories.isEmpty {
                    await viewModel.loadCategories()
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Nowy produkt")
                    .font(.custom("Unbounded", size: 24))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

                Text("Dodaj nowy produkt do menu")
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.gray)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            ProgressView()

            Text("Ładowanie kategorii")
                .font(.custom("Unbounded", size: 11))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var formContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !viewModel.categories.isEmpty {
                card {
                    VStack(alignment: .leading, spacing: 10) {
                        sectionLabel("Kategoria")

                        Picker(
                            "",
                            selection: Binding(
                                get: { viewModel.selectedCategoryID },
                                set: { viewModel.selectedCategoryID = $0 }
                            )
                        ) {
                            Text("Wybierz kategorię")
                                .tag(Optional<String>.none)

                            ForEach(viewModel.categories) { category in
                                Text(category.name)
                                    .tag(Optional(category.id))
                            }
                        }
                        .pickerStyle(.menu)
                        .font(.custom("Unbounded", size: 12))
                        .tint(.black)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 16)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }

            card {
                VStack(spacing: 14) {
                    field("Nazwa produktu", text: $viewModel.title)
                    field("Krótki opis", text: $viewModel.shortDescription)
                    multilineField("Opis", text: $viewModel.description)
                }
            }

            card {
                VStack(spacing: 14) {
                    field("Cena", text: $viewModel.price, keyboard: .decimalPad)
                    field("Stara cena", text: $viewModel.oldPrice, keyboard: .decimalPad)
                    field("Waga (g)", text: $viewModel.weightGrams, keyboard: .numberPad)
                    field("Liczba sztuk", text: $viewModel.piecesCount, keyboard: .numberPad)
                    field("Kolejność sortowania", text: $viewModel.sortOrder, keyboard: .numberPad)
                }
            }

            card {
                VStack(spacing: 14) {
                    toggleRow("Aktywny", isOn: $viewModel.isActive)
                    toggleRow("Dostępny", isOn: $viewModel.inStock)
                    toggleRow("Wyróżniony", isOn: $viewModel.isFeatured)
                }
            }

            if let errorMessage = viewModel.errorMessage {
                messageCard(
                    icon: "exclamationmark.triangle.fill",
                    text: errorMessage,
                    color: .red
                )
            }

            if let successMessage = viewModel.successMessage {
                messageCard(
                    icon: "checkmark.circle.fill",
                    text: successMessage,
                    color: .green
                )
            }

            Button {
                Task {
                    let success = await viewModel.save()
                    if success {
                        await onCreated?()
                        dismiss()
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isSaving {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .semibold))

                        Text("Zapisz produkt")
                            .font(.custom("Unbounded", size: 13))
                            .fontWeight(.medium)
                    }
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color.red)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isSaving)
            .opacity(viewModel.isSaving ? 0.8 : 1)
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.custom("Unbounded", size: 11))
            .foregroundStyle(.gray)
    }

    private func field(_ title: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel(title)

            TextField(title, text: text)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.black)
                .keyboardType(keyboard)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func multilineField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel(title)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.systemGray6))

                if text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(title)
                        .font(.custom("Unbounded", size: 12))
                        .foregroundStyle(.gray.opacity(0.7))
                        .padding(.horizontal, 20)
                        .padding(.top, 18)
                }

                TextEditor(text: text)
                    .font(.custom("Unbounded", size: 12))
                    .foregroundStyle(.black)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(height: 140)
                    .background(Color.clear)
            }
            .frame(height: 140)
        }
    }

    private func toggleRow(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.black)

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(.red)
        }
        .padding(.vertical, 4)
    }

    private func messageCard(icon: String, text: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)

            Text(text)
                .font(.custom("Unbounded", size: 10))
                .foregroundStyle(color)
                .multilineTextAlignment(.leading)

            Spacer()
        }
        .padding(14)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}
