enum ClientTextAction: Equatable, Sendable {
    case none
    case setMarkedText(String)
    case commitText(String)
    case clearMarkedText
}

struct ClientTextActionBatch: Equatable, Sendable {
    let actions: [ClientTextAction]

    init(_ actions: [ClientTextAction]) {
        self.actions = actions.filter { $0 != .none }
    }

    static let none = ClientTextActionBatch([])

    static func single(_ action: ClientTextAction) -> ClientTextActionBatch {
        ClientTextActionBatch([action])
    }
}

enum CandidateWindowAction: Equatable, Sendable {
    case none
    case show(CandidatePage)
    case hide

    var page: CandidatePage? {
        guard case let .show(page) = self else { return nil }
        return page
    }
}

enum PinyinQueryState: Equatable, Sendable {
    case unavailable
    case noMatch
    case viablePrefix
    case exactMatch
}

struct SequenceQueryResult: Equatable, Sendable {
    let pinyinState: PinyinQueryState
    let page: CandidatePage
}

struct LearningDelta: Equatable, Sendable {
    let queryKey: CandidateQueryKey
    let candidateText: String
    let amount: Int

    init(queryKey: CandidateQueryKey, candidateText: String, amount: Int) {
        self.queryKey = queryKey
        self.candidateText = candidateText
        self.amount = amount
    }

    init(code: InputCode, candidateText: String, amount: Int) {
        self.init(queryKey: .wubi(code), candidateText: candidateText, amount: amount)
    }

    var code: InputCode? { queryKey.wubiCode }
}

struct InputProcessingResult: Equatable, Sendable {
    let state: CompositionState
    let clientActions: ClientTextActionBatch
    let candidateAction: CandidateWindowAction
    let consumed: Bool
    let learningDelta: LearningDelta?

    init(state: CompositionState, clientActions: ClientTextActionBatch,
         candidateAction: CandidateWindowAction, consumed: Bool,
         learningDelta: LearningDelta?) {
        self.state = state
        self.clientActions = clientActions
        self.candidateAction = candidateAction
        self.consumed = consumed
        self.learningDelta = learningDelta
    }

    /// Compatibility view for existing single-action consumers. Compound batches
    /// must use `clientActions` so no operation can be silently discarded.
    var clientAction: ClientTextAction {
        clientActions.actions.count == 1 ? clientActions.actions[0] : .none
    }
}

final class InputEngine {
    typealias Query = (_ code: InputCode, _ pageIndex: Int) throws -> CandidatePage
    typealias PolicyQuery = (_ code: InputCode, _ pageIndex: Int,
                             _ policy: CandidateRankingPolicy) throws -> CandidatePage
    typealias SequencePolicyQuery = (_ sequence: CompositionKeySequence, _ pageIndex: Int,
                                     _ policy: CandidateRankingPolicy, _ mode: InputMode,
                                     _ mixedPinyinEnabled: Bool) throws -> SequenceQueryResult

    private let policyQuery: PolicyQuery?
    private let sequencePolicyQuery: SequencePolicyQuery?
    private let scriptConverter: ScriptConverter?
    private(set) var state = CompositionState.idle
    private(set) var mode: InputMode
    private var punctuationConverter = PunctuationConverter()
    var secureInput = false
    var privateMode = false
    var learningEnabled = true
    private var autoCommitAtFour = false
    private var autoCommitFirstAtFive = false
    private var mixedPinyinEnabled = false
    private(set) var rankingPolicy = CandidateRankingPolicy(
        settingsGeneration: 0, pageSize: 5, automaticFrequency: true
    )

    init(mode: InputMode = .default, scriptConverter: ScriptConverter? = nil,
         query: @escaping Query) {
        self.mode = mode
        self.scriptConverter = scriptConverter
        policyQuery = { code, pageIndex, _ in try query(code, pageIndex) }
        sequencePolicyQuery = nil
    }

    init(mode: InputMode = .default, scriptConverter: ScriptConverter? = nil,
         policyQuery: @escaping PolicyQuery) {
        self.mode = mode
        self.scriptConverter = scriptConverter
        self.policyQuery = policyQuery
        sequencePolicyQuery = nil
    }

    init(mode: InputMode = .default, scriptConverter: ScriptConverter? = nil,
         sequencePolicyQuery: @escaping SequencePolicyQuery) {
        self.mode = mode
        self.scriptConverter = scriptConverter
        policyQuery = nil
        self.sequencePolicyQuery = sequencePolicyQuery
    }

