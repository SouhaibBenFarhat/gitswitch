import Foundation

/// Smooths over GitHub's eventually-consistent contribution counts.
///
/// GitHub aggregates contributions asynchronously across replicas, so a fetch
/// can briefly report *fewer* contributions than the previous one even though
/// nothing was removed. Real decreases (deleted repos, force pushes, the
/// rolling one-year window sliding past midnight) do happen — they're just
/// rare and persistent, while replica lag is transient.
///
/// The two-strike rule: a fetch with a lower total than what's displayed is
/// held back once; only a second consecutive lower fetch is accepted as a
/// genuine decrease. Any fetch that is equal or higher is accepted immediately
/// and resets the strike.
public struct ContributionSmoother {
    public private(set) var displayed: ContributionCalendar?
    private var hasPendingLower = false

    public init() {}

    /// Feeds a freshly fetched calendar in; returns the calendar to display.
    @discardableResult
    public mutating func ingest(_ incoming: ContributionCalendar) -> ContributionCalendar {
        guard let current = displayed else {
            displayed = incoming
            hasPendingLower = false
            return incoming
        }

        if incoming.total >= current.total {
            displayed = incoming
            hasPendingLower = false
            return incoming
        }

        // Lower than what we're showing: second strike confirms, first is held.
        if hasPendingLower {
            displayed = incoming
            hasPendingLower = false
            return incoming
        }

        hasPendingLower = true
        return current
    }
}
