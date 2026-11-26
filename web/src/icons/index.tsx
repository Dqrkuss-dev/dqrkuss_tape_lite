// Own icons, drawn for this script (flat PNGs, transparent background). No third-party icon set.
import tapePng from './tape.png';
import closePng from './close.png';
import bellPng from './bell.png';
import checkPng from './check.png';
import dangerPng from './danger.png';
import rulerPng from './ruler.png';
import trashPng from './trash.png';

type Props = { size?: number | string };
const icon = (src: string, fallback: number | string = '1em') => function Icon({ size = fallback }: Props) {
  const px = typeof size === 'number' ? `${size}px` : size;
  return <img className="tp-ico" src={src} alt="" aria-hidden="true" draggable={false} style={{ display: 'block', width: px, height: px, objectFit: 'contain' }} />;
};

export const Close = icon(closePng);
export const Bell = icon(bellPng);
export const CheckCircle = icon(checkPng);
export const Danger = icon(dangerPng);
export const Ruler = icon(rulerPng);
export const Trash = icon(trashPng);
export const Tape = icon(tapePng, '1.25em');
