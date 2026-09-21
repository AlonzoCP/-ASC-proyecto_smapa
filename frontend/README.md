# SMAPA — Sistema Comercial (Angular)

Conversión a **Angular 19 (standalone components + signals)** del prototipo original
hecho en Figma Make (React + Tailwind + Recharts).

## Instalación

```bash
npm install
npm start        # equivalente a: ng serve
```

Luego abre `http://localhost:4200`.

## Estructura

```
src/app/
  app.component.ts/html/scss      → Raíz: TopNav + switch de pantallas
  app.config.ts                   → Configuración standalone

  shared/
    tokens/design-tokens.ts       → Paleta de colores y lista de pantallas
    models/models.ts              → Interfaces (Reclamo, Factura, Lectura, etc.)
    components/
      top-nav/                    → Barra superior con navegación entre módulos
      page-shell/                 → Layout común (título, subtítulo, fecha)
      card/                       → Contenedor con borde y fondo blanco
      badge/                      → Etiqueta de estado (verde/rojo/ámbar/azul/gris)
    charts/
      bar-chart/                  → Gráfico de barras (Chart.js), reemplaza <BarChart> de Recharts
      pie-chart/                  → Gráfico de dona con texto central, reemplaza <PieChart>

  screens/
    dashboard/                    → Dashboard Comercial (KPIs, gráficos, tabla de reclamos)
    cliente/                      → Ficha del Cliente (tabs: lecturas/facturas/convenios/reclamos)
    lecturas/                     → Captura de Lecturas en terreno (vista móvil simulada)
    facturacion/                  → Facturación y Cuentas por Cobrar (filtros + detalle)
    sucursal/                     → Sucursal Virtual (portal ciudadano)
```

## Decisiones de la conversión

- **Estado**: se usó `signal()` (Angular Signals) en vez de `useState` de React.
- **Estilos**: las clases de Tailwind se mantuvieron donde son estáticas (layout,
  espaciado, tipografía). Los colores dinámicos del objeto `C` de React se
  convirtieron en variables CSS (`--c-navy`, `--c-blue`, etc.) definidas en
  `src/styles.scss`, y se usan tanto en cada `*.component.scss` como en bindings
  `[style.color]` cuando el valor depende de datos (ej. variantes de badge, alertas).
- **Gráficos**: Recharts no tiene equivalente directo en Angular, así que se
  reemplazó por **Chart.js** (usado directamente vía `<canvas>`, sin wrapper
  adicional) en dos componentes reutilizables: `app-bar-chart` y `app-pie-chart`.
- **Control flow**: se usó la nueva sintaxis de Angular (`@for`, `@if`, `@switch`)
  en vez de `*ngFor`/`*ngIf`.
- **Formularios**: el input de lectura en el módulo de terreno usa `FormsModule`
  con `[ngModel]`/`(ngModelChange)` para mantener el mismo comportamiento
  controlado que tenía en React.

## Pendiente / a tu criterio

- No se configuró routing (`@angular/router`) porque el original tampoco lo usaba
  — es una sola vista con cambio de pantalla por estado. Si prefieres URLs por
  módulo (`/dashboard`, `/clientes`, etc.), es un cambio menor sobre `app.component.ts`.
- Los datos de cada pantalla están hardcodeados como en el original (son mockups).
  Para producción, reemplázalos por llamadas a un `HttpClient`/servicio.
