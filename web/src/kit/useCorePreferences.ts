import { useSyncExternalStore } from 'react';

// The languages lib ships (picker order). A server may allow others too (Config.AllowedLocales + locales/<code>.json):
// any two-letter code is accepted.
export const LOCALES = ['en', 'bg', 'de', 'fr', 'es', 'pt', 'pl', 'nl', 'tr', 'it', 'ru'];
export type Locale = string;
export const isLocale = (value: unknown): value is Locale => typeof value === 'string' && /^[a-z]{2}$/.test(value);
export type CorePreferences = Readonly<{
  theme: 'gold' | 'blue' | 'crimson' | 'emerald' | 'violet';
  locale: Locale;
}>;
const themes = ['gold', 'blue', 'crimson', 'emerald', 'violet'];
const cacheKey = 'dqrkuss:corePreferences';
let preferences: CorePreferences = { theme: 'gold', locale: 'en' };
const listeners = new Set<() => void>();
let revision = 0;
let loadingScreen = false;
let pending: Promise<void> | undefined;

// Money, distance and speed units (dqrkuss_lib Config.Units), sent with the preferences; formatMoney /
// formatDistance / formatSpeed in ./i18n and the {x|money} {x|dist} {x|speed} placeholders use them.
export type Units = Readonly<{
  currency: Readonly<{ symbol: string; position: 'before' | 'after'; space: boolean; decimals: number; thousands: string; decimal: string }>;
  distance: 'km' | 'mi';
  speed: 'kmh' | 'mph';
}>;
export const DEFAULT_UNITS: Units = { currency: { symbol: '$', position: 'before', space: false, decimals: 0, thousands: ',', decimal: '.' }, distance: 'km', speed: 'kmh' };
const text = (v: unknown, min: number, max: number) => typeof v === 'string' && v.length >= min && v.length <= max;
export function cleanUnits(raw: unknown): Units {
  const r = (raw && typeof raw === 'object' ? raw : {}) as Record<string, unknown>;
  const c = (r.currency && typeof r.currency === 'object' ? r.currency : {}) as Record<string, unknown>;
  const d = DEFAULT_UNITS.currency;
  const decimals = typeof c.decimals === 'number' && Number.isInteger(c.decimals) && c.decimals >= 0 && c.decimals <= 3 ? c.decimals : d.decimals;
  return {
    currency: {
      symbol: text(c.symbol, 1, 12) ? c.symbol as string : d.symbol,
      position: c.position === 'after' ? 'after' : 'before',
      space: typeof c.space === 'boolean' ? c.space : d.space,
      decimals,
      thousands: text(c.thousands, 0, 4) ? c.thousands as string : d.thousands,
      decimal: text(c.decimal, 1, 4) ? c.decimal as string : d.decimal
    },
    distance: r.distance === 'mi' ? 'mi' : 'km',
    speed: r.speed === 'mph' ? 'mph' : 'kmh'
  };
}
let units: Units = DEFAULT_UNITS;
export const getUnits = () => units;

function accept(value: (Partial<CorePreferences> & { units?: unknown }) | undefined, cache = true) {
  if (!value || typeof value !== 'object') return;
  const nextUnits = value.units && typeof value.units === 'object' ? cleanUnits(value.units) : units;
  const unitsChanged = JSON.stringify(nextUnits) !== JSON.stringify(units);
  units = nextUnits;
  const next: CorePreferences = {
    theme: themes.includes(value.theme || '') ? value.theme! : preferences.theme,
    locale: isLocale(value.locale) ? value.locale : preferences.locale
  };
  document.documentElement.dataset.theme = next.theme;
  document.documentElement.dataset.coreTheme = next.theme;
  document.documentElement.dataset.palette = ({ blue: 'cobalt', emerald: 'toxic' } as Record<string, string>)[next.theme] || next.theme;
  document.documentElement.lang = next.locale;
  // This is a read-only mirror of Core messages, not a separate preference editor.
  if (cache) { try { localStorage.setItem(cacheKey, JSON.stringify({ ...next, units })); } catch {} }
  if (next.theme === preferences.theme && next.locale === preferences.locale && !unitsChanged) return;
  preferences = next;
  listeners.forEach(listener => listener());
}
try { accept(JSON.parse(localStorage.getItem(cacheKey) || 'null'), false); } catch {}

export const getCorePreferences = () => preferences;
export function resolveLocalizedText(value: unknown, locale: CorePreferences['locale'], fallback = ''): string {
  if (typeof value === 'string' || typeof value === 'number') return String(value);
  if (!value || typeof value !== 'object') return fallback;
  const localized = value as Record<string, unknown>;
  const selected = localized[locale] ?? localized.en ?? localized.bg;
  return typeof selected === 'string' || typeof selected === 'number' ? String(selected) : fallback;
}
export function refreshCorePreferences(): Promise<void> {
  const parent = (window as Window & { GetParentResourceName?: () => string }).GetParentResourceName;
  if (loadingScreen || !parent) return Promise.resolve();
  if (pending) return pending;
  const requestedAt = revision;
  pending = fetch(`https://${parent()}/dqrkussPreferences`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}'
  }).then(response => response.json()).then(value => {
    if (revision === requestedAt) accept(value);
  }).catch(() => {}).finally(() => { pending = undefined; });
  return pending;
}
window.addEventListener('message', event => {
  const message = event.data;
  if (!message || typeof message !== 'object') return;
  if (message.action === 'dqrkuss:preferences' || message.eventName === 'dqrkuss:preferences') {
    revision++;
    accept(message.data || message.preferences);
  } else if (['open', 'openGang', 'openAdmin', 'selector:open'].includes(message.action)
    || (message.action === 'pause:setVisible' && message.visible)) {
    void refreshCorePreferences();
  }
});
function subscribe(listener: () => void) {
  listeners.add(listener);
  void refreshCorePreferences();
  return () => { listeners.delete(listener); };
}
export function useCorePreferences(isLoadingScreen = false): CorePreferences {
  loadingScreen = isLoadingScreen;
  return useSyncExternalStore(subscribe, getCorePreferences, getCorePreferences);
}
