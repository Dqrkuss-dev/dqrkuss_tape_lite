import type { T } from './i18n';
import { post, type Picker } from './nui';
import { CheckCircle, Close, Tape } from './icons';

export function StylePicker({ picker, scale, t }: { picker: Picker; scale: number; t: T }) {
  return (
    <div className="tp-stage">
      <section className="sk-card tp-card" style={{ ['--scale' as string]: String(scale) }}>
        <header className="sk-head">
          <div className="sk-icon tp-head-icon"><Tape size={34} /></div>
          <div className="sk-title">{t('picker_title')}<small>{t('picker_hint')}</small></div>
          <button type="button" className="sk-close" title={t('btn_close')} aria-label={t('btn_close')} onClick={() => void post('close')}>
            <Close />
          </button>
        </header>
        <div className="sk-options tp-options">
          {picker.styles.map(style => {
            const on = style.name === picker.current;
            return (
              <button type="button" key={style.name} className={on ? 'sk-option tp-option on' : 'sk-option tp-option'}
                aria-pressed={on} onClick={() => void post('pick', { name: style.name })}>
                <span className="tp-swatch" style={{ backgroundImage: `url("${style.image}")` }} />
                <span className="tp-name">
                  <b>{style.label}</b>
                  {on && <CheckCircle />}
                </span>
              </button>
            );
          })}
        </div>
      </section>
    </div>
  );
}
