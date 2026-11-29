import SwiftUI
import OffloadCore
import OffloadKit

/// Design A reduced (decision log §41). Feeling: relief; the thing comes to you, says itself once,
/// and lets you put it down. The head is the row itself, then one sentence, then the choices.
/// A tap outside closes (handled by the home's scrim).
struct PopView: View {
    let thing: Thing
    let now: Now
    let namespace: Namespace.ID
    let choose: (Home.Choice) -> Void

    var body: some View {
        let choices = Home.choices(thing, now: now).filter { $0.action != nil }
        VStack(alignment: .leading, spacing: 12) {
            ThingRow(thing: thing, now: now)
            Text(Words.facts(Home.facts(thing, now: now), now: now))
                .font(Theme.body)
                .foregroundStyle(Theme.fg2)
                .padding(.horizontal, 16)
                .fixedSize(horizontal: false, vertical: true)
            if !choices.isEmpty {
                VStack(spacing: 2) {
                    ForEach(choices, id: \.kind) { c in
                        Button { choose(c) } label: {
                            Text(Words.choice(c.kind))
                                .font(Theme.strong)
                                .foregroundStyle(Theme.on)
                                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                .padding(.leading, 44)
                                .background(Theme.cream, in: RoundedRectangle(cornerRadius: Theme.rJoin, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.horizontal, 8)
            }
        }
        .padding(.bottom, 12)
        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: Theme.rPop, style: .continuous))
        .matchedGeometryEffect(id: thing.id, in: namespace)
    }
}