    @discardableResult
    func process(_ event: InputEvent) -> InputProcessingResult {
        if let directResult = processDirectInputComposition(event) {
            return directResult
        }
        if mode.language == .directEnglish, case .letter = event {
            return result(state: state, consumed: false)
        }

        switch event {
        case let .letter(letter):
            if state == .idle, mode.language == .chinese, isASCIIUppercase(letter) {
                return composeDirectInput(letter)
            }
            return processLetter(letter)
        case let .select(ordinal):
            return processSelection(ordinal)
        case .selectFirst:
            return processSelection(1)
        case .pagePrevious:
            return processPage(delta: -1)
        case .pageNext:
            return processPage(delta: 1)
        case .backspace:
            return processBackspace()
        case .cancel:
            return clearIfComposing(consumedWhenComposing: true)
        case let .text(text):
            return processText(text)
        case .passThrough:
            return clearIfComposing(consumedWhenComposing: false)
        case .switchLanguage:
            return switchMode(commitRawComposition: true) { mode in
                mode.language = mode.language == .chinese ? .directEnglish : .chinese
            }
        case .switchPunctuation:
            return switchMode { mode in
                mode.punctuation = mode.punctuation == .chinese ? .english : .chinese
            }
        case .switchWidth:
            return switchMode { mode in
                mode.width = mode.width == .half ? .full : .half
            }
        case .switchScript:
            return switchMode { mode in
                mode.script = mode.script == .simplified ? .traditional : .simplified
            }
        }
    }

    func reset() {
        state = .idle
    }

    func apply(settings: InputSettings) {
        applyRuntimePolicy(settings: settings, generation: rankingPolicy.settingsGeneration)
    }

    func apply(settings: InputSettings, generation: UInt64) {
        applyRuntimePolicy(settings: settings, generation: generation)
    }

    func applyRuntimePolicy(settings: InputSettings, generation: UInt64) {
        guard state == .idle else { return }
        learningEnabled = settings.learningEnabled
        autoCommitAtFour = settings.autoCommitAtFour
        autoCommitFirstAtFive = settings.autoCommitFirstAtFive
        mixedPinyinEnabled = settings.mixedPinyinEnabled
        rankingPolicy = CandidateRankingPolicy(
            settingsGeneration: generation,
            pageSize: settings.candidatePageSize,
            automaticFrequency: settings.automaticFrequency,
            extendedCharacterSetEnabled: settings.extendedCharacterSetEnabled
        )
    }

    func initializeMode(from defaultMode: InputMode) {
        guard state == .idle else { return }
        mode = defaultMode
    }

    private func processLetter(_ rawLetter: String) -> InputProcessingResult {
        let existing = state.composition?.sequence.markedText ?? ""
        guard existing.utf8.count < CompositionKeySequence.maximumLength,
              let sequence = CompositionKeySequence(existing + rawLetter) else {
            return recoverFromError()
        }
        if existing.utf8.count == 4, sequence.syllableBoundaries == 0 {
            let previousIsRawFallback = state.composition?.candidates.items.first?
                .queryKey.kind == .directInput
            if mixedPinyinEnabled, sequencePolicyQuery != nil {
                do {
                    let response = try query(sequence: sequence, pageIndex: 0)
                    let prospectiveRoute = route(for: sequence,
                                                 pinyinState: response.pinyinState)
                    if prospectiveRoute == .mixed || prospectiveRoute == .pinyinOnly
                        || previousIsRawFallback {
                        return queryAndCompose(sequence: sequence, pageIndex: 0,
                                               response: response)
                    }
                } catch {
                    return recoverFromError()
                }
            }
            if previousIsRawFallback {
                return queryAndCompose(sequence: sequence, pageIndex: 0)
            }
            if autoCommitFirstAtFive {
                return processFifthLetter(rawLetter)
            }
        }
        return queryAndCompose(sequence: sequence, pageIndex: 0)
    }

