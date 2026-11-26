import type { T } from './i18n';
import type { Prompt } from './nui';
import { Trash } from './icons';

export function RemovePrompt({ prompt, t }: { prompt: Prompt; t: T }) {
  const percent = Math.round(Math.max(0, Math.min(100, prompt.progress * 100)));
  return (
    <div className="sk-hud" role="status">
      <div className="sk-hud-pill tp-prompt">
        <kbd className="sk-kbd">E</kbd>
        <span className="tp-prompt-icon"><Trash /></span>
        <span>{t('prompt_remove')}</span>
        <div className="tp-prompt-bar"><i style={{ width: `${percent}%` }} /></div>
      </div>
    </div>
  );
}
