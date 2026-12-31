import SwiftUI
import SwiftData
import UIKit

struct HistoryView: View {
    @Query({
        var descriptor = FetchDescriptor<HistoryEntry>()
        descriptor.fetchLimit = 1
        return descriptor
    }()) private var entries: [HistoryEntry]
    @Environment(\.modelContext) private var context
    @State private var onlyFavorites = false
    @State private var confirmClear = false
    @State private var showError = false

    let numberStyle: NumberStyle
    let decimals: Int
    let grouping: Bool
    let recordingEnabled: Bool
    let storageAvailable: Bool
    let onRestore: (CalculationSnapshot) -> Void

    private var emptyMessage: String {
        if !storageAvailable { return "Puedes seguir calculando sin guardar." }
        if onlyFavorites { return "Toca la estrella de un cálculo para añadirlo aquí." }
        return recordingEnabled ? "Copia o guarda un resultado para verlo aquí." : "Activa el historial en Ajustes para guardar cálculos."
    }

    var body: some View {
        NavigationStack {
            List {
                if !storageAvailable {
                    Text("El almacenamiento local no está disponible. La calculadora sigue funcionando.")
                        .foregroundStyle(.primary)
                } else if !recordingEnabled {
                    Text("El registro de nuevos cálculos está desactivado.")
                        .foregroundStyle(.primary)
                }
                Picker("Filtrar", selection: $onlyFavorites) {
                    Text("Todos").tag(false)
                    Text("Favoritos").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)

                HistoryRows(favorites: onlyFavorites, message: emptyMessage) { entry in
                    historyRow(entry)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { delete(entry) } label: { Label("Eliminar", systemImage: "trash") }
                        }
                }
            }
            .navigationTitle("Historial")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) { confirmClear = true } label: { Image(systemName: "trash") }
                        .accessibilityLabel("Limpiar historial")
                        .accessibilityIdentifier("clearHistory")
                        .disabled(entries.isEmpty)
                }
            }
            .confirmationDialog("¿Eliminar todo el historial?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Eliminar todos", role: .destructive) { perform { try HistoryStore.clear(context: context) } }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("También se eliminarán los favoritos de forma permanente.") }
            .alert("No se pudo cambiar el historial", isPresented: $showError) {
                Button("Aceptar", role: .cancel) {}
            }
        }
    }

    @ViewBuilder private func historyRow(_ entry: HistoryEntry) -> some View {
        if let snapshot = entry.snapshot {
            let value = formatted(snapshot)
            let full = DecimalDisplay.full(snapshot.result.value, unit: snapshot.result.unit,
                                           style: numberStyle, grouped: grouping)
            HStack(alignment: .center) {
                Button { onRestore(snapshot) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(snapshot.mode.title).font(.subheadline).foregroundStyle(.primary)
                        Text((value != full || snapshot.result.isApproximate ? "≈ " : "") + value)
                            .font(.headline.monospacedDigit())
                        Text(snapshot.summary(style: numberStyle, grouped: grouping)).font(.subheadline)
                        Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Recupera este cálculo")
                .accessibilityIdentifier("historyRecord")
                Button { perform { try HistoryStore.toggleFavorite(entry, context: context) } } label: {
                    Image(systemName: entry.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(entry.isFavorite ? AppPalette.accent : Color.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        // Give the complete accessible touch target a hit area,
                        // not just the thin strokes of the unfilled star.
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(entry.isFavorite ? "Quitar de favoritos" : "Marcar favorito")
                .accessibilityIdentifier("favoriteRecord")
            }
            .contextMenu {
                Button { onRestore(snapshot) } label: { Label("Recuperar", systemImage: "arrow.uturn.backward") }
                Button { LocalClipboard.copy(value) } label: {
                    Label("Copiar resultado", systemImage: "doc.on.doc")
                }
                if full != value {
                    Button("Copiar con más decimales") { LocalClipboard.copy(full) }
                }
                Button(role: .destructive) { delete(entry) } label: { Label("Eliminar", systemImage: "trash") }
            }
        } else {
            Label("Registro no disponible", systemImage: "exclamationmark.triangle")
        }
    }

    private func formatted(_ snapshot: CalculationSnapshot) -> String {
        DecimalDisplay.result(snapshot.result.value, unit: snapshot.result.unit,
                              style: numberStyle, decimals: decimals, grouped: grouping)
    }

    private func delete(_ entry: HistoryEntry) {
        perform { try HistoryStore.delete(entry, context: context) }
    }

    private func perform(_ operation: () throws -> Void) {
        do { try operation() } catch { showError = true }
    }
}

private struct HistoryRows<Row: View>: View {
    @Query private var entries: [HistoryEntry]
    let favorites: Bool
    let message: String
    let row: (HistoryEntry) -> Row

    init(favorites: Bool, message: String, @ViewBuilder row: @escaping (HistoryEntry) -> Row) {
        self.favorites = favorites
        self.message = message
        self.row = row
        let filter: Predicate<HistoryEntry>? = favorites ? #Predicate<HistoryEntry> { $0.isFavorite } : nil
        _entries = Query(filter: filter, sort: \HistoryEntry.createdAt, order: .reverse)
    }

    var body: some View {
        if entries.isEmpty {
            ContentUnavailableView(favorites ? "Sin favoritos" : "Sin cálculos guardados",
                                   systemImage: "clock", description: Text(message))
                .listRowBackground(Color.clear)
        }
        ForEach(entries, content: row)
    }
}
