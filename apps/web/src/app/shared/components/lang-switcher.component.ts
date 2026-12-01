import { Component, inject, signal, PLATFORM_ID } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { TranslocoService } from '@jsverse/transloco';

const LOCALES = [
  { code: 'en', label: 'EN', display: 'English' },
  { code: 'hi', label: 'HI', display: 'हिंदी' },
] as const;

type LangCode = (typeof LOCALES)[number]['code'];

@Component({
  selector: 'app-lang-switcher',
  standalone: true,
  template: `
    <div class="inline-flex items-center gap-0.5 rounded-lg bg-slate-100 border border-slate-200 p-0.5 text-[11px] font-medium">
      @for (locale of locales; track locale.code) {
        <button
          type="button"
          (click)="setLang(locale.code)"
          [title]="locale.display"
          [class]="activeLang() === locale.code
            ? 'px-2.5 py-1 rounded-md bg-white text-slate-900 font-semibold shadow-2xs transition-all cursor-pointer'
            : 'px-2.5 py-1 rounded-md text-slate-500 hover:text-slate-900 transition-all cursor-pointer'"
        >
          {{ locale.label }}
        </button>
      }
    </div>
  `,
})
export class LangSwitcherComponent {
  private readonly transloco = inject(TranslocoService);
  private readonly platformId = inject(PLATFORM_ID);

  readonly locales = LOCALES;
  readonly activeLang = signal<LangCode>('en');

  constructor() {
    if (isPlatformBrowser(this.platformId)) {
      const saved = localStorage.getItem('profilease_lang') as LangCode | null;
      const browser = navigator.language?.split('-')[0] as LangCode;
      const initial: LangCode =
        saved ?? (this.isSupported(browser) ? browser : 'en');
      this.activeLang.set(initial);
      this.transloco.setActiveLang(initial);
    }
  }

  setLang(code: LangCode): void {
    this.activeLang.set(code);
    this.transloco.setActiveLang(code);
    if (isPlatformBrowser(this.platformId)) {
      localStorage.setItem('profilease_lang', code);
    }
  }

  private isSupported(code: string): code is LangCode {
    return this.locales.some((l) => l.code === code);
  }
}
