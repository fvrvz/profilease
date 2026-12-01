import { Component, computed, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { GalleryItem, getPlanCapabilities } from '@profilease/types';
import { ClientAuthService } from '@service/client-auth.service';
import { ToastService } from '@service/toast.service';
import { compressImageFile } from '../../core/utils/image-compression';
import { getProfessionMeta } from '../../core/utils/profession-presets';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';

@Component({
  selector: 'app-portal-gallery',
  standalone: true,
  imports: [CommonModule, FormsModule, SharpIconComponent, SharpButtonComponent],
  template: `
    <div class="space-y-6 pf-animate-in">
      <!-- Header -->
      <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-5">
        <div>
          <span class="text-xs font-medium text-zinc-500">Work &amp; Space Showcase</span>
          <h1 class="text-2xl font-bold tracking-tight text-zinc-900 mt-0.5">
            Photo Gallery
          </h1>
          <p class="text-xs text-zinc-500 mt-1">
            Upload photos of your work, studio, clinic, or products. Images are automatically compressed in high quality before saving.
          </p>
        </div>

        <div class="flex items-center gap-3 shrink-0">
          <span class="px-3 py-1.5 rounded-full bg-zinc-100 text-zinc-700 text-xs font-medium">
            {{ items().length }} / {{ maxLimitLabel() }} photos
          </span>
          <label
            class="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-blue-600 hover:bg-blue-700 text-white text-xs font-medium cursor-pointer transition-all active:scale-[0.98]"
            [class.opacity-50]="isUploading() || atLimit()"
            [class.pointer-events-none]="isUploading() || atLimit()"
          >
            <app-sharp-icon name="plus" customClass="w-3.5 h-3.5" />
            <span>{{ isUploading() ? 'Compressing & Uploading…' : 'Upload Photos' }}</span>
            <input
              type="file"
              accept="image/*"
              multiple
              class="hidden"
              [disabled]="isUploading() || atLimit()"
              (change)="onFilesSelected($event)"
            />
          </label>
        </div>
      </div>

      <!-- Category / Caption Quick Defaults -->
      <div class="bg-white border border-slate-200 rounded-xl p-4 shadow-xs flex flex-col sm:flex-row sm:items-center gap-3">
        <div class="flex-1">
          <label class="block text-[11px] font-medium text-zinc-500 mb-1">Default Category for New Uploads</label>
          <input
            type="text"
            [ngModel]="defaultCategory()"
            (ngModelChange)="defaultCategory.set($event)"
            [placeholder]="professionMeta().galleryDefaultCategory"
            class="w-full px-3 py-2 text-xs rounded-lg border border-slate-200 bg-zinc-50 focus:bg-white focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
          />
        </div>
        <div class="text-xs text-zinc-500 sm:max-w-xs">
          Tip: Add clear titles like <em>"Fade &amp; Beard Trim"</em> or <em>"Consultation Suite"</em> so visitors can filter your showcase.
        </div>
      </div>

      <!-- Gallery Grid -->
      @if (items().length === 0) {
        <div class="bg-white border border-dashed border-zinc-300 rounded-xl p-12 text-center">
          <div class="w-12 h-12 rounded-full bg-zinc-100 text-zinc-600 flex items-center justify-center mx-auto mb-3">
            <app-sharp-icon name="star" customClass="w-5 h-5" />
          </div>
          <h3 class="text-sm font-semibold text-zinc-900">No showcase photos yet</h3>
          <p class="text-xs text-zinc-500 mt-1 max-w-sm mx-auto">
            Upload photos of your work, space, before-and-after results, or equipment to build instant trust with visitors.
          </p>
        </div>
      } @else {
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
          @for (item of items(); track item.id; let idx = $index) {
            <div class="bg-white border border-slate-200 rounded-xl overflow-hidden shadow-xs flex flex-col group">
              <div class="relative aspect-[4/3] bg-zinc-100 overflow-hidden">
                <img
                  [src]="item.imageUrl"
                  [alt]="item.title || 'Gallery photo'"
                  class="w-full h-full object-cover transition-transform duration-300 group-hover:scale-[1.03]"
                />
                <span class="absolute top-2.5 left-2.5 px-2.5 py-1 rounded-full bg-zinc-900/80 text-white text-[10px] font-medium backdrop-blur-xs">
                  {{ item.category || 'Showcase' }}
                </span>
                <button
                  type="button"
                  (click)="removeItem(item.id)"
                  title="Remove photo"
                  class="absolute top-2.5 right-2.5 w-8 h-8 rounded-full bg-white/90 hover:bg-red-600 text-zinc-700 hover:text-white flex items-center justify-center shadow-xs transition-colors cursor-pointer"
                >
                  <app-sharp-icon name="trash" customClass="w-3.5 h-3.5" />
                </button>
              </div>

              <div class="p-4 space-y-2.5 flex-1 flex flex-col justify-between">
                <div class="space-y-2">
                  <input
                    type="text"
                    [ngModel]="item.title"
                    (ngModelChange)="updateItemField(item.id, 'title', $event)"
                    placeholder="Photo title (e.g. Classic Taper)"
                    class="w-full px-2.5 py-1.5 text-xs font-medium rounded-lg border border-slate-200 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
                  />
                  <input
                    type="text"
                    [ngModel]="item.category"
                    (ngModelChange)="updateItemField(item.id, 'category', $event)"
                    placeholder="Category"
                    class="w-full px-2.5 py-1.5 text-[11px] text-zinc-600 rounded-lg border border-slate-200 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
                  />
                  <textarea
                    rows="2"
                    [ngModel]="item.caption"
                    (ngModelChange)="updateItemField(item.id, 'caption', $event)"
                    placeholder="Short caption..."
                    class="w-full px-2.5 py-1.5 text-xs text-zinc-600 rounded-lg border border-slate-200 focus:outline-none focus:ring-2 focus:ring-zinc-900/15 resize-none"
                  ></textarea>
                </div>
              </div>
            </div>
          }
        </div>

        <div class="flex justify-end pt-2">
          <app-sharp-button [loading]="isSaving()" (btnClick)="saveGallery()">
            Save Gallery Details
          </app-sharp-button>
        </div>
      }
    </div>
  `,
})
export class PortalGalleryComponent {
  private readonly clientAuth = inject(ClientAuthService);
  private readonly http = inject(HttpClient);
  private readonly toast = inject(ToastService);

  readonly currentProfile = this.clientAuth.currentProfile;
  readonly isUploading = signal(false);
  readonly isSaving = signal(false);
  readonly items = signal<GalleryItem[]>([...(this.currentProfile()?.gallery || [])]);

  readonly professionMeta = computed(() => getProfessionMeta(this.currentProfile()?.profession));
  readonly defaultCategory = signal<string>(this.professionMeta().galleryDefaultCategory);

  readonly maxLimit = computed(() => getPlanCapabilities(this.currentProfile()?.subscriptionPlan).maxGalleryImages);
  readonly maxLimitLabel = computed(() => (this.maxLimit() === null ? 'Unlimited' : String(this.maxLimit())));
  readonly atLimit = computed(() => {
    const limit = this.maxLimit();
    return limit !== null && this.items().length >= limit;
  });

  async onFilesSelected(event: Event): Promise<void> {
    const input = event.target as HTMLInputElement;
    const files = Array.from(input.files || []);
    input.value = '';
    if (files.length === 0) return;

    const limit = this.maxLimit();
    const remaining = limit === null ? files.length : Math.max(0, limit - this.items().length);
    if (remaining <= 0) {
      this.toast.showError(`Gallery limit (${limit}) reached for your current plan.`);
      return;
    }

    const batch = files.slice(0, remaining);
    this.isUploading.set(true);

    try {
      const uploaded: GalleryItem[] = [];
      for (const file of batch) {
        const compressed = await compressImageFile(file, { maxDimension: 1600, quality: 0.85 });
        const res = await firstValueFrom(
          this.http.post<{ url: string; key: string }>('/api/upload', {
            imageBase64: compressed.base64,
            filename: file.name,
            mimeType: compressed.mimeType,
            folder: 'gallery',
          })
        );
        uploaded.push({
          id: `gal-${Date.now()}-${Math.random().toString(36).substring(2, 7)}`,
          imageUrl: res.url,
          storageKey: res.key,
          title: file.name.replace(/\.[^/.]+$/, '').replace(/[-_]/g, ' '),
          caption: '',
          category: this.defaultCategory().trim() || this.professionMeta().galleryDefaultCategory,
          sortOrder: this.items().length + uploaded.length,
        });
      }

      const next = [...this.items(), ...uploaded];
      this.items.set(next);
      await this.persistGallery(next);
      this.toast.showSuccess(`Uploaded ${uploaded.length} compressed photo(s).`);
    } catch (err) {
      this.toast.showError(err instanceof Error ? err.message : 'Failed to upload gallery image.');
    } finally {
      this.isUploading.set(false);
    }
  }

  updateItemField(id: string, field: 'title' | 'caption' | 'category', value: string): void {
    this.items.update((list) =>
      list.map((item) => (item.id === id ? { ...item, [field]: value } : item))
    );
  }

  async removeItem(id: string): Promise<void> {
    const next = this.items().filter((item) => item.id !== id);
    this.items.set(next);
    await this.persistGallery(next);
    this.toast.showSuccess('Photo removed from gallery.');
  }

  async saveGallery(): Promise<void> {
    this.isSaving.set(true);
    try {
      await this.persistGallery(this.items());
      this.toast.showSuccess('Gallery saved.');
    } catch (err) {
      this.toast.showError(err instanceof Error ? err.message : 'Failed to save gallery.');
    } finally {
      this.isSaving.set(false);
    }
  }

  private async persistGallery(next: GalleryItem[]): Promise<void> {
    await firstValueFrom(
      this.clientAuth.updateProfile({
        gallery: next.map((item, idx) => ({ ...item, sortOrder: idx })),
      } as Record<string, unknown>)
    );
  }
}
