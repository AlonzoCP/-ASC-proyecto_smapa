/**
 * Paleta de colores del sistema SMAPA.
 * Coincide 1:1 con las variables CSS definidas en `src/styles.scss`.
 * Se mantiene también en TS porque librerías como Chart.js necesitan
 * valores de color reales (no pueden leer custom properties directamente
 * en todos los casos, p. ej. dentro de un <canvas>).
 */
export const COLORS = {
  navy: '#0f1f35',
  navyLight: '#1a3352',
  blue: '#2563eb',
  blueLight: '#3b82f6',
  blueMuted: '#dbeafe',
  green: '#10b981',
  greenMuted: '#d1fae5',
  amber: '#f59e0b',
  amberMuted: '#fef3c7',
  red: '#ef4444',
  redMuted: '#fee2e2',
  gray50: '#f8fafc',
  gray100: '#f1f5f9',
  gray200: '#e2e8f0',
  gray300: '#cbd5e1',
  gray400: '#94a3b8',
  gray500: '#64748b',
  gray700: '#334155',
  gray900: '#0f172a',
  white: '#ffffff',
} as const;

export type BadgeVariant = 'green' | 'red' | 'amber' | 'blue' | 'gray';

export interface ScreenDef {
  id: string;
  label: string;
}

export const SCREENS: ScreenDef[] = [
  { id: 'dashboard', label: 'Dashboard' },
  { id: 'clientes', label: 'Clientes' },
  { id: 'tickets', label: 'Tickets' },
  { id: 'lecturas', label: 'Medidores' },
  { id: 'facturacion', label: 'Facturación' },
  { id: 'personal', label: 'Personal' },
  { id: 'enrolamiento', label: 'Enrolar cliente' },
  { id: 'sucursal', label: 'Sucursal Virtual' },
];
