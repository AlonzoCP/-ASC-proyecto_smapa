import {
  AfterViewInit,
  Component,
  ElementRef,
  Input,
  OnChanges,
  OnDestroy,
  SimpleChanges,
  ViewChild,
} from '@angular/core';
import { Chart, ChartConfiguration, registerables } from 'chart.js';
import { COLORS } from '../../tokens/design-tokens';

Chart.register(...registerables);

export interface BarChartDataset {
  label?: string;
  data: number[];
  /** Un color fijo para toda la serie, o un color por barra */
  color: string | string[];
}

/**
 * Gráfico de barras genérico, equivalente al <BarChart> de Recharts
 * usado en los mockups (Consumo Mensual, Mi Consumo, etc).
 */
@Component({
  selector: 'app-bar-chart',
  standalone: true,
  templateUrl: './bar-chart.component.html',
  styleUrl: './bar-chart.component.scss',
})
export class BarChartComponent implements AfterViewInit, OnChanges, OnDestroy {
  @ViewChild('canvasRef', { static: true }) canvasRef!: ElementRef<HTMLCanvasElement>;

  @Input({ required: true }) labels: string[] = [];
  @Input({ required: true }) datasets: BarChartDataset[] = [];
  @Input() height = 200;
  /** Sufijo de unidad mostrado en el tooltip, p. ej. " m³" */
  @Input() unit = '';
  @Input() showYAxis = true;

  private chart?: Chart<'bar'>;

  ngAfterViewInit(): void {
    this.render();
  }

  ngOnChanges(changes: SimpleChanges): void {
    if (this.chart && (changes['datasets'] || changes['labels'])) {
      this.render();
    }
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  private render(): void {
    this.chart?.destroy();

    const config: ChartConfiguration<'bar'> = {
      type: 'bar',
      data: {
        labels: this.labels,
        datasets: this.datasets.map((ds) => ({
          label: ds.label,
          data: ds.data,
          backgroundColor: ds.color,
          borderRadius: 6,
          maxBarThickness: 36,
        })),
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            backgroundColor: COLORS.white,
            titleColor: COLORS.gray900,
            bodyColor: COLORS.gray700,
            borderColor: COLORS.gray200,
            borderWidth: 1,
            padding: 8,
            callbacks: {
              label: (ctx) => `${ctx.formattedValue}${this.unit}`,
            },
          },
        },
        scales: {
          x: {
            grid: { display: false },
            ticks: { color: COLORS.gray500, font: { size: 11 } },
          },
          y: {
            display: this.showYAxis,
            grid: { color: COLORS.gray200 },
            ticks: { color: COLORS.gray500, font: { size: 11 } },
          },
        },
      },
    };

    this.chart = new Chart(this.canvasRef.nativeElement, config);
  }
}
