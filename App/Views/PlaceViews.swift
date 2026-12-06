import SwiftUI
import MuslimSalatKit
import MuslimSalatUI

/// Text search through the API; the answer is confirmed before anything changes.
struct PlaceSearch: View {
    @Environment(AppModel.self) private var model
    var onUse: () -> Void = {}

    private enum Phase: Equatable { case idle, searching, found(SearchResult), notFound, unreachable }
    @State private var text = ""
    @State private var phase: Phase = .idle
    @State private var task: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted).accessibilityHidden(true)
                TextField("Search a city", text: $text)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit(search)
                    .accessibilityIdentifier("search-field")
                if phase == .searching { ProgressView() }
                else if !text.isEmpty {
                    Button("Clear", systemImage: "xmark.circle.fill") { text = ""; phase = .idle }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(Theme.dim)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().strokeBorder(text.isEmpty ? Theme.line : Theme.gold))
            switch phase {
            case .idle: EmptyView()
            case .searching:
                Text("Searching muslimsalat.com…").font(.footnote).foregroundStyle(Theme.muted)
            case .found(let result): confirm(result)
            case .notFound:
                message("magnifyingglass", "Place not found", "Check the spelling, or try the nearest town with its country.")
            case .unreachable:
                message("wifi.slash", "Could not reach muslimsalat.com", "Check your connection, then search again.")
            }
        }
        .onChange(of: text) { if phase != .searching { phase = .idle } }
        .onDisappear { task?.cancel() }
    }

    private func search() {
        guard text.trimmingCharacters(in: .whitespaces).count > 1 else { return }
        task?.cancel()
        phase = .searching
        let query = text
        task = Task {
            do {
                let result = try await model.search(query)
                if !Task.isCancelled { phase = .found(result) }
            } catch APIError.placeNotFound {
                if !Task.isCancelled { phase = .notFound }
            } catch {
                if !Task.isCancelled { phase = .unreachable }
            }
        }
    }

    private func confirm(_ result: SearchResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Is this your place?").font(.caption.weight(.semibold)).textCase(.uppercase).kerning(0.8).foregroundStyle(Theme.goldText)
            Text(result.info.city).font(.serif(30, relativeTo: .title)).accessibilityIdentifier("result-city")
            if !result.info.region.isEmpty { Text(result.info.region).foregroundStyle(Theme.muted) }
            VStack(alignment: .leading, spacing: 2) {
                Text("Local time zone: \(result.info.timeZoneID)")
                Text("Qibla \(Int(result.info.qibla.rounded()))° from north")
                Text("Times: \(result.info.methodName)")
            }
            .font(.subheadline)
            Button("Use this place") {
                model.use(result)
                text = ""
                phase = .idle
                onUse()
            }
            .buttonStyle(GoldButton())
            .accessibilityIdentifier("use-place")
            Button("Not it, search again") { text = ""; phase = .idle }.buttonStyle(TextButton())
            Text("Add a country if the wrong one appears, for example “London Ontario”.").font(.footnote).foregroundStyle(Theme.muted)
        }
        .foregroundStyle(Theme.ink)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(stroke: Theme.gold)
    }

    private func message(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 40, weight: .light)).foregroundStyle(Theme.dim).accessibilityHidden(true)
            Text(title).font(.serif(24, relativeTo: .title2))
            Text(detail).foregroundStyle(Theme.muted)
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, 20)
    }
}

struct LocationView: View {
    @Environment(AppModel.self) private var model
    @State private var locating = false
    @State private var refused = false

