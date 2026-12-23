import SwiftUI
import SwiftData
import UIKit

struct HistoryView: View {
    @Query(sort: \HistoryEntry.createdAt, order: .reverse) private var entries: [HistoryEntry]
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

    private var visible: [HistoryEntry] {
        onlyFavorites ? entries.filter(\.isFavorite) : entries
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

                if visible.isEmpty {
                    ContentUnavailableView(onlyFavorites ? "Sin favoritos" : "Sin cálculos guardados",
                                           systemImage: "clock", description: Text("Los cálculos se guardan al copiar o tocar Guardar."))
                        .listRowBackground(Color.clear)
                }
                ForEach(visible) { entry in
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
            HStack(alignment: .center) {
                Button { onRestore(snapshot) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(snapshot.mode.title).font(.subheadline).foregroundStyle(.primary)
                        Text(value).font(.headline.monospacedDigit())
                        Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("historyRecord")
                Button { perform { try HistoryStore.toggleFavorite(entry, context: context) } } label: {
                    Image(systemName: entry.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(entry.isFavorite ? Color.orange : Color.secondary)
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
