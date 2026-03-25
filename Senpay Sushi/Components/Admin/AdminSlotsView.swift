import SwiftUI

struct AdminSlotsView: View {
    @State private var viewModel = AdminSlotsViewModel()

    @State private var showDaySettings = false
    @State private var selectedSlot: AdminManagedSlot?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color(.systemGray6)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    if viewModel.isLoading && viewModel.slots.isEmpty {
                        loadingState
                    } else if let errorMessage = viewModel.errorMessage, viewModel.slots.isEmpty {
                        errorState(message: errorMessage)
                    } else {
                        content
                    }
                }
            }
            .sheet(isPresented: $showDaySettings) {
                DaySettingsSheet(
                    date: viewModel.selectedDate,
                    state: viewModel.dayState,
                    onSave: { config in
                        await viewModel.saveDaySettings(config)
                    }
                )
            }
            .sheet(item: $selectedSlot) { slot in
                SlotSettingsSheet(
                    date: viewModel.selectedDate,
                    slot: slot,
                    onSave: { config in
                        await viewModel.saveSlotSettings(config)
                    }
                )
            }
            .task {
                await viewModel.load()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Sloty")
                    .font(.custom("Unbounded", size: 28))
                    .fontWeight(.bold)
                    .foregroundStyle(.black)

                Spacer()

                Button {
                    showDaySettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Color.red)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 12) {
                DatePicker(
                    "",
                    selection: Binding(
                        get: { viewModel.selectedDate },
                        set: { newValue in
                            viewModel.selectedDate = newValue
                            Task { await viewModel.load() }
                        }
                    ),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                .labelsHidden()
                .font(.custom("Unbounded", size: 14))

                dayStatusCard
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    private var dayStatusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                statusPill(
                    text: viewModel.dayState.isClosed ? "Zamknięte" : "Otwarte",
                    color: viewModel.dayState.isClosed ? .red : .green
                )

                statusPill(
                    text: viewModel.dayState.ordersEnabled ? "Przyjmowanie włączone" : "Przyjmowanie wstrzymane",
                    color: viewModel.dayState.ordersEnabled ? .green : .orange
                )

                Spacer()
            }

            Text(viewModel.dayHoursDescription)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.gray)
                .multilineTextAlignment(.leading)

            if let note = viewModel.dayState.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(note)
                    .font(.custom("Unbounded", size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var loadingState: some View {
        VStack(spacing: 18) {
            ProgressView()

            Text("Ładowanie slotów")
                .font(.custom("Unbounded", size: 13))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.red)

            Text(message)
                .font(.custom("Unbounded", size: 12))
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.load() }
            } label: {
                Text("Spróbuj ponownie")
                    .font(.custom("Unbounded", size: 13))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }

    private var content: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                if !viewModel.dayState.ordersEnabled || viewModel.dayState.isClosed {
                    warningBanner
                }

                ForEach(viewModel.slots) { slot in
                    slotCard(slot)
                }

                if viewModel.slots.isEmpty {
                    emptyState
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .refreshable {
            await viewModel.load()
        }
    }

    private var warningBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Przyjmowanie zamówień jest obecnie ograniczone")
                .font(.custom("Unbounded", size: 13))
                .fontWeight(.medium)
                .foregroundStyle(.orange)

            Text("Sprawdź ustawienia dnia. Możesz otworzyć dzień lub wznowić przyjmowanie zamówień.")
                .font(.custom("Unbounded", size: 11))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("Brak slotów dla wybranej daty")
                .font(.custom("Unbounded", size: 15))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)

            Text("Sprawdź godziny pracy lub ustawienia wyjątków dla tego dnia")
                .font(.custom("Unbounded", size: 11))
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func slotCard(_ slot: AdminManagedSlot) -> some View {
        Button {
            selectedSlot = slot
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Text(slot.time)
                        .font(.custom("Unbounded", size: 18))
                        .fontWeight(.bold)
                        .foregroundStyle(.black)

                    Spacer()

                    Text("\(slot.currentOrders)/\(slot.maxOrders)")
                        .font(.custom("Unbounded", size: 12))
                        .foregroundStyle(.gray)
                }

                HStack(spacing: 10) {
                    statusPill(
                        text: slot.isEnabled ? "Włączony" : "Wyłączony",
                        color: slot.isEnabled ? .green : .red
                    )

                    statusPill(
                        text: slot.isFull ? "Pełny" : "Dostępny",
                        color: slot.isFull ? .orange : .green
                    )

                    if let forcedPriority = slot.forcedPriority {
                        statusPill(
                            text: "Priorytet \(forcedPriority)",
                            color: .blue
                        )
                    }

                    Spacer()
                }

                if let note = slot.note, !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(note)
                        .font(.custom("Unbounded", size: 10))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    private func statusPill(text: String, color: Color) -> some View {
        Text(text)
            .font(.custom("Unbounded", size: 9))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}
