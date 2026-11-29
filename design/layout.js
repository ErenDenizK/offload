/* Named layout gaps, measured on the rendered prototype (called by design/extract.js).
   Each gap is named by the two things it separates. `measured` is the distance between their boxes in the rendered
   page (pt); `set` is what the CSS sets for it (the later box's margin + the earlier box's margin, or the parent's gap
   in a flex/grid container), when the two are siblings. Native layout uses `set` where there is one (text line boxes
   are rebuilt by TextRole, so a measured 8.1 between two lines is the 8 the CSS sets); `measured` otherwise.
   Axis y: b.top − a.bottom. Axis x: b.left − a.right. Inset: a contains b (y: b.top − a.top, x: b.left − a.left,
   r: a.right − b.right, b: a.bottom − b.bottom). A negative value is an overlap (plates sliding under). */
const R = '.sh-phone .oli';
const GAPS = {
  home: {
    'header.dateToSentence': ['.o-date', '.o-sentence', 'y'],
    'header.sentenceToSub': ['.o-sentence', '.o-sub', 'y'],
    'header.subToDayLine': ['.o-sub', '.o-day', 'y'],
    'home.dayLineToStrip': ['.o-day', '.o-dl', 'y'],
    'strip.labelToBox': ['.o-dl-label', '.o-dl-box', 'y'],
    'strip.boxToView': ['.o-dl-box', '.o-dl-view', 'inset-y'],
    'strip.boxToTrack': ['.o-dl-box', '.o-dl-track', 'inset-x'],
    'strip.cardToCard': ['.o-dl-card:nth-child(1)', '.o-dl-card:nth-child(2)', 'x'],
    'strip.viewToBar': ['.o-dl-view', '.o-dl-bar', 'y'],
    'strip.barToBoxEnd': ['.o-dl-box', '.o-dl-bar', 'inset-b'],
    'home.stripToToday': ['.o-dl', '.o-today', 'y'],
    'today.labelToFirst': ['.o-today>.o-label', '.o-today>.o-label+*', 'y'],
    'today.rowToRow': ['.o-today>[data-k="share:fizik"]', '.o-today>[data-k="share:fizik"]+*', 'y'],
    'today.workToRow': ['.o-today>.o-pinned', '.o-today>.o-pinned+*', 'y'],
    // a closed group's back plates hang below it (box-shadow offsets); its margin keeps the next row clear of them
    'today.groupToRow': ['.o-today>.o-stack:not(.is-open)', '.o-today>.o-stack:not(.is-open)+*', 'y'],
    'work.backToShare': ['.o-work-back', '.o-pinned>.o-share', 'y'],
    'work.backToTitle': ['.o-work-back', '.o-work-title', 'inset-x'],
    'work.titleToDays': ['.o-work-title', '.o-work-days', 'y'],
    'work.titleToLeaf': ['.o-work-title', '.o-work-back .o-due.is-small', 'x'],
    'work.dayToDay': ['.o-wd:nth-child(1)', '.o-wd:nth-child(2)', 'x'],
    'row.markToBody': ['.o-today>.o-small:not(.is-quiet) .o-mark', '.o-today>.o-small:not(.is-quiet) .o-thing-body', 'x'],
    'row.titleToMeta': ['.o-today>.o-small:not(.is-quiet) .o-thing-title', '.o-today>.o-small:not(.is-quiet) .o-thing-meta', 'y'],
    'row.bodyToMain': ['.o-today>.o-small:not(.is-quiet) .o-thing-body', '.o-today>.o-small:not(.is-quiet) .o-thing-main', 'inset-y'],
    'row.hourToLeaf': ['.o-today .o-due:not(.is-small) .o-due-hr', '.o-today .o-due:not(.is-small) .o-leaf', 'x'],
    'row.leafToEnd': ['.o-today>.o-small:not(.is-quiet)', '.o-today>.o-small:not(.is-quiet) .o-leaf', 'inset-r'],
    'group.signToHead': ['.o-today>.o-stack .o-stack-sign', '.o-today>.o-stack .o-stack-head', 'x'],
    'group.titleToSign': ['.o-today>.o-stack .o-stack-title', '.o-today>.o-stack .o-stack-sign', 'inset-x'],
    'group.countToEnd': ['.o-today>.o-stack .o-stack-title', '.o-today>.o-stack .o-stack-count', 'inset-r']
  },
  opened: {
    'group.titleToInner': ['.o-stack.is-open .o-stack-title', '.o-stack.is-open .o-stack-inner', 'y'],
    'group.pieceToPiece': ['.o-stack.is-open .o-stack-inner>:nth-child(1)', '.o-stack.is-open .o-stack-inner>:nth-child(2)', 'y'],
    'group.innerToPiece': ['.o-stack.is-open .o-stack-inner', '.o-stack.is-open .o-stack-inner>:nth-child(1)', 'inset-x'],
    'work.openBackToShare': ['.o-work.is-open .o-work-back', '.o-work.is-open>.o-thing', 'y']
  },
  pop: {
    'pop.cardToTalk': ['.o-pop-card', '.o-pop-talk', 'y'],
    'pop.botSlotToBody': ['.o-pop-botslot', '.o-pop-talk-body', 'x'],
    'pop.sayToMenu': ['.o-pop .o-say', '.o-pop .o-menu', 'y'],
    'menu.partToPart': ['.o-pop .o-menu-part:nth-child(1)', '.o-pop .o-menu-part:nth-child(2)', 'y'],
    'menu.menuToOr': ['.o-pop .o-menu', '.o-pop .o-menu-or', 'y']
  }
};

