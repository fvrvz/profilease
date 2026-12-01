import { Component, inject } from '@angular/core';
import { ToastService } from '@service/toast.service';

@Component({
  selector: 'app-feedback-overlay',
  standalone: true,
  template: `
    <!-- Global Loading / Saving Progress Modal -->
    @if (toast.isBusy()) {
      <div
        class="fixed inset-0 z-[110] bg-slate-950/40 backdrop-blur-xs flex items-center justify-center p-4"
        role="status"
        aria-live="polite"
      >
        <div class="bg-white border border-slate-200 px-6 py-5 shadow-xl rounded-2xl flex items-center gap-4 max-w-sm w-full pf-scale-in">
          <span class="w-5 h-5 rounded-full border-2 border-blue-600 border-t-transparent animate-spin shrink-0"></span>
          <div>
            <span class="text-[11px] font-medium text-slate-500 block">
              Processing
            </span>
            <p class="text-xs font-semibold text-slate-900 mt-0.5">
              {{ toast.busyMessage() }}
            </p>
          </div>
        </div>
      </div>
    }

    <!-- Global Toast Stack -->
    @if (toast.toasts().length > 0) {
      <div class="fixed bottom-5 right-5 z-[120] flex flex-col gap-2.5 max-w-sm w-[calc(100vw-2.5rem)] pointer-events-none">
        @for (item of toast.toasts(); track item.id) {
          <div
            class="pointer-events-auto bg-white border border-slate-200 p-4 shadow-lg rounded-2xl flex items-start justify-between gap-3 text-xs pf-animate-in"
            [class.border-l-4]="true"
            [class.border-l-emerald-500]="item.type === 'success'"
            [class.border-l-rose-500]="item.type === 'error'"
            [class.border-l-blue-500]="item.type === 'info'"
          >
            <div class="flex items-start gap-2.5">
              <span
                class="font-semibold capitalize text-[11px] px-2.5 py-0.5 rounded-full border shrink-0"
                [class.bg-emerald-50]="item.type === 'success'"
                [class.text-emerald-700]="item.type === 'success'"
                [class.border-emerald-200]="item.type === 'success'"
                [class.bg-rose-50]="item.type === 'error'"
                [class.text-rose-700]="item.type === 'error'"
                [class.border-rose-200]="item.type === 'error'"
                [class.bg-blue-50]="item.type === 'info'"
                [class.text-blue-700]="item.type === 'info'"
                [class.border-blue-200]="item.type === 'info'"
              >
                {{ item.type }}
              </span>
              <span class="text-slate-800 leading-relaxed pt-0.5">{{ item.message }}</span>
            </div>
            <button
              type="button"
              (click)="toast.dismiss(item.id)"
              aria-label="Dismiss notification"
              class="text-slate-400 hover:text-slate-800 font-semibold text-xs px-1.5 py-0.5 rounded-md hover:bg-slate-100 cursor-pointer shrink-0 transition-colors"
            >
              ✕
            </button>
          </div>
        }
      </div>
    }
  `,
})
export class FeedbackOverlayComponent {
  protected readonly toast = inject(ToastService);
}
