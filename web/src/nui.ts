export const inGame = typeof window.GetParentResourceName === 'function';
export const RES = inGame ? window.GetParentResourceName!() : 'dqrkuss_tape_lite';

export type ToastKind = 'inform' | 'success' | 'warning' | 'error';
export type Reply = { ok: boolean; err?: string };

// client/place.lua showHint
export type Hint = {
  anchored: boolean;
  aiming: boolean;
  length?: number;
  max: number;
  tooLong?: boolean;
  roll?: number; // metres left on the player's rolls; none when placing takes no tape
  short?: boolean; // the aimed piece is longer than what is left
  undo: boolean;
  style: string;
  worn?: boolean;
  moving?: boolean;
};
// client/picker.lua OpenPicker
export type Style = { name: string; label: string; image: string };
export type Picker = { current: string; styles: Style[] };
// client/remove.lua prompt
export type Prompt = { progress: number };

export async function post(name: string, data: unknown = {}): Promise<Reply> {
  if (!inGame) return { ok: true };
  try {
    const res = await fetch(`https://${RES}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(data),
    });
    return (await res.json()) as Reply;
  } catch {
    return { ok: false, err: 'busy' };
  }
}
