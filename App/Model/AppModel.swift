import Observation
import SwiftUI
import UserNotifications
import WidgetKit
import BackgroundTasks
import MuslimSalatKit
import MuslimSalatUI

/// An adhan on screen.
struct AdhanSession: Identifiable, Equatable {
    var id: String
    var prayer: Prayer
    var time: Date
    var isIftar: Bool
    var isJumuah: Bool
}

enum AppTab: Hashable { case today, qibla, settings }

/// A search answer waiting for "Use this place".
struct SearchResult: Equatable {
    var query: String
    var info: PlaceInfo
    var place: Place {
        Place(query: query, name: info.city, region: info.region, latitude: info.latitude, longitude: info.longitude)
    }
}

@MainActor @Observable
final class AppModel {
    static let shared = AppModel(environment: .current)

    @ObservationIgnored let environment: AppEnvironment
    @ObservationIgnored let notifications = NotificationScheduler()
    @ObservationIgnored let location = LocationService()
    let player = AdhanPlayer()
    let tips = TipStore()
    let compass = Compass()

    private(set) var settings: AppSettings
    private(set) var cache: TimesCache?
    private(set) var timetable: Timetable?
    private(set) var methods: [CalculationMethod]
    private(set) var memory: UpdateMemory
    private(set) var schedule: SchedulePlan?
    private(set) var permission: UNAuthorizationStatus = .notDetermined
    private(set) var isLoading = false
    /// The last fetch failed: what is shown comes from storage.
    private(set) var fetchFailed = false

    var adhan: AdhanSession?
    var tab: AppTab = .today
    /// A screen the Today tab asks Settings to open.
    var settingsPath: [SettingsRoute] = []

    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var adhanTimer: Task<Void, Never>?
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private let defaults = UserDefaults.standard

    init(environment: AppEnvironment) {
        self.environment = environment
        let store = environment.store
        settings = store.settings
        cache = store.cache
        timetable = store.cache?.timetable
        methods = store.methods ?? []
        memory = store.updates
        player.onFinish = { [weak self] in self?.adhan = nil }
        location.onTravel = { [weak self] fix in self?.travelled(to: fix) }
        if let timetable { schedule = Scheduler.plan(timetable: timetable, settings: settings, now: now()) }
    }

    private var store: SharedStore { environment.store }
    private var client: APIClient { environment.client }

    func now(_ date: Date = Date()) -> Date { date.addingTimeInterval(environment.clockOffset) }

    // MARK: What is shown

    var clock: Clock { Clock(timeZone: timetable?.timeZone ?? .current, use24Hour: settings.use24Hour) }

    var placeName: String {
        if let cache, cache.request == settings.request { return cache.info.city }
        if !settings.automaticLocation, let place = settings.chosenPlace { return place.name }
        return cache?.info.city ?? settings.deviceFix?.locality ?? String(localized: "Choose a place")
    }

    var methodName: String { cache?.info.methodName ?? "" }

    func dayModel(at date: Date) -> DayModel? {
        guard let timetable else { return nil }
        return DayModel(timetable: timetable, settings: settings, now: date)
    }

    var updateState: UpdateState { UpdateState.evaluate(memory, installed: environment.installedVersion) }

    var notificationsAllowed: Bool { permission == .authorized || permission == .provisional || permission == .ephemeral }

    // MARK: Life cycle

    func becameActive() async {
        isActive = true
        await refreshPermission()
        playDueAdhan()
        await perform { [self] in
            await checkUpdates()
            if settings.onboarded && settings.automaticLocation { await readLocation() }
            await fetch()
            await arrange()
        }
        playDueAdhan()
        location.setTravelUpdates(settings.updateWhileTravelling && settings.automaticLocation)
    }

    func enteredBackground() {
        isActive = false
        adhanTimer?.cancel()
        scheduleBackgroundRefresh()
    }

    /// BGAppRefresh: keep the saved times and the 64 slots full.
    func backgroundRefresh() async {
        scheduleBackgroundRefresh()
        await refreshPermission()
        await perform { [self] in
            await checkUpdates()
            await fetch()
            await arrange()
        }
    }

