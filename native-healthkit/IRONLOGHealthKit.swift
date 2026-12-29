import Foundation
import HealthKit
import SwiftUI

/// Read-only HealthKit starter for IRONLOG.
/// Add this file to a native iOS app target with the HealthKit capability enabled.
@MainActor
final class IRONLOGHealthKitStore: ObservableObject {
    @Published var steps: Double = 0
    @Published var activeEnergyKcal: Double = 0
    @Published var exerciseMinutes: Double = 0
    @Published var walkingRunningKm: Double = 0
    @Published var restingHeartRateBpm: Double?
    @Published var recentWorkoutCount: Int = 0
    @Published var status = "Connect Apple Health to load activity."
    @Published var isAuthorizedRequestInProgress = false

    private let healthStore = HKHealthStore()

    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!,
            HKObjectType.quantityType(forIdentifier: .restingHeartRate)!,
            HKObjectType.workoutType()
        ]
        return types
    }

    func requestReadAccessAndRefresh() {
        guard HKHealthStore.isHealthDataAvailable() else {
            status = "HealthKit is not available on this device."
            return
        }
        isAuthorizedRequestInProgress = true
        healthStore.requestAuthorization(toShare: [], read: readTypes) { [weak self] _, error in
            Task { @MainActor in
                guard let self else { return }
                self.isAuthorizedRequestInProgress = false
                if let error {
                    self.status = "Health access request failed: \(error.localizedDescription)"
                    return
                }
                self.status = "Requested read access. HealthKit protects read permissions, so an app cannot determine exactly which categories were allowed."
                await self.refreshToday()
            }
        }
    }

    func refreshToday() async {
        let start = Calendar.current.startOfDay(for: Date())
        let end = Date()
        async let stepValue = sum(.stepCount, unit: .count(), from: start, to: end)
        async let energyValue = sum(.activeEnergyBurned, unit: .kilocalorie(), from: start, to: end)
        async let exerciseValue = sum(.appleExerciseTime, unit: .minute(), from: start, to: end)
        async let distanceValue = sum(.distanceWalkingRunning, unit: .meter(), from: start, to: end)
        async let restingValue = latest(.restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        async let workoutsValue = workoutCount(from: Calendar.current.date(byAdding: .day, value: -7, to: end) ?? start, to: end)

        steps = await stepValue
        activeEnergyKcal = await energyValue
        exerciseMinutes = await exerciseValue
        walkingRunningKm = await distanceValue / 1000
        restingHeartRateBpm = await restingValue
        recentWorkoutCount = await workoutsValue
    }

    private func sum(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit, from start: Date, to end: Date) async -> Double {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return 0 }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
                continuation.resume(returning: result?.sumQuantity()?.doubleValue(for: unit) ?? 0)
            }
            healthStore.execute(query)
        }
    }

    private func latest(_ identifier: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }

    private func workoutCount(from start: Date, to end: Date) async -> Int {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: HKObjectType.workoutType(), predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                continuation.resume(returning: samples?.count ?? 0)
            }
            healthStore.execute(query)
        }
    }
}

struct HealthDashboardView: View {
    @StateObject private var health = IRONLOGHealthKitStore()

    var body: some View {
        List {
            Section("Apple Health · Today") {
                metric("Steps", value: Int(health.steps).formatted())
                metric("Active energy", value: "\(Int(health.activeEnergyKcal)) kcal")
                metric("Exercise", value: "\(Int(health.exerciseMinutes)) min")
                metric("Walking / running", value: String(format: "%.2f km", health.walkingRunningKm))
                metric("Resting heart rate", value: health.restingHeartRateBpm.map { "\(Int($0)) bpm" } ?? "No reading")
            }
            Section("Recent activity") {
                metric("Workouts (7 days)", value: "\(health.recentWorkoutCount)")
                Text(health.status).font(.footnote).foregroundStyle(.secondary)
                Button("Connect / refresh Apple Health") {
                    health.requestReadAccessAndRefresh()
                }.disabled(health.isAuthorizedRequestInProgress)
            }
        }
        .task { await health.refreshToday() }
        .navigationTitle("IRONLOG Health")
    }

    private func metric(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}
