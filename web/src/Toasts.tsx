import type { T } from './i18n';
import type { ToastKind } from './nui';
import { Bell, CheckCircle, Danger } from './icons';

// Own popups, only when the server has no notifications (Config.Notify).
export type ToastItem = { id: number; text: string; kind: ToastKind; out?: boolean };

const ICONS = { inform: Bell, success: CheckCircle, warning: Danger, error: Danger };

export function Toasts({ items, t }: { items: ToastItem[]; t: T }) {
  return (
    <div className="tp-toasts">
      {items.map(item => {
        const Icon = ICONS[item.kind] ?? Bell;
        return (
          <div key={item.id} className={`sk-card tp-toast ${item.kind}${item.out ? ' out' : ''}`} role="status">
            <span className="tp-toast-icon"><Icon /></span>
            <div className="tp-toast-text">
              <b>{t('title')}</b>
              <span className="sk-note">{item.text}</span>
            </div>
          </div>
        );
      })}
    </div>
  );
}