    private func processFifthLetter(_ rawLetter: String) -> InputProcessingResult {
        guard let previous = state.composition,
              let previousCode = previous.code,
              let nextSequence = CompositionKeySequence(rawLetter),
              nextSequence.wubiCode != nil else {
            return recoverFromError()
        }

        do {
            let nextResponse = try query(sequence: nextSequence, pageIndex: 0)
            let nextPage = try pageWithRawFallback(nextResponse.page, sequence: nextSequence)
            let nextRoute = route(for: nextSequence, pinyinState: nextResponse.pinyinState)
            guard nextRoute != .invalid else { return recoverFromError() }
            let nextState = try CompositionState.composing(
                sequence: nextSequence,
                route: nextRoute,
                candidates: nextPage,
                pageIndex: 0,
                selectionIndex: nextPage.items.isEmpty ? nil : 0
            )

            var actions = [ClientTextAction]()
            var learning: LearningDelta?
            var committedPreviousCandidate = false
            if previous.pageIndex == 0,
               let shownFirst = previous.candidates.items.first,
               shownFirst.queryKey.kind == .wubi {
                let currentPage = try query(sequence: previous.sequence, pageIndex: 0).page
                if currentPage.pageIndex == 0,
                   let currentFirst = currentPage.items.first,
                   currentFirst.queryKey == shownFirst.queryKey,
                   currentFirst.text == shownFirst.text {
                    actions.append(.commitText(shownFirst.text))
                    committedPreviousCandidate = true
                    if !secureInput, !privateMode, learningEnabled {
                        learning = LearningDelta(code: previousCode,
                                                 candidateText: shownFirst.text,
                                                 amount: 1)
                    }
                }
            }
            if !committedPreviousCandidate {
                actions.append(.commitText(previous.sequence.markedText))
            }
            actions.append(.setMarkedText(nextSequence.letters))
            state = nextState
            return result(
                state: nextState,
                clientActions: ClientTextActionBatch(actions),
                candidateAction: nextPage.items.isEmpty ? .hide : .show(nextPage),
                consumed: true,
                learningDelta: learning
            )
        } catch {
            return recoverFromError()
        }
    }

    private func processText(_ text: String) -> InputProcessingResult {
        if let composition = state.composition {
            if text == "'", mixedPinyinEnabled, sequencePolicyQuery != nil {
                let raw = composition.sequence.markedText
                guard let separated = CompositionKeySequence(raw + "'") else {
                    // Repeated separators and separators at the input limit are inert.
                    return result(state: state, consumed: true)
                }
                return queryAndCompose(sequence: separated, pageIndex: 0)
            }
            if text == "\r" || text == "\n" {
                state = .idle
                return result(state: .idle,
                              clientAction: .commitText(composition.sequence.markedText),
                              candidateAction: .hide,
                              consumed: true)
            }
            return clearIfComposing(consumedWhenComposing: false)
        }
        guard let converted = punctuationConverter.convert(text, mode: mode) else {
            return result(state: .idle, consumed: false)
        }
        return result(state: .idle, clientAction: .commitText(converted), consumed: true)
    }

    private func switchMode(commitRawComposition: Bool = false,
                            _ update: (inout InputMode) -> Void) -> InputProcessingResult {
        let resetActions = resolveCompositionForModeSwitch(
            commitRawComposition: commitRawComposition
        )
        update(&mode)
        return result(
            state: .idle,
            clientAction: resetActions.client,
            candidateAction: resetActions.candidates,
            consumed: true
        )
    }

    private func resolveCompositionForModeSwitch(commitRawComposition: Bool)
        -> (client: ClientTextAction, candidates: CandidateWindowAction) {
        guard let composition = state.composition else { return (.none, .none) }
        state = .idle
        let clientAction: ClientTextAction = commitRawComposition
            ? .commitText(composition.sequence.markedText)
            : .clearMarkedText
        return (clientAction, .hide)
    }

    private func processDirectInputComposition(_ event: InputEvent) -> InputProcessingResult? {
        guard let directInput = state.directInput else { return nil }
        switch event {
        case let .letter(letter):
            return composeDirectInput(directInput.text + letter)
        case let .text(text):
            if !text.isEmpty, text.allSatisfy({ $0.isWhitespace }) {
                return commitDirectInput(directInput.text, consumed: true)
            }
            return composeDirectInput(directInput.text + text)
        case .backspace:
            let shortened = String(directInput.text.dropLast())
            guard !shortened.isEmpty else {
                state = .idle
                return result(state: .idle, clientAction: .clearMarkedText,
                              candidateAction: .hide, consumed: true)
            }
            return composeDirectInput(shortened)
        case .cancel:
            state = .idle
            return result(state: .idle, clientAction: .clearMarkedText,
                          candidateAction: .hide, consumed: true)
        case .passThrough:
            return commitDirectInput(directInput.text, consumed: false)
        case .selectFirst:
            return commitDirectInput(directInput.text, consumed: true)
        case let .select(ordinal):
            guard ordinal == 1 else { return result(state: state, consumed: false) }
            return commitDirectInput(directInput.text, consumed: true)
        case .pagePrevious, .pageNext:
            return result(state: state, consumed: false)
        case .switchLanguage:
            mode.language = mode.language == .chinese ? .directEnglish : .chinese
            return commitDirectInput(directInput.text, consumed: true)
        case .switchPunctuation:
            mode.punctuation = mode.punctuation == .chinese ? .english : .chinese
            return commitDirectInput(directInput.text, consumed: true)
        case .switchWidth:
            mode.width = mode.width == .half ? .full : .half
            return commitDirectInput(directInput.text, consumed: true)
        case .switchScript:
            mode.script = mode.script == .simplified ? .traditional : .simplified
            return commitDirectInput(directInput.text, consumed: true)
        }
    }

