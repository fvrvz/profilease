import {
  Component,
  ElementRef,
  PLATFORM_ID,
  ViewChild,
  effect,
  inject,
  input,
  OnDestroy,
} from '@angular/core';
import { CommonModule, isPlatformBrowser } from '@angular/common';
import {
  Chart,
  LineController,
  LineElement,
  PointElement,
  BarController,
  BarElement,
  DoughnutController,
  ArcElement,
  CategoryScale,
  LinearScale,
  Tooltip,
  Legend,
  Filler,
  type ChartConfiguration,
} from 'chart.js';

Chart.register(
  LineController,
  LineElement,
  PointElement,
  BarController,
  BarElement,
  DoughnutController,
  ArcElement,
  CategoryScale,
  LinearScale,
  Tooltip,
  Legend,
  Filler
);

export interface ChartDatasetInput {
  label: string;
  data: number[];
  backgroundColor?: string | string[];
  borderColor?: string;
  fill?: boolean;
  tension?: number;
  borderRadius?: number;
}

@Component({
  selector: 'app-chart-card',
  standalone: true,
  imports: [CommonModule],
  template: `
    <div class="bg-white border border-slate-200/90 rounded-xl p-5 shadow-xs pf-animate-in flex flex-col h-full">
      <div class="flex items-start justify-between gap-3 mb-4">
        <div>
          <h3 class="text-sm font-semibold text-zinc-900 tracking-tight">{{ title() }}</h3>
          @if (subtitle()) {
            <p class="text-xs text-zinc-500 mt-0.5">{{ subtitle() }}</p>
          }
        </div>
        @if (badge()) {
          <span class="px-2.5 py-1 rounded-full bg-zinc-100 text-zinc-700 text-[11px] font-medium shrink-0">
            {{ badge() }}
          </span>
        }
      </div>

      <div class="relative flex-1 min-h-[210px] w-full">
        <canvas #chartCanvas></canvas>
      </div>
    </div>
  `,
})
export class ChartCardComponent implements OnDestroy {
  private readonly platformId = inject(PLATFORM_ID);

  readonly title = input.required<string>();
  readonly subtitle = input<string>('');
  readonly badge = input<string>('');
  readonly type = input<'line' | 'bar' | 'doughnut'>('line');
  readonly labels = input<string[]>([]);
  readonly datasets = input<ChartDatasetInput[]>([]);

  @ViewChild('chartCanvas') private canvasRef?: ElementRef<HTMLCanvasElement>;
  private chartInstance: Chart | null = null;

  constructor() {
    effect(() => {
      const labels = this.labels();
      const datasets = this.datasets();
      const type = this.type();

      if (!isPlatformBrowser(this.platformId)) return;
      queueMicrotask(() => this.renderChart(type, labels, datasets));
    });
  }

  ngOnDestroy(): void {
    this.chartInstance?.destroy();
    this.chartInstance = null;
  }

  private renderChart(
    type: 'line' | 'bar' | 'doughnut',
    labels: string[],
    datasets: ChartDatasetInput[]
  ): void {
    const canvas = this.canvasRef?.nativeElement;
    if (!canvas) return;

    this.chartInstance?.destroy();

    const isDoughnut = type === 'doughnut';

    const config: ChartConfiguration = {
      type,
      data: {
        labels,
        datasets: datasets.map((ds) => ({
          ...ds,
          borderWidth: isDoughnut ? 2 : 2,
        })),
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        animation: { duration: 420 },
        plugins: {
          legend: {
            display: isDoughnut || datasets.length > 1,
            position: 'bottom',
            labels: {
              boxWidth: 10,
              boxHeight: 10,
              usePointStyle: true,
              pointStyle: 'circle',
              color: '#52525b',
              font: { size: 11, family: 'Inter, sans-serif' },
              padding: 14,
            },
          },
          tooltip: {
            backgroundColor: '#09090b',
            titleColor: '#fafafa',
            bodyColor: '#e4e4e7',
            padding: 10,
            cornerRadius: 8,
            displayColors: true,
          },
        },
        scales: isDoughnut
          ? undefined
          : {
              x: {
                grid: { display: false },
                border: { display: false },
                ticks: { color: '#71717a', font: { size: 11 } },
              },
              y: {
                beginAtZero: true,
                grid: { color: '#f4f4f5' },
                border: { display: false },
                ticks: { color: '#71717a', font: { size: 11 }, precision: 0 },
              },
            },
      },
    };

    this.chartInstance = new Chart(canvas, config);
  }
}
