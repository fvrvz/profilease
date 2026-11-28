import { Injectable, signal } from '@angular/core';

export type SupportTopic =
  | 'Domain Options & Pricing'
  | 'Custom Setup / Managed WhatsApp'
  | 'Billing / UPI Verification'
  | 'General Support';

@Injectable({ providedIn: 'root' })
export class SupportModalService {
  readonly isOpen = signal<boolean>(false);
  readonly topic = signal<SupportTopic>('Domain Options & Pricing');

  open(topic: SupportTopic = 'Domain Options & Pricing'): void {
    this.topic.set(topic);
    this.isOpen.set(true);
  }

  close(): void {
    this.isOpen.set(false);
  }
}