    private func composeDirectInput(_ text: String) -> InputProcessingResult {
        do {
            guard let queryKey = CandidateQueryKey(kind: .directInput, code: text) else {
                return recoverFromError()
            }
            let candidate = try Candidate(
                text: text,
                queryKey: queryKey,
                source: .directInput,
                baseRank: 0,
                learnedScore: 0,
                ordinal: 1
            )
            let page = try CandidatePage(
                items: [candidate],
                pageIndex: 0,
                pageSize: rankingPolicy.pageSize,
                totalCount: 1
            )
            let next = try CompositionState.directInput(text: text, candidates: page)
            state = next
            return result(
                state: next,
                clientAction: .setMarkedText(text),
                candidateAction: .show(page),
                consumed: true
            )
        } catch {
            return recoverFromError()
        }
    }

    private func commitDirectInput(_ text: String, consumed: Bool) -> InputProcessingResult {
        state = .idle
        return result(
            state: .idle,
            clientAction: .commitText(text),
            candidateAction: .hide,
            consumed: consumed
        )
    }

    private func isASCIIUppercase(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        return bytes.count == 1 && (65...90).contains(bytes[0])
    }

    private func processSelection(_ ordinal: Int) -> InputProcessingResult {
        guard let composition = state.composition else {
            return result(state: state, consumed: false)
        }
        guard (1...9).contains(ordinal),
              let candidate = composition.candidates.items.first(where: { $0.ordinal == ordinal }) else {
            return result(state: state, consumed: false)
        }

        state = .idle
        let learning = secureInput || privateMode || !learningEnabled
            || candidate.queryKey.kind == .directInput ? nil
            : LearningDelta(queryKey: candidate.queryKey,
                            candidateText: candidate.text,
                            amount: 1)
        return result(
            state: .idle,
            clientAction: .commitText(candidate.text),
            candidateAction: .hide,
            consumed: true,
            learningDelta: learning
        )
    }

    private func processPage(delta: Int) -> InputProcessingResult {
        guard let composition = state.composition else {
            return result(state: state, consumed: false)
        }
        if (delta < 0 && !composition.candidates.hasPrevious)
            || (delta > 0 && !composition.candidates.hasNext) {
            // Passing this event to the client could replace its marked text behind our back.
            return result(state: state, consumed: !composition.candidates.items.isEmpty)
        }
        return queryAndCompose(sequence: composition.sequence,
                               pageIndex: composition.pageIndex + delta)
    }

    private func processBackspace() -> InputProcessingResult {
        guard let composition = state.composition else {
            return result(state: state, consumed: false)
        }
        if composition.sequence.markedText.utf8.count == 1 {
            state = .idle
            return result(state: .idle, clientAction: .clearMarkedText,
                          candidateAction: .hide, consumed: true)
        }
        let shortened = String(composition.sequence.markedText.dropLast())
        guard let sequence = CompositionKeySequence(shortened) else { return recoverFromError() }
        return queryAndCompose(sequence: sequence, pageIndex: 0)
    }

