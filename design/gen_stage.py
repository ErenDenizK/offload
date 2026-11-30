"""Swift for the stage's tokens (called by design/generate.py), from tokens.json → stage (design/extract_stage.js):
Tokens.Marks.Ring (the heard rows' ring), Tokens.Stage (lyric steps, caught word, hint and its breath, the bot's line) and
the sound rules (Tokens.Sound.Rules, Tokens.Sound.moments, Tokens.Sound.voices) with their value types.
Everything is read from the extraction; nothing is typed here except Swift syntax. Cross-checks stop the generator when the
stage section disagrees with the measured text roles or the palette (so a stale section cannot slip through)."""

EASING = {'ease-in-out': (0.42, 0, 0.58, 1), 'ease': (0.25, 0.1, 0.25, 1), 'ease-in': (0.42, 0, 1, 1), 'ease-out': (0, 0, 0.58, 1), 'linear': (0, 0, 1, 1)}


def rgba(c, f):
    return 'RGBA(%d, %d, %d, %s)' % (round(c[0]), round(c[1]), round(c[2]), f(c[3], 3))


def ring_lines(t, g):
    """Lines inside enum Marks."""
    r = t['stage']['ring']
    f, ident = g.f, g.ident
    slots = t['color']['areaSlot']
    for s, c in r['colours'].items():
        want = t['color']['tokens']['tag-' + s]['srgb8']
        if [round(x) for x in c[:3]] != list(want[:3]):
            raise SystemExit('gen_stage: ring colour %s %s is not the palette tag %s' % (s, c, want))
    if r['diameter'] != r['height'] or r['radius'] != '50%':
        raise SystemExit('gen_stage: the ring is no circle: %s' % r)
    L = []
    w = L.append
    w('        /// The ring: the outline circle a heard row draws before its thing is placed (core.css .o-mark-dot, in the stage\'s')
    w('        /// .o-heard-row and the waiting history\'s rows): an inset stroke in the area\'s colour, no fill. The row\'s first column')
    w('        /// is `column` wide and centres the ring; the history rows are smaller (`historyRowHeight`).')
    w('        enum Ring {')
    w('            static let diameter: CGFloat = %s' % f(r['diameter']))
    w('            static let stroke: CGFloat = %s' % f(r['stroke']))
    w('            static let column: CGFloat = %s' % f(r['column']))
    w('            static let rowHeight: CGFloat = %s; static let rowPaddingLeft: CGFloat = %s' % (f(r['rowHeight']), f(r['rowPaddingLeft'])))
    w('            static let historyRowHeight: CGFloat = %s; static let historyRowPaddingLeft: CGFloat = %s' % (f(r['history']['rowHeight']), f(r['history']['paddingLeft'])))
    w('            /// The ring\'s colour by the prototype\'s tag slot (the legacy slots sage and peach included: the lyric blocks and old rows use them).')
    w('            static let slotColor: [String: RGBA] = [%s]' % ', '.join('"%s": %s' % (s, rgba(c, f)) for s, c in sorted(r['colours'].items())))
    w('            /// ... and by area (the area\'s slot).')
    w('            static let color: [AreaKey: RGBA] = [%s]' % ', '.join('.%s: slotColor["%s"]!' % (ident(a), s) for a, s in sorted(slots.items())))
    w('        }')
    return L


