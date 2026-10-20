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
import { EstadoCuenta } from '../../models/models';

Chart.register(...registerables);

/**
 * Gráfico de dona, equivalente al <PieChart> de Recharts usado en
 * "Estado de Cuentas". Soporta texto centrado (total + etiqueta).
 */
@Component({
  selector: 'app-pie-chart',
  standalone: true,
  templateUrl: './pie-chart.component.html',
  styleUrl: './pie-chart.component.scss',
})
export class PieChartComponent implements AfterViewInit, OnChanges, OnDestroy {
  @ViewChild('canvasRef', { static: true }) canvasRef!: ElementRef<HTMLCanvasElement>;

  @Input({ required: true }) segments: EstadoCuenta[] = [];
  @Input() size = 130;
  @Input() centerValue = '';
  @Input() centerLabel = '';

  private chart?: Chart<'doughnut'>;

  ngAfterViewInit(): void {
    this.render();
  }

  ngOnChanges(changes: SimpleChanges): void {
    if (this.chart && changes['segments']) {
      this.render();
    }
  }

  ngOnDestroy(): void {
    this.chart?.destroy();
  }

  private render(): void {
    this.chart?.destroy();

    const config: ChartConfiguration<'doughnut'> = {
      type: 'doughnut',
      data: {
        labels: this.segments.map((s) => s.name),
        datasets: [
          {
            data: this.segments.map((s) => s.value),
            backgroundColor: this.segments.map((s) => s.color),
            borderWidth: 0,
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        cutout: '62%',
        plugins: {
          legend: { display: false },
          tooltip: { enabled: true },
        },
      },
    };

    this.chart = new Chart(this.canvasRef.nativeElement, config);
  }
}
