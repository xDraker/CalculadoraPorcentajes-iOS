import SwiftUI
import SwiftData
import UIKit
import Combine

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @State private var onlyFavorites = false
    @State private var confirmClear = false
    @State private var showError = false
    @State private var changeError: String?
    @State private var page: HistoryPage?
    @State private var requestedIndex = 0
    @State private var readFailed = false
    @State private var changingHistory = false
    @State private var isVisible = false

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
            ScrollViewReader { proxy in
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
                    .id("historyFilter")

                    historyContent
                }
                .onChange(of: page?.index) { _, index in
                    if index != nil { proxy.scrollTo("historyFilter", anchor: .top) }
                }
                .onChange(of: onlyFavorites) { _, _ in
                    loadPage(0)
                    proxy.scrollTo("historyFilter", anchor: .top)
                }
            }
            .navigationTitle("Historial")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) { confirmClear = true } label: { Image(systemName: "trash") }
                        .accessibilityLabel("Limpiar historial")
                        .accessibilityIdentifier("clearHistory")
                        .disabled(page?.containsAnyHistory != true)
                }
            }
            .confirmationDialog("¿Eliminar todo el historial?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Eliminar todos", role: .destructive) { perform { try HistoryStore.clear(context: context) } }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("También se eliminarán los favoritos de forma permanente.") }
            .alert("No se pudo cambiar el historial", isPresented: $showError) {
                Button("Aceptar", role: .cancel) {}
            } message: {
                Text(changeError ?? "Intenta realizar la acción nuevamente.")
            }
            .onAppear {
                isVisible = true
                loadPage()
            }
            .onDisappear {
                isVisible = false
                // Keep the selected page number, not its decoded rows, while
                // the user is in another tab.
                page = nil
            }
            // Record actions elsewhere (for example, copying in Calcular)
            // use this same main context. Its successful saves refresh the page.
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave, object: context)) { _ in
                guard isVisible, !changingHistory else { return }
                // Leave the save call before reading the updated store.
                Task { @MainActor in
                    if isVisible { loadPage() }
                }
            }
        }
    }

    @ViewBuilder private var historyContent: some View {
        if !storageAvailable {
            ContentUnavailableView("Historial no disponible", systemImage: "clock", description: Text(emptyMessage))
                .listRowBackground(Color.clear)
        } else if readFailed {
            VStack(alignment: .leading, spacing: 8) {
                Label("No se pudo leer el historial", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                Text("Intenta cargarlo de nuevo.")
                    .font(.subheadline)
                Button("Reintentar") { loadPage() }
                    .frame(minHeight: 44)
                    .buttonStyle(.borderless)
            }
        } else if let page {
            if page.rows.isEmpty {
                ContentUnavailableView(onlyFavorites ? "Sin favoritos" : "Sin cálculos guardados",
                                       systemImage: "clock", description: Text(emptyMessage))
                    .listRowBackground(Color.clear)
            } else {
                if page.lastIndex > 0 { pageControls(page, location: "top") }
                ForEach(page.rows) { entry in
                    historyRow(entry)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) { delete(entry) } label: { Label("Eliminar", systemImage: "trash") }
                        }
                }
                if page.lastIndex > 0 { pageControls(page, location: "bottom") }
            }
        } else {
            ProgressView("Cargando historial")
                .listRowBackground(Color.clear)
        }
    }

    private func pageControls(_ page: HistoryPage, location: String) -> some View {
        VStack(spacing: 4) {
            Text("Página \(page.index + 1) de \(page.lastIndex + 1)")
                .font(.subheadline.weight(.semibold))
                .accessibilityIdentifier("historyPage-\(location)")
            Text("Registros \(page.index * HistoryPage.size + 1) a \(page.index * HistoryPage.size + page.rows.count) de \(page.total)")
                .font(.caption)
            HStack {
                pageButton("Primera página", icon: "chevron.left.2", target: 0,
                           enabled: page.hasPrevious, identifier: "historyFirst-\(location)")
                Spacer(minLength: 0)
                pageButton("Página anterior", icon: "chevron.left", target: page.index - 1,
                           enabled: page.hasPrevious, identifier: "historyPrevious-\(location)")
                Spacer(minLength: 0)
                pageButton("Página siguiente", icon: "chevron.right", target: page.index + 1,
                           enabled: page.hasNext, identifier: "historyNext-\(location)")
                Spacer(minLength: 0)
                pageButton("Última página", icon: "chevron.right.2", target: page.lastIndex,
                           enabled: page.hasNext, identifier: "historyLast-\(location)")
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }

    private func pageButton(_ title: String, icon: String, target: Int,
                            enabled: Bool, identifier: String) -> some View {
        Button { loadPage(target) } label: {
            Image(systemName: icon)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private func historyRow(_ entry: HistoryRowData) -> some View {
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
                Button { perform { try HistoryStore.toggleFavorite(id: entry.id, context: context) } } label: {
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
            Label("No se pudo recuperar este cálculo", systemImage: "exclamationmark.triangle")
                .contextMenu {
                    Button(role: .destructive) { delete(entry) } label: { Label("Eliminar", systemImage: "trash") }
                }
        }
    }

    private func formatted(_ snapshot: CalculationSnapshot) -> String {
        DecimalDisplay.result(snapshot.result.value, unit: snapshot.result.unit,
                              style: numberStyle, decimals: decimals, grouped: grouping)
    }

    private func delete(_ entry: HistoryRowData) {
        perform { try HistoryStore.delete(id: entry.id, context: context) }
    }

    private func perform(_ operation: () throws -> Void) {
        // ModelContext.didSave is synchronous on the main context. Refresh
        // explicitly after a local mutation (including a failed save/rollback),
        // instead of decoding the same page again in the notification handler.
        changingHistory = true
        do { try operation() }
        catch {
            changeError = error.localizedDescription
            showError = true
        }
        changingHistory = false
        loadPage()
    }

    private func loadPage(_ requested: Int? = nil) {
        if let requested { requestedIndex = requested }
        guard storageAvailable else {
            page = nil
            readFailed = false
            return
        }
        do {
            let loaded = try HistoryStore.page(index: requestedIndex, favorites: onlyFavorites, context: context)
            page = loaded
            requestedIndex = loaded.index
            readFailed = false
        } catch {
            // Do not confuse a failed fetch with an empty history, or leave
            // stale rows available for destructive actions.
            page = nil
            readFailed = true
        }
    }
}