    var body: some View {
        List {
            Section {
                PlaceSearch()
                    .buttonStyle(.borderless)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            Section {
                HStack {
                    ChoiceRow(title: String(localized: "Automatic"), subtitle: String(localized: "Use this device's location"), icon: "mappin.and.ellipse",
                              selected: model.settings.automaticLocation && !locating) {
                        locating = true
                        Task {
                            refused = !(await model.useAutomaticLocation())
                            locating = false
                        }
                    }
                    if locating { ProgressView() }
                }
                .accessibilityIdentifier("automatic-location")
                if refused || (model.settings.automaticLocation && model.location.isRefused) {
                    NoteBox(icon: "location.slash", kind: .warn, text: String(localized: "Location is off for MuslimSalat, or could not be found. You can search for your city instead.")) {
                        Button("Open iOS Settings") { openSystemSettings() }.buttonStyle(NoteButton())
                    }
                }
                Toggle(isOn: Binding(get: { model.settings.updateWhileTravelling }, set: { value in model.change { $0.updateWhileTravelling = value } })) {
                    RowLabel(title: String(localized: "Update while travelling"), subtitle: String(localized: "Needs “Always” location"))
                }
                .tint(Theme.gold)
                .disabled(!model.settings.automaticLocation)
            } footer: {
                Text("Moving about 5 km or to another city brings that place's mosque times.")
            }
            .listRowBackground(Theme.card)
            if !model.settings.savedPlaces.isEmpty {
                Section {
                    ForEach(model.settings.savedPlaces) { place in
                        let current = !model.settings.automaticLocation && model.settings.chosenPlace?.id == place.id
                        ChoiceRow(title: place.name, subtitle: current ? String(localized: "\(place.region) · in use") : place.region, selected: current) {
                            model.change { $0.choose(place) }
                        }
                        .deleteDisabled(current)
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { model.settings.savedPlaces[$0].id }
                        model.change { $0.savedPlaces.removeAll { ids.contains($0.id) } }
                    }
                } header: {
                    Text("Saved places")
                } footer: {
                    Text("Swipe a place to remove it.")
                }
                .listRowBackground(Theme.card)
            }
        }
        .themedList()
        .navigationTitle("Location")
    }
}

struct MethodView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""

    var body: some View {
        List {
            if model.settings.methodID != nil {
                Section {
                    VStack(spacing: 10) {
                        NoteBox(icon: "exclamationmark.triangle", kind: .warn, text: replaces)
                        Button("Back to Automatic: my local mosque") { choose(nil) }
                            .buttonStyle(GoldButton(height: 48))
                            .accessibilityIdentifier("back-to-automatic")
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                ChoiceRow(title: String(localized: "Automatic: my local mosque"), subtitle: recommended, selected: model.settings.methodID == nil) { choose(nil) }
                    .accessibilityIdentifier("method-automatic")
            }
            .listRowBackground(Theme.card)
            Section {
                if model.methods.isEmpty {
                    Text("The list needs the internet the first time.").foregroundStyle(Theme.muted)
                }
                ForEach(found) { method in
                    ChoiceRow(title: method.name, subtitle: detail(method), selected: model.settings.methodID == method.id) { choose(method) }
                        .accessibilityIdentifier("method-\(method.id)")
                }
            } header: {
                Text("All methods")
            } footer: {
                if !model.methodName.isEmpty {
                    Text(model.settings.methodID == nil ? String(localized: "Times: \(model.methodName)") : String(localized: "Times: \(model.methodName) · your choice"))
                }
            }
            .listRowBackground(Theme.card)
        }
        .themedList()
        .navigationTitle("Method")
        .searchable(text: $query, prompt: model.methods.isEmpty ? Text("Search methods") : Text("Search \(model.methods.count) methods"))
        .task { await model.loadMethods() }
    }

    private var found: [CalculationMethod] {
        query.isEmpty ? model.methods : model.methods.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var recommended: String {
        if model.settings.methodID == nil && !model.methodName.isEmpty { return String(localized: "Recommended. Now: \(model.methodName)") }
        return String(localized: "Recommended")
    }

    private var replaces: String {
        let name = model.settings.methodName ?? model.methodName
        if let local = model.settings.automaticMethodName, !local.isEmpty {
            return String(localized: "\(name) replaces your local mosque's timetable (\(local)).")
        }
        return String(localized: "\(name) replaces your local mosque's timetable.")
    }

    private func detail(_ method: CalculationMethod) -> String? {
        var parts: [String] = []
        if method.verified == true { parts.append(String(localized: "Checked against its timetable")) }
        if !method.summary.isEmpty { parts.append(method.summary) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func choose(_ method: CalculationMethod?) {
        model.change {
            $0.methodID = method?.id
            $0.methodName = method?.name
        }
    }
}
