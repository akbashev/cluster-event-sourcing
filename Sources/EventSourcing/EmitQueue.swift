/// What an event-sourced actor emits, one decision at a time: each decision is made once every
/// earlier one's events are persisted and applied, so none is made on state an earlier one is
/// changing.
///
/// Swift actors are reentrant: while an event waits on the journal, the actor takes its next call,
/// whose decision would otherwise read the state before the waiting events were applied. Akka's
/// actors take one message at a time, and its persistent ones stash commands while they persist;
/// this is that, for `emit { state in … }`. Only its actor's own `emit` uses it, in the actor's
/// isolation, which is all that guards it: nothing outside reads or changes what's in it.
public struct EmitQueue: Sendable {
  /// Whether a decision is being made: from deciding until its events are applied.
  fileprivate var deciding = false
  /// The decisions waiting for it, first come, first served.
  fileprivate var waiting: [CheckedContinuation<Void, Never>] = []

  public init() {}
}

extension EventSourced {
  /// Emits the events `decide` decides, from the state as it is once every earlier decision's
  /// events are persisted and applied: each persisted, then applied, in order. Returns what it
  /// decided, too. The next decision waits for these events to be applied.
  ///
  /// `decide` can't wait on anything, so it can't call out to whatever might call back and wait
  /// for this decision to be done. A decision whose emit fails ends with that failure: its later
  /// events aren't emitted, and the next decision is made on the state as it is.
  public func emit<Result>(
    _ decide: (State) throws -> (events: [Event], result: Result)
  ) async throws -> Result {
    if emitting.deciding {
      await withCheckedContinuation { emitting.waiting.append($0) }
    } else {
      emitting.deciding = true
    }
    defer {
      if emitting.waiting.isEmpty {
        emitting.deciding = false
      } else {
        emitting.waiting.removeFirst().resume()
      }
    }
    let (events, result) = try decide(state)
    for event in events { try await emit(event: event) }
    return result
  }
}