def stage_lines(t, g):
    """Lines inside enum Tokens: Stage."""
    s = t['stage']
    f = g.f
    tx, h = s['text'], s['hint']
    roles = t['type']['roles']
    for name, key in (('stage.lyricCurrent', 'current'), ('stage.lyricLine', 'previous'), ('stage.say', 'say')):
        r, m = roles[name], tx[key]
        if (r['px'], r['weight'], r['lineHeightPx']) != (m['size'], m['weight'], m['lineHeight']):
            raise SystemExit('gen_stage: %s role %s ≠ the stage section %s' % (name, (r['px'], r['weight'], r['lineHeightPx']), (m['size'], m['weight'], m['lineHeight'])))
    if tx['older']['size'] != tx['previous']['size'] or tx['older']['color'] != tx['previous']['color']:
        raise SystemExit('gen_stage: older and previous lines differ beyond opacity')
    hr = roles['stage.listenHint']
    if (hr['px'], hr['weight']) != (h['size'], h['weight']):
        raise SystemExit('gen_stage: the hint role differs from the stage section')
    steps = {x['distance']: x['opacity'] for x in tx['steps']}
    fixed = [steps[d] for d in sorted(steps) if d < 4]
    floor = steps[max(steps)]
    kf = {k['at']: k['opacity'] for k in h['animation']['keyframes']}
    base = h['animation']['opacityAtRest']
    lo = min(v for v in kf.values() if v is not None)
    hi = max([base] + [v for v in kf.values() if v is not None])
    if set(kf) != {'50%'} or base is None:
        raise SystemExit('gen_stage: the breath is not a one-keyframe animation any more: %s' % h['animation'])
    ease = EASING[h['animation']['timing']]
    L = []
    w = L.append
    w('    /// The stage\'s text beyond Tokens.Text (computed styles of the prototype, design/extract_stage.js): the lyric\'s three steps')
    w('    /// (newest line, the one before it, older lines) with their opacity steps, the caught word, the hint and its breath, the bot\'s line.')
    w('    /// A line\'s opacity is set by its distance from the newest line: 1, then `lyricOpacity`, then `lyricOpacityFloor`.')
    w('    enum Stage {')
    w('        struct Line: Sendable { let role: TextRole; let color: RGBA; let opacity: Double }')
    w('        struct Shadow: Sendable { let x: CGFloat; let y: CGFloat; let blur: CGFloat; let color: RGBA }')
    w('        struct Caught: Sendable { let color: RGBA; let shadow: Shadow? }')
    w('        static let lyricCurrent = Line(role: Text.stageLyricCurrent, color: %s, opacity: %s)' % (rgba(tx['current']['color'], f), f(steps[0])))
    w('        static let lyricPrevious = Line(role: Text.stageLyricLine, color: %s, opacity: %s)' % (rgba(tx['previous']['color'], f), f(steps[1])))
    w('        static let lyricOlder = Line(role: Text.stageLyricLine, color: %s, opacity: %s)' % (rgba(tx['older']['color'], f), f(steps[2])))
    w('        /// Opacity by distance from the newest line (0 = newest); farther lines stay at `lyricOpacityFloor`.')
    w('        static let lyricOpacity: [Double] = [%s]' % ', '.join(f(x) for x in fixed))
    w('        static let lyricOpacityFloor: Double = %s' % f(floor))
    w('        static func lyricOpacity(distance: Int) -> Double { distance < lyricOpacity.count ? lyricOpacity[max(0, distance)] : lyricOpacityFloor }')
    w('        /// Space between two lines of the lyric.')
    w('        static let lyricGap: CGFloat = %s' % f(tx['gap']))
    for k, name in (('current', 'caughtNewest'), ('earlier', 'caughtEarlier')):
        c = tx['caught'][k]
        sh = c['shadow']
        w('        /// A caught word in %s line: its colour and text shadow.' % ('the newest' if k == 'current' else 'an earlier'))
        w('        static let %s = Caught(color: %s, shadow: %s)' % (name, rgba(c['color'], f), ('Shadow(x: %s, y: %s, blur: %s, color: %s)' % (f(sh['x']), f(sh['y']), f(sh['blur']), rgba(sh['color'], f))) if sh else 'nil'))
    w('        /// The hint ("%s") while the microphone opens: it fades in on `fadeIn` s, then breathes.' % h['text'])
    w('        enum Hint {')
    w('            static let text = "%s"' % h['text'])
    w('            static let role = Text.stageListenHint')
    w('            static let color = %s' % rgba(h['color'], f))
    w('            static let fadeIn: Double = %s' % f(h['fadeIn']['duration']))
    w('            /// Breath (CSS o-breathe %ss %s infinite): opacity `maxOpacity` at the start and end of a period, `minOpacity` at its middle;' % (f(h['animation']['duration']), h['animation']['timing']))
    w('            /// each half is eased with `easing` (a cubic-bezier: x1, y1, x2, y2).')
    w('            static let maxOpacity: Double = %s' % f(hi))
    w('            static let minOpacity: Double = %s' % f(lo))
    w('            static let period: Double = %s' % f(h['animation']['duration']))
    w('            static let easing: (Double, Double, Double, Double) = (%s)' % ', '.join(f(x) for x in ease))
    w('        }')
    w('        /// The bot\'s line on the stage (the question, the placed line): its role, colour and the delay between two words arriving.')
    w('        static let botLine = Line(role: Text.stageSay, color: %s, opacity: 1)' % rgba(tx['say']['color'], f))
    w('        static let botWordDelay: Double = %s' % f(s['wordStaggerMs'] / 1000))
    lo = s['layout']
    w('        /// Where the bot stands on the stage (prototype stageX / lineMid, %s): `scale` of its resting size; its centre sits' % lo['bot']['at']['scale'])
    w('        /// `lineMidShare` of the lyric\'s current size below the line top.')
    w('        enum Bot {')
    w('            static let scale: CGFloat = %s' % f(lo['bot']['scale']))
    w('            static let lineMidShare: CGFloat = %s' % f(lo['bot']['lineMidShare']))
    w('            static var lineMid: CGFloat { lyricCurrent.role.size * lineMidShare }')
    w('        }')
    w('        /// The ask menu\'s text inset (the theme\'s .o-menu-part padding, %s).' % lo['askTextInset']['at'])
    w('        static let askTextInset: CGFloat = %s' % f(lo['askTextInset']['value']))
    w('        /// A placed thing glows for `glow` s: full until `glowFullShare` of it, then out on the exit curve (%s).' % lo['placed']['at'])
    w('        enum Placed {')
    w('            static let glow: Double = %s' % f(lo['placed']['glowMs'] / 1000))
    w('            static let glowFullShare: Double = %s' % f(lo['placed']['glowFullShare']))
    w('        }')
    w('        /// The room after the last entry of the home (.o-end, %s).' % lo['endRoom']['at'])
    w('        static let endRoom: CGFloat = %s' % f(lo['endRoom']['value']))
    w('        static let endRoomDense: CGFloat = %s' % f(lo['endRoom']['dense']))
    w('        /// Holds in the stage, from the prototype\'s source (%s). The heard rows stay `heardHold` + `heardHoldPerRow` per row' % lo['timing']['at']['heardHold'])
    w('        /// before placing starts. `lastStepCloseHold` is the pause before a finished work closes (%s); the prototype' % lo['timing']['at']['lastStepCloseHold'])
    w('        /// has no delay between an outcome and the bot\'s nod (the nod fires with the outcome).')
    w('        enum Hold {')
    w('            static let heardHold: Double = %s' % f(lo['timing']['heardHoldMs'] / 1000))
    w('            static let heardHoldPerRow: Double = %s' % f(lo['timing']['heardHoldPerRowMs'] / 1000))
    w('            static let lastStepCloseHold: Double = %s' % f(lo['timing']['lastStepCloseHoldMs'] / 1000))
    w('        }')
    w('    }')
    w('')
    w('    /// The rows of a stack (group, day line) start one after another: row × `perRow` s, never later than `max` s; on close the order')
    w('    /// is from the far end. A piece already moving turns at once (%s).' % lo['stackStagger']['at'])
    w('    enum StackStagger {')
    w('        static let perRow: Double = %s' % f(lo['stackStagger']['perRowMs'] / 1000))
    w('        static let max: Double = %s' % f(lo['stackStagger']['maxMs'] / 1000))
    w('    }')
    w('')
    w('    /// A stack sign with fewer than three piles: how far the front pile moves when it is alone, and the second pile when there')
    w('    /// are two, against their places in a pile of three (%s).' % lo['pile']['at'])
    w('    enum Pile {')
    w('        static let loneShift = CGSize(width: %s, height: %s)' % (f(lo['pile']['loneShift'][0]), f(lo['pile']['loneShift'][1])))
    w('        static let pairSecondShift = CGSize(width: %s, height: %s)' % (f(lo['pile']['pairSecondShift'][0]), f(lo['pile']['pairSecondShift'][1])))
    w('    }')
    w('')
    w('    /// The overview and past sheets (prototype CSS: .o-pop-scroll %s, .o-due-dayhead / .o-due-row %s, .o-pop-title %s).' % (lo['sheet']['at']['top'], lo['sheet']['at']['dayheadToRow'], lo['sheet']['at']['title']))
    w('    /// The card starts at max(`topMin`, `topShare` of the frame height). `titleSizeShare` is the .o-pop-title size as a share of the')
    w('    /// display size, `titleLineHeight` its line height as a multiple of that size.')
    w('    enum Sheet {')
    w('        static let topMin: CGFloat = %s' % f(lo['sheet']['topMin']))
    w('        static let topShare: CGFloat = %s' % f(lo['sheet']['topShare']))
    w('        static var top: CGFloat { max(topMin, Layout.frame.height * topShare) }')
    w('        static let dayheadToRow: CGFloat = %s' % f(lo['sheet']['dayheadToRow']))
    w('        static let titleSizeShare: CGFloat = %s' % f(lo['sheet']['titleSizeShare']))
    w('        static let titleLineHeight: CGFloat = %s' % f(lo['sheet']['titleLineHeight']))
    w('    }')
    return L