async function measure(page, group) {
  return page.evaluate(([spec, R]) => {
    const root = document.querySelector(R), out = {};
    const vis = sel => [...root.querySelectorAll(sel)].find(x => { const b = x.getBoundingClientRect(); return b.width > 0 && b.height > 0; }) || null;
    const r1 = v => Math.round(v * 10) / 10;
    for (const [name, [sa, sb, axis]] of Object.entries(spec)) {
      const a = vis(sa), b = vis(sb);
      if (!a || !b) { out[name] = null; continue; }
      const A = a.getBoundingClientRect(), B = b.getBoundingClientRect();
      const measured = {y: B.top - A.bottom, x: B.left - A.right, 'inset-y': B.top - A.top, 'inset-x': B.left - A.left, 'inset-r': A.right - B.right, 'inset-b': A.bottom - B.bottom}[axis];
      let set = null, by = null;
      const ca = getComputedStyle(a), cb = getComputedStyle(b);
      if (a.parentElement === b.parentElement && (axis === 'x' || axis === 'y')) {
        const p = getComputedStyle(a.parentElement), flex = /flex|grid/.test(p.display);
        const gap = parseFloat(axis === 'y' ? p.rowGap : p.columnGap) || 0;
        const ma = parseFloat(axis === 'y' ? ca.marginBottom : ca.marginRight) || 0, mb = parseFloat(axis === 'y' ? cb.marginTop : cb.marginLeft) || 0;
        set = flex ? gap + ma + mb : axis === 'y' ? Math.max(ma, mb, 0) + Math.min(ma, mb, 0) : ma + mb;
        by = flex ? `parent ${axis === 'y' ? 'row' : 'column'}-gap ${gap}${ma || mb ? ` + margins ${ma}/${mb}` : ''}` : `margins ${ma}/${mb}`;
        if (Math.abs(set - measured) > 1.5) { set = null; by = 'not the box rule: positioned or transformed (measured is used)'; }
      } else if (axis.startsWith('inset') && b.parentElement === a) {
        const k = {'inset-y': 'paddingTop', 'inset-x': 'paddingLeft', 'inset-r': 'paddingRight', 'inset-b': 'paddingBottom'}[axis];
        const pad = parseFloat(ca[k]) || 0;
        if (Math.abs(pad - measured) <= 1.5) { set = pad; by = 'padding'; }
      }
      out[name] = {a: sa, b: sb, axis, measured: r1(measured), set: set == null ? null : r1(set), by};
    }
    return out;
  }, [GAPS[group], R]);
}

module.exports = {GAPS, measure};
