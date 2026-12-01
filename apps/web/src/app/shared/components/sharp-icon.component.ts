import { Component, computed, inject, input } from '@angular/core';
import { DomSanitizer, SafeHtml } from '@angular/platform-browser';
import {
  AlertTriangle,
  AtSign,
  Briefcase,
  Calendar,
  Camera,
  Check,
  ChevronDown,
  ChevronRight,
  ChevronUp,
  Clock,
  Code2,
  CreditCard,
  Dumbbell,
  ExternalLink,
  Globe,
  GraduationCap,
  Images,
  LayoutDashboard,
  LogOut,
  Mail,
  MapPin,
  Menu,
  MessageCircle,
  Phone,
  Plus,
  QrCode,
  Scissors,
  Search,
  Settings,
  Share2,
  Shield,
  Sparkles,
  Star,
  Stethoscope,
  Trash2,
  TrendingUp,
  User,
  Users,
  Video,
  Wrench,
  X,
  type IconNode,
} from 'lucide';

export type IconName =
  | 'calendar'
  | 'clock'
  | 'map-pin'
  | 'phone'
  | 'mail'
  | 'check'
  | 'x'
  | 'chevron-right'
  | 'chevron-down'
  | 'chevron-up'
  | 'globe'
  | 'user'
  | 'users'
  | 'shield'
  | 'plus'
  | 'trash'
  | 'alert'
  | 'external-link'
  | 'briefcase'
  | 'graduation'
  | 'stethoscope'
  | 'star'
  | 'search'
  | 'camera'
  | 'qr-code'
  | 'images'
  | 'dashboard'
  | 'settings'
  | 'sparkles'
  | 'credit-card'
  | 'log-out'
  | 'scissors'
  | 'dumbbell'
  | 'wrench'
  | 'trending-up'
  | 'menu'
  | 'linkedin'
  | 'twitter'
  | 'github'
  | 'instagram'
  | 'youtube'
  | 'facebook'
  | 'discord';

const LUCIDE_MAP: Record<IconName, IconNode> = {
  calendar: Calendar,
  clock: Clock,
  'map-pin': MapPin,
  phone: Phone,
  mail: Mail,
  check: Check,
  x: X,
  'chevron-right': ChevronRight,
  'chevron-down': ChevronDown,
  'chevron-up': ChevronUp,
  globe: Globe,
  user: User,
  users: Users,
  shield: Shield,
  plus: Plus,
  trash: Trash2,
  alert: AlertTriangle,
  'external-link': ExternalLink,
  briefcase: Briefcase,
  graduation: GraduationCap,
  stethoscope: Stethoscope,
  star: Star,
  search: Search,
  camera: Camera,
  'qr-code': QrCode,
  images: Images,
  dashboard: LayoutDashboard,
  settings: Settings,
  sparkles: Sparkles,
  'credit-card': CreditCard,
  'log-out': LogOut,
  scissors: Scissors,
  dumbbell: Dumbbell,
  wrench: Wrench,
  'trending-up': TrendingUp,
  menu: Menu,
  linkedin: Share2,
  twitter: AtSign,
  github: Code2,
  instagram: Camera,
  youtube: Video,
  facebook: Globe,
  discord: MessageCircle,
};

function renderIconNode(node: IconNode): string {
  const children = node
    .map(([tag, attrs]) => {
      const attrStr = Object.entries(attrs)
        .map(([k, v]) => `${k}="${String(v)}"`)
        .join(' ');
      return `<${tag} ${attrStr}/>`;
    })
    .join('');
  return `<svg class="w-full h-full" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${children}</svg>`;
}

@Component({
  selector: 'app-sharp-icon',
  template: `
    <span
      class="inline-flex items-center justify-center shrink-0"
      [class]="customClass()"
      [innerHTML]="svgHtml()"
      aria-hidden="true"
    ></span>
  `,
})
export class SharpIconComponent {
  private readonly sanitizer = inject(DomSanitizer);

  readonly name = input.required<IconName | (string & {})>();
  readonly customClass = input<string>('w-4 h-4');

  readonly svgHtml = computed<SafeHtml>(() => {
    const node = LUCIDE_MAP[this.name() as IconName] || Globe;
    return this.sanitizer.bypassSecurityTrustHtml(renderIconNode(node));
  });
}
