import { useEffect, useMemo, useRef, useState } from 'react';
import { useCorePreferences } from './kit/useCorePreferences';
import { translator } from './i18n';
import { post, type Hint, type Picker, type Prompt, type ToastKind } from './nui';
import { PlaceHint } from './PlaceHint';
import { RemovePrompt } from './RemovePrompt';
import { StylePicker } from './StylePicker';
import { Toasts, type ToastItem } from './Toasts';

type Message = { action?: string; data?: unknown; locale?: unknown };

const TOAST_MS = 5000;
const TOAST_FADE_MS = 300;
const MAX_TOASTS = 3;
// The player's /ui size (dqrkuss_lib, when it runs). Without it everything stays at normal size.
const SCALES: Record<string, number> = { small: 0.9, normal: 1, large: 1.15 };

export function App() {
  useCorePreferences(); // the player's theme colour (data-core-theme); gold without it
  const [locale, setLocale] = useState('en');
  const [scale, setScale] = useState(1);
  const [hint, setHint] = useState<Hint | null>(null);
  const [prompt, setPrompt] = useState<Prompt | null>(null);
  const [picker, setPicker] = useState<Picker | null>(null);
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const nextToast = useRef(0);
  const t = useMemo(() => translator(locale), [locale]);

  const addToast = (text: string, kind: ToastKind) => {
    const id = ++nextToast.current;
    setToasts(list => [...list, { id, text, kind }].slice(-MAX_TOASTS));
    window.setTimeout(() => setToasts(list => list.map(item => (item.id === id ? { ...item, out: true } : item))), TOAST_MS);
    window.setTimeout(() => setToasts(list => list.filter(item => item.id !== id)), TOAST_MS + TOAST_FADE_MS);
  };

  useEffect(() => {
    const takeScale = (value: unknown) => {
      if (typeof value === 'string' && SCALES[value]) setScale(SCALES[value]);
    };
    const onMessage = (e: MessageEvent<Message>) => {
      const { action, data, locale: messageLocale } = e.data ?? {};
      if (typeof messageLocale === 'string') setLocale(messageLocale);
      const object = data && typeof data === 'object' ? data : null;

      if (action === 'hint') {
        setHint(object as Hint | null);
      } else if (action === 'prompt') {
        setPrompt(object as Prompt | null);
      } else if (action === 'picker' && object) {
        takeScale((object as { scale?: unknown }).scale);
        setPicker(object as Picker);
      } else if (action === 'pickerClose') {
        setPicker(null);
      } else if (action === 'toast' && object) {
        const d = object as { text?: unknown; kind?: ToastKind };
        if (typeof d.text === 'string') addToast(d.text, d.kind ?? 'inform');
      } else if (action === 'dqrkuss:preferences' && object) {
        takeScale((object as { scale?: unknown }).scale);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') void post('close');
    };
    window.addEventListener('message', onMessage);
    window.addEventListener('keydown', onKey);
    return () => {
      window.removeEventListener('message', onMessage);
      window.removeEventListener('keydown', onKey);
    };
  }, []);

  return (
    <div className="sk tp-root">
      <Toasts items={toasts} t={t} />
      <div className="tp-bottom">
        {prompt && <RemovePrompt prompt={prompt} t={t} />}
        {hint && <PlaceHint hint={hint} t={t} />}
      </div>
      {picker && <StylePicker picker={picker} scale={scale} t={t} />}
    </div>
  );
}