def sound_lines(t, g):
    """Lines that go inside enum Sound (after its one-line members), and the value types to put beside Tap."""
    f = g.f
    s = t['stage']['sound']
    R = s['rules']
    # ---- value types, beside Tap
    types = []
    p = types.append
    p('    /// One automation step of an audio parameter (Web Audio: setValueAtTime, linear / exponential ramp to `value` at `at` s).')
    p('    struct SoundEvent: Sendable { enum Ramp: Sendable { case set, linear, exponential }; let ramp: Ramp; let value: Double; let at: Double }')
    p('    /// An audio parameter: its value at 0 and the steps after it.')
    p('    struct SoundParam: Sendable { let value: Double; let events: [SoundEvent] }')
    p('    /// A node of a sound\'s graph (the prototype\'s own synth, recorded). `to` are the node indices it feeds; start / stop in seconds.')
    p('    struct SoundNode: Sendable { enum Kind: Sendable { case noise, pinkNoise, oscillator, bandpass, lowpass, gain }')
    p('        let kind: Kind; let wave: String?; let seconds: Double?; let start: Double?; let stop: Double?; let to: [Int]')
    p('        let frequency: SoundParam?; let q: SoundParam?; let gain: SoundParam? }')
    p('    /// A sound: its nodes, the node that is its level (`output`, feeds the master), its length in s, and the level it is normalised to.')
    p('    struct SoundVoice: Sendable { let length: Double; let peakDbfsSpec: Double; let norm: Double; let output: Int; let nodes: [SoundNode] }')
    p('    /// A contact moment: the event, the sound it plays (nil: haptic only), the sound at night, and the haptic paired with it (Tokens.Haptic).')
    p('    struct SoundMoment: Sendable { let event: String; let sound: String?; let nightSound: String?; let haptic: String }')
    # ---- inside enum Sound
    L = []
    w = L.append
    kind = {'noise': '.noise', 'pinkNoise': '.pinkNoise', 'oscillator': '.oscillator', 'bandpass': '.bandpass', 'lowpass': '.lowpass', 'gain': '.gain'}

    def param(x):
        if x is None:
            return 'nil'
        return 'SoundParam(value: %s, events: [%s])' % (f(x['value'], 6), ', '.join('SoundEvent(ramp: .%s, value: %s, at: %s)' % ({'exp': 'exponential'}.get(e['ramp'], e['ramp']), f(e['value'], 6), f(e['at'], 6)) for e in x['events']))
    w('        /// The prototype\'s gain staging: every sound\'s level is dB(peakDbfsSpec) / master × norm; master is the context\'s output gain.')
    w('        static let master: Double = %s' % f(R['master']))
    w('        /// The synthesis graphs (OLI.sound.build against a recording AudioContext), one per sound; the WAVs are their offline render.')
    w('        static let voices: [String: SoundVoice] = [')
    for name, v in sorted(s['synth'].items()):
        w('            "%s": SoundVoice(length: %s, peakDbfsSpec: %s, norm: %s, output: %d, nodes: [' % (name, f(v['length']), f(v['peakDbfsSpec']), f(v['norm']), v['output']))
        for n in v['nodes']:
            pr = n['params']
            w('                SoundNode(kind: %s, wave: %s, seconds: %s, start: %s, stop: %s, to: [%s], frequency: %s, q: %s, gain: %s),' % (
                kind[n['kind']], '"%s"' % n['wave'] if n['wave'] else 'nil', f(n['seconds'], 4) if n['seconds'] is not None else 'nil', f(n['start'], 4) if n['start'] is not None else 'nil',
                f(n['stop'], 4) if n['stop'] is not None else 'nil', ', '.join(str(i) for i in n['to']), param(pr.get('frequency')), param(pr.get('Q')), param(pr.get('gain'))))
        w('            ]),')
    w('        ]')
    w('        /// When each sound plays, and the haptic paired with it. Haptics also fire when the sound is skipped (see Rules.hapticRule).')
    w('        static let moments: [SoundMoment] = [')
    for m in s['rules']['moments']:
        w('            SoundMoment(event: "%s", sound: %s, nightSound: %s, haptic: "%s"),' % (m['event'], '"%s"' % m['sound'] if m['sound'] else 'nil', '"%s"' % m['nightSound'] if m['nightSound'] else 'nil', m['haptic']))
    w('        ]')
    reasons = {'muted': ('muted', 'soundOn == false'), 'speech': ('speech', 'micOn'), 'locked': ('locked', '!unlocked'), 'repeat': ('repeatedSoon', 'sinceLastSame < minRepeat')}
    w('        /// Why a sound is skipped, in the order the prototype checks (SOUND.play): the sound switch, speech (the microphone is on),')
    w('        /// audio not yet unlocked by a touch, the same sound again within `minRepeat`.')
    w('        enum Skip: String, Sendable { case muted, speech, locked, repeatedSoon = "repeat" }')
    w('        enum Rules {')
    w('            static let gate: [Skip] = [%s]' % ', '.join('.' + reasons[x][0] for x in R['gate']))
    w('            /// Never while the microphone is on (the stage\'s listen and speak phases); the listen sound itself plays before the phase turns on.')
    w('            static let neverWhileMic = true')
    w('            static let micPhases = [%s]' % ', '.join('"%s"' % x for x in R['mic']['phases']))
    w('            /// One at a time: a new sound ducks the one still sounding by `duckDb` dB over `duckSeconds`.')
    w('            static let oneAtATime = true')
    w('            static let duckDb: Double = %s; static let duckSeconds: Double = %s' % (f(R['duck']['db']), f(R['duck']['s'])))
    w('            /// The same sound at most once per `minRepeat` seconds.')
    w('            static let minRepeat: Double = %s' % f(R['minRepeatMs'] / 1000))
    w('            /// Each play is varied a little: pitch × (1 ± jitterPitch), level ± jitterDb dB.')
    w('            static let jitterPitch: Double = %s; static let jitterDb: Double = %s' % (f(R['jitter']['pitch']), f(R['jitter']['db'])))
    w('            /// Late night (from nightFromHour to nightToHour): `nightGainDb` dB, and the held sound becomes `nightHeld`.')
    w('            static let nightFromHour = %d; static let nightToHour = %d; static let nightGainDb: Double = %s; static let nightHeld = "%s"' % (R['night']['from'], R['night']['to'], f(R['night']['gainDb']), R['night']['held']))
    w('            static func isNight(hour: Double) -> Bool { hour >= %d || hour < %d }' % (R['night']['from'], R['night']['to']))
    w('            /// Audio unlocks on the first of these touches; before that every sound is skipped (.locked).')
    w('            static let unlockedBy = [%s]' % ', '.join('"%s"' % x for x in R['unlock']))
    w('            static let hapticRule = "%s"' % R['hapticRule'].replace('"', '\\"'))
    w('            /// The gate in the prototype\'s order: nil means play.')
    w('            static func skip(soundOn: Bool, micOn: Bool, unlocked: Bool, sinceLastSame: Double) -> Skip? {')
    for x in R['gate']:
        w('                if %s { return .%s }' % (reasons[x][1].replace('soundOn == false', '!soundOn'), reasons[x][0]))
    w('                return nil')
    w('            }')
    w('        }')
    return types, L
