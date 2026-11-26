import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import en from '../../locales/en.json';
import bg from '../../locales/bg.json';
import de from '../../locales/de.json';
import es from '../../locales/es.json';
import fr from '../../locales/fr.json';
import it from '../../locales/it.json';
import nl from '../../locales/nl.json';
import pl from '../../locales/pl.json';
import pt from '../../locales/pt.json';
import ru from '../../locales/ru.json';
import tr from '../../locales/tr.json';
import { registerDictionaries } from './i18n';
import { App } from './App';
import './kit/preferences.css';
import './kit/sleek.css';
import './styles/tape.css';

registerDictionaries({ en, bg, de, es, fr, it, nl, pl, pt, ru, tr });

// No page zoom (it blurs text in FiveM's browser): the picker card scales with transform (the player's /ui size).
createRoot(document.getElementById('root')!).render(<StrictMode><App /></StrictMode>);