    func scheduleBackgroundRefresh() {
        guard !environment.isDemo else { return }
        let request = BGAppRefreshTaskRequest(identifier: Config.refreshTask)
        request.earliestBeginDate = Date().addingTimeInterval(6 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    /// One piece of fetching or scheduling at a time, in the order asked.
    private func perform(_ operation: @escaping @MainActor () async -> Void) async {
        await enqueue(operation).value
    }

    @discardableResult
    private func enqueue(_ operation: @escaping @MainActor () async -> Void) -> Task<Void, Never> {
        let previous = work
        let task = Task { @MainActor in
            await previous?.value
            await operation()
        }
        work = task
        return task
    }

    // MARK: Settings

    /// Saves a change and does what follows from it.
    func change(_ edit: (inout AppSettings) -> Void) {
        let before = settings
        edit(&settings)
        guard settings != before else { return }
        store.save(settings)
        if settings.updateWhileTravelling != before.updateWhileTravelling || settings.automaticLocation != before.automaticLocation {
            location.setTravelUpdates(settings.updateWhileTravelling && settings.automaticLocation)
        }
        enqueue { [self] in
            if settings.request != before.request { await fetch() }
            await arrange()
        }
    }

    // MARK: Fetching

    private func checkUpdates() async {
        let before = memory.manifest?.data_version
        memory = await UpdateCheck.refresh(memory, client: client, now: now())
        store.save(memory)
        if memory.manifest?.data_version != before && before != nil {
            // New methods or timetables on the server: the list is fetched again too.
            await loadMethods(force: true)
        }
    }

    private func fetch(force: Bool = false) async {
        guard let request = settings.request else { return }
        let zone = environment.deviceTimeZone
        let version = memory.manifest?.data_version
        guard let plan = RefreshPlan.make(cache: cache, request: request, now: now(), deviceTimeZone: zone, dataVersion: version, force: force) else {
            fetchFailed = false
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let fresh = try await Refresher.run(plan, request: request, old: cache, client: client, now: now(),
                                                deviceTimeZone: zone, dataVersion: version ?? cache?.dataVersion)
            cache = fresh
            timetable = fresh.timetable
            store.save(fresh)
            fetchFailed = false
            if request.methodID == nil && settings.automaticMethodName != fresh.info.methodName {
                settings.automaticMethodName = fresh.info.methodName
                store.save(settings)
            }
        } catch {
            fetchFailed = true
        }
    }

    func retry() async {
        await perform { [self] in
            if settings.automaticLocation { await readLocation() }
            await fetch(force: true)
            await arrange()
        }
    }

    func loadMethods(force: Bool = false) async {
        guard force || methods.isEmpty else { return }
        if let found = try? await client.methods() {
            methods = found
            store.save(methods: found)
        }
    }

    /// Asks the server about a typed place; nothing changes until the answer is confirmed.
    func search(_ text: String) async throws -> SearchResult {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let request = TimesRequest(place: query, methodID: settings.methodID, asr: settings.asr)
        let answer = try await client.times(request, span: .month(LocalDay(now(), in: .current)))
        return SearchResult(query: query, info: answer.info)
    }

    func use(_ result: SearchResult) {
        change { $0.choose(result.place) }
    }

    // MARK: Location

    /// "Use my location": asks if needed. False when iOS will not give it.
    func useAutomaticLocation() async -> Bool {
        guard await location.requestPermission(), let fix = await location.currentFix() else { return false }
        change {
            $0.automaticLocation = true
            $0.deviceFix = fix
        }
        await work?.value
        return true
    }

    private func readLocation() async {
        guard !environment.isDemo, location.isAllowed, let fix = await location.currentFix(),
              DeviceFix.hasMoved(from: settings.deviceFix, to: fix) else { return }
        settings.deviceFix = fix
        store.save(settings)
    }

    private func travelled(to fix: DeviceFix) {
        guard settings.automaticLocation, DeviceFix.hasMoved(from: settings.deviceFix, to: fix) else { return }
        change { $0.deviceFix = fix }
    }

    // MARK: Alerts

    func refreshPermission() async {
        if let fixed = environment.demoPermission {
            permission = fixed
        } else {
            permission = await notifications.status()
        }
    }

    func askForNotifications() async {
        if environment.demoPermission == nil { await notifications.requestPermission() }
        await refreshPermission()
        await perform { [self] in await arrange() }
    }

    /// Plans from the saved times and hands the plan to iOS, widgets and the Live Activity.
    private func arrange() async {
        guard let timetable, settings.request != nil else { return }
        let plan = Scheduler.plan(timetable: timetable, settings: settings, now: now())
        schedule = plan
        guard !environment.isDemo else { return }
        if notificationsAllowed {
            await notifications.apply(plan, place: placeName, clock: clock)
        }
        WidgetCenter.shared.reloadAllTimelines()
        await LiveActivityController.sync(enabled: settings.liveActivity, model: dayModel(at: now()), place: placeName,
                                          qibla: timetable.info.qibla, clock: clock)
        scheduleBackgroundRefresh()
        armAdhanTimer()
    }

    func sendTest(_ prayer: Prayer) async {
        if permission == .notDetermined { await askForNotifications() }
        let mode = settings.mode(prayer)
        await notifications.sendTest(prayer, mode: mode == .off ? .silent : mode, place: placeName, clock: clock, now: Date())
    }

    // MARK: Adhan

    func play(_ prayer: Prayer) {
        player.play(fajr: prayer == .fajr, volume: settings.adhanVolume, evenOnSilent: settings.playOnSilent)
    }

    func present(_ session: AdhanSession) {
        guard adhan?.id != session.id else { return }
        defaults.set(session.id, forKey: "ms.lastAdhan")
        adhan = session
        play(session.prayer)
        #if GLASSES
        GlassesFeature.prayerTime(session)
        #endif
    }

    func stopAdhan() {
        player.stop()
        adhan = nil
    }

    private func session(_ alert: PlannedAlert) -> AdhanSession {
        AdhanSession(id: alert.id, prayer: alert.prayer ?? .dhuhr, time: alert.eventTime, isIftar: alert.isIftar, isJumuah: alert.isJumuah)
    }

    /// Opened within five minutes of an adhan: play it, once.
    private func playDueAdhan() {
        guard isActive, settings.onboarded, let timetable else { return }
        let now = now()
        let recent = Scheduler.plan(timetable: timetable, settings: settings, now: now.addingTimeInterval(-300)).alerts
        guard let due = recent.last(where: { $0.playsAdhan && $0.fireDate <= now }),
              defaults.string(forKey: "ms.lastAdhan") != due.id else { return }
        present(session(due))
    }

    /// With the app open the adhan starts by itself, with or without notification permission.
    private func armAdhanTimer() {
        adhanTimer?.cancel()
        guard isActive, let next = schedule?.alerts.first(where: { $0.playsAdhan && $0.fireDate > now() }) else { return }
        let wait = next.fireDate.timeIntervalSince(now())
        adhanTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled, let self, self.isActive else { return }
            if self.defaults.string(forKey: "ms.lastAdhan") != next.id { self.present(self.session(next)) }
            self.enqueue { await self.arrange() }
        }
    }

    /// A tap or an action on one of our notifications.
    func handleNotification(id: String, action: String, info: [AnyHashable: Any]) {
        if action == NotificationScheduler.stopAction || action == UNNotificationDismissActionIdentifier {
            stopAdhan()
            return
        }
        guard info["adhan"] as? Bool == true, let prayer = Prayer(rawValue: info["prayer"] as? String ?? ""),
              let time = info["time"] as? TimeInterval else {
            tab = .today
            return
        }
        let session = AdhanSession(id: id, prayer: prayer, time: Date(timeIntervalSince1970: time),
                                   isIftar: info["iftar"] as? Bool ?? false, isJumuah: info["jumuah"] as? Bool ?? false)
        // A tap asks to hear it, even if this one has already played.
        adhan = nil
        present(session)
    }

    /// The notification arrived with the app on screen: the full adhan takes its place.
    func arrivedInForeground(id: String, info: [AnyHashable: Any]) -> Bool {
        guard info["adhan"] as? Bool == true, id != NotificationScheduler.testIdentifier else { return false }
        if defaults.string(forKey: "ms.lastAdhan") != id { handleNotification(id: id, action: UNNotificationDefaultActionIdentifier, info: info) }
        return true
    }

    // MARK: Updates

    func dismissBanner() {
        switch updateState.banner {
        case .available(let version, _): memory.dismissedVersion = version
        case .notice(let id, _, _): memory.seenNotices.append(id)
        default: return
        }
        store.save(memory)
    }

    func openStore() { UIApplication.shared.open(updateState.storeURL) }
}
