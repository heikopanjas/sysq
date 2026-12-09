import CoreFoundation
import Foundation
import SysqCore

/// In-memory IOReport. Channels are plain dictionaries; a sample is the subscribed channel list and a delta is the later
/// sample, so every delta reports the channels' configured values.
final class FakeIOReport: IOReportAPI {
    private static let channelsKey = "IOReportChannels"

    /// Channels per group. A group mapped to `[]` exists but is empty; a group not listed doesn't exist (IOReport returns `nil`).
    var groups: [String: [NSDictionary]]
    var failsSubscription = false
    var omitsSubscribedChannels = false
    var failsSampling = false
    var failsDelta = false

    init(groups: [String: [NSDictionary]]) {
        self.groups = groups
    }

    /// PMP0 `ANE-FAST-AF-BW` 60 % above its floor, Energy Model `ANE0` 500 mJ.
    static func aneUnderLoad() -> FakeIOReport {
        return FakeIOReport(groups: [
            "PMP0": [Self.states(group: "PMP0", subgroup: "FAB Floor", name: "ANE-FAST-AF-BW", states: [("VMIN", 40), ("VMAX", 60)])],
            "Energy Model": [Self.simple(group: "Energy Model", name: "ANE0", unit: "mJ", value: 500)]
        ])
    }

    static func simple(group: String, subgroup: String = "", name: String, unit: String, value: Int64) -> NSDictionary {
        return ["group": group, "subgroup": subgroup, "name": name, "unit": unit, "format": NSNumber(value: 1), "value": NSNumber(value: value)]
    }

    static func states(group: String, subgroup: String, name: String, states: [(String, Int64)]) -> NSDictionary {
        return [
            "group": group, "subgroup": subgroup, "name": name, "unit": "events", "format": NSNumber(value: 2),
            "stateNames": states.map(\.0), "residencies": states.map { NSNumber(value: $0.1) }
        ]
    }

    func copyAllChannels() -> CFMutableDictionary? {
        return Self.dictionary(with: self.groups.keys.sorted().flatMap { self.groups[$0] ?? [] })
    }

    func copyChannels(inGroup group: String) -> CFMutableDictionary? {
        guard let channels = self.groups[group] else {
            return nil
        }

        return Self.dictionary(with: channels)
    }

    func mergeChannels(_ source: CFMutableDictionary, into target: CFMutableDictionary) -> Void {
        let target = target as NSMutableDictionary
        target[Self.channelsKey] = Self.channels(in: target) + Self.channels(in: source as NSMutableDictionary)
    }

    func createSubscription(to channels: CFMutableDictionary, subscribedChannels: inout CFMutableDictionary?) -> AnyObject? {
        if self.failsSubscription == true {
            return nil
        }

        subscribedChannels = (self.omitsSubscribedChannels == true) ? nil : channels
        return NSObject()
    }

    func createSamples(subscription: AnyObject, channels: CFMutableDictionary) -> CFDictionary? {
        return (self.failsSampling == true) ? nil : (channels as NSMutableDictionary) as CFDictionary
    }

    func createSamplesDelta(from previous: CFDictionary, to current: CFDictionary) -> CFDictionary? {
        return (self.failsDelta == true) ? nil : current
    }

    func group(of channel: CFDictionary) -> String? {
        return Self.field("group", of: channel) as? String
    }

    func subgroup(of channel: CFDictionary) -> String? {
        return Self.field("subgroup", of: channel) as? String
    }

    func name(of channel: CFDictionary) -> String? {
        return Self.field("name", of: channel) as? String
    }

    func unitLabel(of channel: CFDictionary) -> String? {
        return Self.field("unit", of: channel) as? String
    }

    func format(of channel: CFDictionary) -> Int32 {
        return (Self.field("format", of: channel) as? NSNumber)?.int32Value ?? 0
    }

    func integerValue(of channel: CFDictionary) -> Int64 {
        return (Self.field("value", of: channel) as? NSNumber)?.int64Value ?? 0
    }

    func stateCount(of channel: CFDictionary) -> Int32 {
        return Int32((Self.field("residencies", of: channel) as? [NSNumber])?.count ?? 0)
    }

    func stateName(of channel: CFDictionary, at index: Int32) -> String? {
        return (Self.field("stateNames", of: channel) as? [Any])?[Int(index)] as? String
    }

    func stateResidency(of channel: CFDictionary, at index: Int32) -> Int64 {
        return (Self.field("residencies", of: channel) as? [NSNumber])?[Int(index)].int64Value ?? 0
    }

    /// An empty list becomes a dictionary without the channels key, as IOReport returns for empty groups.
    private static func dictionary(with channels: [NSDictionary]) -> CFMutableDictionary {
        let dictionary = NSMutableDictionary()
        if channels.isEmpty == false {
            dictionary[Self.channelsKey] = channels
        }

        return dictionary as CFMutableDictionary
    }

    private static func channels(in dictionary: NSDictionary) -> [NSDictionary] {
        return dictionary[Self.channelsKey] as? [NSDictionary] ?? []
    }

    private static func field(_ key: String, of channel: CFDictionary) -> Any? {
        return (channel as NSDictionary)[key]
    }
}