    private func queryAndCompose(sequence: CompositionKeySequence, pageIndex: Int,
                                 response suppliedResponse: SequenceQueryResult? = nil)
        -> InputProcessingResult {
        do {
            let response = try suppliedResponse ?? query(sequence: sequence, pageIndex: pageIndex)
            let page = try pageWithRawFallback(response.page, sequence: sequence)
            let resolvedRoute = route(for: sequence, pinyinState: response.pinyinState)
            let effectiveRoute: CompositionRoute
            if resolvedRoute == .invalid, isRawFallback(page, for: sequence) {
                effectiveRoute = .directInput
            } else {
                effectiveRoute = resolvedRoute
            }
            guard effectiveRoute != .invalid else { return recoverFromError() }
            let next = try CompositionState.composing(
                sequence: sequence,
                route: effectiveRoute,
                candidates: page,
                pageIndex: pageIndex,
                selectionIndex: page.items.isEmpty ? nil : 0
            )
            state = next
            if autoCommitAtFour, sequence.length == 4, pageIndex == 0,
               page.totalCount == 1, page.items.count == 1,
               page.items[0].queryKey.kind == .wubi {
                return processSelection(1)
            }
            return result(
                state: next,
                clientAction: .setMarkedText(sequence.markedText),
                candidateAction: page.items.isEmpty ? .hide : .show(page),
                consumed: true
            )
        } catch {
            return recoverFromError()
        }
    }

    private func pageWithRawFallback(_ page: CandidatePage,
                                     sequence: CompositionKeySequence) throws -> CandidatePage {
        guard page.pageIndex == 0, page.totalCount == 0, page.items.isEmpty else {
            return page
        }
        guard let queryKey = CandidateQueryKey(kind: .directInput, code: sequence.markedText) else {
            throw InputEngineQueryError.invalidSequence
        }
        let candidate = try Candidate(
            text: sequence.markedText,
            queryKey: queryKey,
            source: .directInput,
            baseRank: 0,
            learnedScore: 0,
            ordinal: 1
        )
        return try CandidatePage(items: [candidate], pageIndex: 0,
                                 pageSize: page.pageSize, totalCount: 1)
    }

    private func isRawFallback(_ page: CandidatePage,
                               for sequence: CompositionKeySequence) -> Bool {
        page.pageIndex == 0 && page.totalCount == 1 && page.items.count == 1
            && page.items[0].queryKey.kind == .directInput
            && page.items[0].text == sequence.markedText
    }

    private func query(sequence: CompositionKeySequence, pageIndex: Int) throws
        -> SequenceQueryResult {
        if let sequencePolicyQuery {
            return try sequencePolicyQuery(sequence, pageIndex, rankingPolicy, mode,
                                           mixedPinyinEnabled)
        }
        guard let policyQuery else {
            throw InputEngineQueryError.invalidSequence
        }
        guard let code = sequence.wubiCode else {
            guard sequence.length > 4 else { throw InputEngineQueryError.invalidSequence }
            let emptyPage = try CandidatePage(items: [], pageIndex: pageIndex,
                                              pageSize: rankingPolicy.pageSize, totalCount: 0)
            return SequenceQueryResult(pinyinState: .unavailable, page: emptyPage)
        }
        let queriedPage = try policyQuery(code, pageIndex, rankingPolicy)
        let page = try scriptConverter?.convert(queriedPage, to: mode.script) ?? queriedPage
        return SequenceQueryResult(pinyinState: .unavailable, page: page)
    }

    private func route(for sequence: CompositionKeySequence,
                       pinyinState: PinyinQueryState) -> CompositionRoute {
        let supportsPinyin = mixedPinyinEnabled && sequencePolicyQuery != nil
        guard supportsPinyin else {
            return sequence.wubiCode == nil ? .invalid : .wubiOnly
        }
        switch pinyinState {
        case .viablePrefix, .exactMatch:
            return sequence.wubiCode == nil ? .pinyinOnly : .mixed
        case .unavailable, .noMatch:
            return sequence.wubiCode == nil ? .invalid : .wubiOnly
        }
    }

    private func clearIfComposing(consumedWhenComposing: Bool) -> InputProcessingResult {
        guard state.kind == .composing else {
            return result(state: state, consumed: false)
        }
        state = .idle
        return result(state: .idle, clientAction: .clearMarkedText,
                      candidateAction: .hide, consumed: consumedWhenComposing)
    }

    private func recoverFromError() -> InputProcessingResult {
        state = .idle
        return result(state: .idle, clientAction: .clearMarkedText,
                      candidateAction: .hide, consumed: true)
    }

    private func result(state: CompositionState,
                        clientAction: ClientTextAction = .none,
                        clientActions: ClientTextActionBatch? = nil,
                        candidateAction: CandidateWindowAction = .none,
                        consumed: Bool,
                        learningDelta: LearningDelta? = nil) -> InputProcessingResult {
        InputProcessingResult(
            state: state,
            clientActions: clientActions ?? .single(clientAction),
            candidateAction: candidateAction,
            consumed: consumed,
            learningDelta: learningDelta
        )
    }
}

private enum InputEngineQueryError: Error {
    case invalidSequence
}
