import type { T } from './i18n';
import type { Hint } from './nui';
import { Ruler, Tape } from './icons';

// Live info while aiming: text on the scene with small pills, no card (docs/UI_STYLE.md).
function Key({ cap, label, off }: { cap: string; label: string; off?: boolean }) {
  return (
    <span className={off ? 'sk-hud-pill tp-key off' : 'sk-hud-pill tp-key'}>
      <kbd className="sk-kbd">{cap}</kbd>{label}
    </span>
  );
}

function status(hint: Hint, t: T) {
  if (!hint.aiming) return t(hint.moving ? 'hint_moving' : 'hint_no_target');
  if (hint.tooLong) return t('hint_too_long');
  if (hint.short) return t('hint_short');
  return t(hint.anchored ? 'hint_next' : 'hint_first');
}

export function PlaceHint({ hint, t }: { hint: Hint; t: T }) {
  const length = typeof hint.length === 'number' ? hint.length.toFixed(1) : '-';
  const bad = !hint.aiming || hint.tooLong || hint.short;
  return (
    <div className="sk-hud tp-hint" role="status">
      <div className="tp-hint-top">
        <small>{t('hint_title')}</small>
        <span className="sk-hud-pill tp-pill"><Tape />{hint.worn ? t('hint_worn', { style: hint.style }) : hint.style}</span>
        <span className={hint.tooLong ? 'sk-hud-pill tp-pill bad' : 'sk-hud-pill tp-pill'}>
          <Ruler />{t('hint_length', { length, max: hint.max })}
        </span>
        {typeof hint.roll === 'number' && (
          <span className={hint.short ? 'sk-hud-pill tp-pill bad' : 'sk-hud-pill tp-pill'}>
            <Tape />{t('hint_left', { metres: hint.roll.toFixed(1) })}
          </span>
        )}
      </div>
      <div className={bad ? 'tp-status bad' : 'tp-status'}>{status(hint, t)}</div>
      <div className="tp-keys">
        <Key cap="LMB" label={t(hint.anchored ? 'key_place' : 'key_anchor')} off={bad} />
        <Key cap="Backspace" label={t('key_undo')} off={!hint.undo} />
        <Key cap="G" label={t('key_style')} />
        <Key cap="H" label={t('key_worn')} off={!hint.worn} />
        <Key cap="RMB" label={t('key_stop')} />
      </div>
    </div>
  );
}
