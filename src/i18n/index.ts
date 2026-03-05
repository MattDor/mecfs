import de from './de.json';
import en from './en.json';

const translations = { de, en } as const;

export type Locale = keyof typeof translations;
export type TranslationKey = keyof typeof de;

export const defaultLocale: Locale = 'de';
export const locales: Locale[] = ['de', 'en'];

export function t(locale: Locale): typeof de {
  return translations[locale] ?? translations[defaultLocale];
}

export function getLocaleFromUrl(url: URL): Locale {
  const [, lang] = url.pathname.split('/');
  if (lang && lang in translations) {
    return lang as Locale;
  }
  return defaultLocale;
}

export function getLocalizedPath(path: string, locale: Locale): string {
  // Remove leading locale prefix if present
  const cleaned = path.replace(/^\/(de|en)/, '');
  return `/${locale}${cleaned || '/'}`;
}
