import { useState } from "react";
import {
  BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer,
  LineChart, Line, PieChart, Pie, Cell, Legend,
} from "recharts";

// ─── Design tokens ───────────────────────────────────────────────────────────
const C = {
  navy: "#0f1f35",
  navyLight: "#1a3352",
  blue: "#2563eb",
  blueLight: "#3b82f6",
  blueMuted: "#dbeafe",
  green: "#10b981",
  greenMuted: "#d1fae5",
  amber: "#f59e0b",
  amberMuted: "#fef3c7",
  red: "#ef4444",
  redMuted: "#fee2e2",
  gray50: "#f8fafc",
  gray100: "#f1f5f9",
  gray200: "#e2e8f0",
  gray300: "#cbd5e1",
  gray400: "#94a3b8",
  gray500: "#64748b",
  gray700: "#334155",
  gray900: "#0f172a",
  white: "#ffffff",
};

// ─── Shared layout components ────────────────────────────────────────────────
const SCREENS = [
  { id: "dashboard", label: "Dashboard" },
  { id: "clientes", label: "Clientes" },
  { id: "lecturas", label: "Medidores" },
  { id: "facturacion", label: "Facturación" },
  { id: "sucursal", label: "Sucursal Virtual" },
];

function TopNav({ active, onChange }: { active: string; onChange: (s: string) => void }) {
  return (
    <header style={{ background: C.navy, fontFamily: "'Inter', sans-serif" }} className="w-full">
      <div className="flex items-center justify-between px-6 h-14">
        {/* Logo */}
        <div className="flex items-center gap-3">
          <div
            className="w-9 h-9 rounded-full flex items-center justify-center text-white font-bold text-xs"
            style={{ background: C.blueLight }}
          >
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none">
              <path d="M12 2C8 8 5 11 5 14.5a7 7 0 0 0 14 0C19 11 16 8 12 2z" fill="white" />
            </svg>
          </div>
          <div>
            <div className="text-white font-bold text-sm leading-tight" style={{ fontFamily: "'Outfit', sans-serif" }}>
              SMAPA
            </div>
            <div className="text-xs leading-tight" style={{ color: C.gray400 }}>
              MAIPÚ CHILE
            </div>
          </div>
        </div>

        {/* Nav tabs */}
        <nav className="flex items-center gap-1">
          {SCREENS.map((s) => (
            <button
              key={s.id}
              onClick={() => onChange(s.id)}
              className="px-4 py-1.5 text-sm font-medium rounded transition-all"
              style={{
                color: active === s.id ? C.white : C.gray400,
                borderBottom: active === s.id ? `2px solid ${C.blueLight}` : "2px solid transparent",
                background: "transparent",
                fontFamily: "'Inter', sans-serif",
              }}
            >
              {s.label}
            </button>
          ))}
        </nav>

        {/* User */}
        <div className="flex items-center gap-3">
          <button className="p-2 rounded-full" style={{ color: C.gray400 }}>
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9" />
              <path d="M13.73 21a2 2 0 0 1-3.46 0" />
            </svg>
          </button>
          <div className="flex items-center gap-2 cursor-pointer">
            <div className="w-8 h-8 rounded-full bg-blue-500 flex items-center justify-center text-white text-xs font-bold">
              CM
            </div>
            <div className="text-right">
              <div className="text-white text-xs font-medium">Carlos Muñoz</div>
              <div className="text-xs" style={{ color: C.gray400 }}>Módulo Comercial</div>
            </div>
          </div>
        </div>
      </div>
    </header>
  );
}

function PageShell({ title, subtitle, date, children }: {
  title: string; subtitle: string; date?: string; children: React.ReactNode;
}) {
  return (
    <div className="flex-1 overflow-auto" style={{ background: C.gray100, fontFamily: "'Inter', sans-serif" }}>
      <div className="px-6 pt-5 pb-3 flex items-start justify-between">
        <div>
          <h1 className="text-2xl font-bold" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>
            {title}
          </h1>
          <p className="text-sm mt-0.5" style={{ color: C.gray500 }}>{subtitle}</p>
        </div>
        {date && (
          <div
            className="flex items-center gap-2 text-sm font-medium px-3 py-1.5 rounded-lg"
            style={{ background: C.blueMuted, color: C.blue }}
          >
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <rect x="3" y="4" width="18" height="18" rx="2" />
              <line x1="16" y1="2" x2="16" y2="6" />
              <line x1="8" y1="2" x2="8" y2="6" />
              <line x1="3" y1="10" x2="21" y2="10" />
            </svg>
            {date}
          </div>
        )}
      </div>
      <div className="px-6 pb-8">{children}</div>
    </div>
  );
}

function Card({ children, className = "", style }: { children: React.ReactNode; className?: string; style?: React.CSSProperties }) {
  return (
    <div
      className={`rounded-xl ${className}`}
      style={{ background: C.white, border: `1px solid ${C.gray200}`, ...style }}
    >
      {children}
    </div>
  );
}

function Badge({ label, variant }: { label: string; variant: "green" | "red" | "amber" | "blue" | "gray" }) {
  const map = {
    green: { bg: C.greenMuted, text: C.green },
    red: { bg: C.redMuted, text: C.red },
    amber: { bg: C.amberMuted, text: C.amber },
    blue: { bg: C.blueMuted, text: C.blue },
    gray: { bg: C.gray200, text: C.gray700 },
  };
  const { bg, text } = map[variant];
  return (
    <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium" style={{ background: bg, color: text }}>
      {label}
    </span>
  );
}

// ─── Mockup 1: Dashboard Comercial ──────────────────────────────────────────
const consumoData = [
  { mes: "Abr", actual: 38500, anterior: 36200 },
  { mes: "May", actual: 41200, anterior: 38800 },
  { mes: "Jun", actual: 43800, anterior: 41000 },
  { mes: "Jul", actual: 46100, anterior: 44500 },
  { mes: "Ago", actual: 44300, anterior: 46000 },
  { mes: "Sep", actual: 39800, anterior: 41500 },
];

const estadoCuentas = [
  { name: "Al día (68%)", value: 68, color: C.green },
  { name: "30 días (15%)", value: 15, color: C.blue },
  { name: "60 días (8%)", value: 8, color: C.amber },
  { name: "90+ días (9%)", value: 9, color: C.red },
];

const reclamos = [
  { ticket: "RCL-2247", cliente: "María González Pérez", tipo: "Fuga en medidor", fecha: "09/09/2026", estado: "Abierto" },
  { ticket: "RCL-2246", cliente: "Roberto Arce Fuentes", tipo: "Cobro incorrecto", fecha: "09/09/2026", estado: "En proceso" },
  { ticket: "RCL-2245", cliente: "Ana Pizarro Mora", tipo: "Sin suministro", fecha: "08/09/2026", estado: "Abierto" },
  { ticket: "RCL-2244", cliente: "Luis Herrera Soto", tipo: "Medidor dañado", fecha: "08/09/2026", estado: "Cerrado" },
  { ticket: "RCL-2243", cliente: "Carmen Díaz Lagos", tipo: "Presión baja", fecha: "07/09/2026", estado: "En proceso" },
];

function DashboardScreen() {
  return (
    <PageShell title="Dashboard Comercial" subtitle="Control y Gestión Operativa Comercial de Maipú" date="Septiembre 2026">
      {/* KPI Cards */}
      <div className="grid grid-cols-4 gap-4 mb-5">
        <Card className="p-4">
          <p className="text-xs font-semibold tracking-widest uppercase mb-2" style={{ color: C.gray500 }}>Facturación</p>
          <p className="text-3xl font-bold mb-1" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>$1.245M</p>
          <p className="text-xs" style={{ color: C.green }}>
            <span className="font-semibold">+4.2%</span> de incremento mensual
          </p>
        </Card>
        <Card className="p-4">
          <p className="text-xs font-semibold tracking-widest uppercase mb-2" style={{ color: C.gray500 }}>Recaudación</p>
          <p className="text-3xl font-bold mb-1" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>87.3%</p>
          <div className="w-full h-1.5 rounded-full mb-1" style={{ background: C.gray200 }}>
            <div className="h-1.5 rounded-full" style={{ width: "87.3%", background: C.blue }} />
          </div>
          <p className="text-xs" style={{ color: C.gray500 }}>meta institucional del 90%</p>
        </Card>
        <Card className="p-4" style={{ borderTop: `3px solid ${C.amber}` }}>
          <p className="text-xs font-semibold tracking-widest uppercase mb-2" style={{ color: C.gray500 }}>Morosos</p>
          <p className="text-3xl font-bold mb-1" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>18.420</p>
          <p className="text-xs" style={{ color: C.gray500 }}>De un total de &nbsp;<strong>206.000 clientes</strong></p>
        </Card>
        <Card className="p-4" style={{ borderTop: `3px solid ${C.red}` }}>
          <p className="text-xs font-semibold tracking-widest uppercase mb-2" style={{ color: C.gray500 }}>Órdenes Corte</p>
          <p className="text-3xl font-bold mb-1" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>1.247</p>
          <p className="text-xs">
            <span className="font-semibold" style={{ color: C.red }}>Crítico</span>
            <span style={{ color: C.gray500 }}> pendientes de ejecución</span>
          </p>
        </Card>
      </div>

      {/* Charts row */}
      <div className="grid grid-cols-3 gap-4 mb-5">
        <Card className="col-span-1 p-4">
          <div className="flex items-center justify-between mb-3">
            <p className="font-semibold text-sm" style={{ color: C.gray900 }}>Consumo Mensual</p>
            <div className="flex items-center gap-3 text-xs" style={{ color: C.gray500 }}>
              <span className="flex items-center gap-1">
                <span className="w-2 h-2 rounded-full inline-block" style={{ background: C.blue }} /> Actual
              </span>
              <span className="flex items-center gap-1">
                <span className="w-2 h-2 rounded-full inline-block" style={{ background: C.gray300 }} /> Anterior
              </span>
            </div>
          </div>
          <ResponsiveContainer width="100%" height={180}>
            <BarChart data={consumoData} barCategoryGap="30%">
              <CartesianGrid strokeDasharray="3 3" stroke={C.gray200} vertical={false} />
              <XAxis dataKey="mes" tick={{ fontSize: 11, fill: C.gray500 }} axisLine={false} tickLine={false} />
              <YAxis hide />
              <Tooltip
                formatter={(v) => [`${(Number(v) / 1000).toFixed(1)}k m³`, ""]}
                contentStyle={{ borderRadius: 8, border: `1px solid ${C.gray200}`, fontSize: 12 }}
              />
              <Bar dataKey="anterior" fill={C.gray200} radius={[4, 4, 0, 0]} />
              <Bar dataKey="actual" fill={C.blue} radius={[4, 4, 0, 0]} />
            </BarChart>
          </ResponsiveContainer>
        </Card>

        <Card className="p-4">
          <p className="font-semibold text-sm mb-3" style={{ color: C.gray900 }}>Estado de Cuentas</p>
          <div className="flex items-center gap-4">
            <div className="relative">
              <PieChart width={130} height={130}>
                <Pie data={estadoCuentas} cx={60} cy={60} innerRadius={40} outerRadius={60} dataKey="value" stroke="none">
                  {estadoCuentas.map((e, i) => <Cell key={i} fill={e.color} />)}
                </Pie>
              </PieChart>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <p className="text-lg font-bold" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>206k</p>
                <p className="text-xs" style={{ color: C.gray500 }}>Clientes</p>
              </div>
            </div>
            <div className="flex flex-col gap-1.5">
              {estadoCuentas.map((e, i) => (
                <div key={i} className="flex items-center gap-2 text-xs">
                  <span className="w-2.5 h-2.5 rounded-full flex-shrink-0" style={{ background: e.color }} />
                  <span style={{ color: C.gray700 }}>{e.name}</span>
                </div>
              ))}
            </div>
          </div>
        </Card>

        <Card className="p-4">
          <p className="font-semibold text-sm mb-4" style={{ color: C.gray900 }}>Actividad Hoy</p>
          <div className="flex flex-col gap-4">
            {[
              { icon: "⚡", val: "45", label: "Lecturas Procesadas", color: C.blue },
              { icon: "💬", val: "12", label: "Reclamos Recibidos", color: C.amber },
              { icon: "✂", val: "8", label: "Cortes Programados", color: C.red },
              { icon: "💳", val: "23", label: "Pagos Recibidos", color: C.green },
            ].map((item, i) => (
              <div key={i} className="flex items-center gap-3">
                <div
                  className="w-8 h-8 rounded-lg flex items-center justify-center text-base flex-shrink-0"
                  style={{ background: `${item.color}18` }}
                >
                  {item.icon}
                </div>
                <div>
                  <p className="text-xl font-bold leading-none" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>
                    {item.val}
                  </p>
                  <p className="text-xs" style={{ color: C.gray500 }}>{item.label}</p>
                </div>
              </div>
            ))}
          </div>
        </Card>
      </div>

      {/* Reclamos table */}
      <Card>
        <div className="flex items-center justify-between px-5 py-4 border-b" style={{ borderColor: C.gray200 }}>
          <div>
            <p className="font-semibold text-sm" style={{ color: C.gray900 }}>Últimos Reclamos Recibidos</p>
            <p className="text-xs mt-0.5" style={{ color: C.gray500 }}>Detalle de reclamos ingresados hoy en Maipú</p>
          </div>
          <button className="text-xs font-semibold flex items-center gap-1" style={{ color: C.blue }}>
            Ver Todos los Reclamos →
          </button>
        </div>
        <table className="w-full text-sm">
          <thead>
            <tr style={{ background: C.gray50 }}>
              {["TICKET", "CLIENTE / TITULAR", "TIPO DE RECLAMO", "FECHA INGRESO", "ESTADO"].map((h) => (
                <th key={h} className="px-5 py-3 text-left text-xs font-semibold tracking-wider" style={{ color: C.gray500 }}>
                  {h}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {reclamos.map((r, i) => (
              <tr key={i} className="border-t hover:bg-gray-50 transition-colors" style={{ borderColor: C.gray200 }}>
                <td className="px-5 py-3 font-mono text-xs font-medium" style={{ color: C.blue }}>{r.ticket}</td>
                <td className="px-5 py-3 font-medium text-sm" style={{ color: C.gray900 }}>{r.cliente}</td>
                <td className="px-5 py-3 text-sm" style={{ color: C.gray700 }}>{r.tipo}</td>
                <td className="px-5 py-3 text-sm" style={{ color: C.gray500 }}>{r.fecha}</td>
                <td className="px-5 py-3">
                  <Badge
                    label={r.estado}
                    variant={r.estado === "Abierto" ? "red" : r.estado === "En proceso" ? "amber" : "green"}
                  />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </Card>
    </PageShell>
  );
}

// ─── Mockup 2: Ficha del Cliente ─────────────────────────────────────────────
const lecturas = [
  { fecha: "09/09/2026", lectura: "03847", consumo: "18 m³", anomalia: false },
  { fecha: "08/08/2026", lectura: "03829", consumo: "21 m³", anomalia: false },
  { fecha: "07/07/2026", lectura: "03808", consumo: "19 m³", anomalia: false },
  { fecha: "06/06/2026", lectura: "03789", consumo: "52 m³", anomalia: true },
  { fecha: "05/05/2026", lectura: "03737", consumo: "20 m³", anomalia: false },
];

const facturas = [
  { folio: "BL-2026-09-04821", periodo: "Sep 2026", monto: "$38.450", vence: "25/09/2026", estado: "Pendiente" },
  { folio: "BL-2026-08-04103", periodo: "Ago 2026", monto: "$41.200", vence: "25/08/2026", estado: "Pagada" },
  { folio: "BL-2026-07-03651", periodo: "Jul 2026", monto: "$44.800", vence: "25/07/2026", estado: "Pagada" },
  { folio: "BL-2026-06-03199", periodo: "Jun 2026", monto: "$112.300", vence: "25/06/2026", estado: "Vencida" },
];

const convenios = [
  { id: "CVN-2026-118", tipo: "Convenio de Pago", cuotas: "6 cuotas", monto: "$21.800/mes", saldo: "$109.000", estado: "Vigente" },
];

const reclamosCliente = [
  { ticket: "RCL-2198", tipo: "Consumo elevado mes Jun", fecha: "03/06/2026", estado: "Cerrado" },
  { ticket: "RCL-1854", tipo: "Medidor sin lectura visible", fecha: "12/01/2026", estado: "Cerrado" },
];

function ClienteScreen() {
  const [tab, setTab] = useState("lecturas");
  const tabs = [
    { id: "lecturas", label: "Historial de Lecturas" },
    { id: "facturas", label: "Facturas Emitidas" },
    { id: "convenios", label: "Convenios Activos" },
    { id: "reclamos", label: "Registro de Reclamos" },
  ];

  return (
    <PageShell title="Ficha del Cliente" subtitle="Atención a Clientes — Información centralizada del suscriptor">
      {/* Client header */}
      <Card className="p-5 mb-4">
        <div className="flex items-start justify-between">
          <div className="flex items-center gap-4">
            <div
              className="w-14 h-14 rounded-xl flex items-center justify-center text-white text-lg font-bold flex-shrink-0"
              style={{ background: C.blue, fontFamily: "'Outfit', sans-serif" }}
            >
              MG
            </div>
            <div>
              <div className="flex items-center gap-3">
                <h2 className="text-xl font-bold" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>
                  María Isabel González Pérez
                </h2>
                <Badge label="Activo" variant="green" />
              </div>
              <div className="flex items-center gap-6 mt-1.5">
                <span className="text-sm" style={{ color: C.gray500 }}>
                  <strong style={{ color: C.gray700 }}>RUT:</strong> 12.345.678-9
                </span>
                <span className="text-sm" style={{ color: C.gray500 }}>
                  <strong style={{ color: C.gray700 }}>N° Cuenta:</strong> 106-024-8821
                </span>
                <span className="text-sm" style={{ color: C.gray500 }}>
                  <strong style={{ color: C.gray700 }}>Dirección:</strong> Av. Los Pajaritos 3421, Maipú
                </span>
                <span className="text-sm" style={{ color: C.gray500 }}>
                  <strong style={{ color: C.gray700 }}>Medidor:</strong> MDR-48821-A
                </span>
              </div>
            </div>
          </div>
          <div className="flex items-center gap-2 flex-wrap justify-end">
            <button
              className="px-3 py-2 text-xs font-semibold rounded-lg border transition-colors hover:bg-red-50"
              style={{ border: `1px solid ${C.red}`, color: C.red }}
            >
              Registrar Reclamo
            </button>
            <button
              className="px-3 py-2 text-xs font-semibold rounded-lg border transition-colors hover:bg-blue-50"
              style={{ border: `1px solid ${C.blue}`, color: C.blue }}
            >
              Aplicar Descuento/Convenio
            </button>
            <button
              className="px-3 py-2 text-xs font-semibold rounded-lg text-white transition-colors"
              style={{ background: C.blue }}
            >
              Orden Cambio Medidor
            </button>
          </div>
        </div>

        {/* Summary stats */}
        <div className="grid grid-cols-4 gap-4 mt-5 pt-4 border-t" style={{ borderColor: C.gray200 }}>
          {[
            { label: "Saldo Pendiente", value: "$38.450", sub: "Vence 25 Sep 2026", color: C.amber },
            { label: "Consumo Promedio", value: "19.6 m³", sub: "Últimos 12 meses", color: C.blue },
            { label: "Convenio Activo", value: "$21.800", sub: "6 cuotas restantes", color: C.green },
            { label: "Último Pago", value: "$41.200", sub: "Ago 2026 — Pagado", color: C.gray400 },
          ].map((s, i) => (
            <div key={i} className="flex flex-col">
              <p className="text-xs font-medium mb-1" style={{ color: C.gray500 }}>{s.label}</p>
              <p className="text-lg font-bold" style={{ fontFamily: "'Outfit', sans-serif", color: s.color }}>{s.value}</p>
              <p className="text-xs mt-0.5" style={{ color: C.gray400 }}>{s.sub}</p>
            </div>
          ))}
        </div>
      </Card>

      {/* Tabs */}
      <div className="flex gap-0 border-b mb-4" style={{ borderColor: C.gray200 }}>
        {tabs.map((t) => (
          <button
            key={t.id}
            onClick={() => setTab(t.id)}
            className="px-5 py-2.5 text-sm font-medium border-b-2 transition-colors"
            style={{
              borderBottomColor: tab === t.id ? C.blue : "transparent",
              color: tab === t.id ? C.blue : C.gray500,
              background: "transparent",
              marginBottom: -1,
            }}
          >
            {t.label}
          </button>
        ))}
      </div>

      {/* Tab content */}
      <Card>
        {tab === "lecturas" && (
          <table className="w-full text-sm">
            <thead>
              <tr style={{ background: C.gray50 }}>
                {["FECHA LECTURA", "LECTURA (m³)", "CONSUMO DEL PERÍODO", "OBSERVACIÓN"].map((h) => (
                  <th key={h} className="px-5 py-3 text-left text-xs font-semibold tracking-wider" style={{ color: C.gray500 }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {lecturas.map((l, i) => (
                <tr key={i} className="border-t hover:bg-gray-50 transition-colors" style={{ borderColor: C.gray200 }}>
                  <td className="px-5 py-3 text-sm" style={{ color: C.gray700 }}>{l.fecha}</td>
                  <td className="px-5 py-3 font-mono font-bold" style={{ color: C.gray900 }}>{l.lectura}</td>
                  <td className="px-5 py-3 font-semibold" style={{ color: l.anomalia ? C.red : C.gray900 }}>{l.consumo}</td>
                  <td className="px-5 py-3">
                    {l.anomalia
                      ? <Badge label="Consumo Atípico Alto" variant="red" />
                      : <span className="text-xs" style={{ color: C.gray400 }}>Normal</span>}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {tab === "facturas" && (
          <table className="w-full text-sm">
            <thead>
              <tr style={{ background: C.gray50 }}>
                {["FOLIO DTE", "PERÍODO", "MONTO", "VENCIMIENTO", "ESTADO"].map((h) => (
                  <th key={h} className="px-5 py-3 text-left text-xs font-semibold tracking-wider" style={{ color: C.gray500 }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {facturas.map((f, i) => (
                <tr key={i} className="border-t hover:bg-gray-50 transition-colors" style={{ borderColor: C.gray200 }}>
                  <td className="px-5 py-3 font-mono text-xs" style={{ color: C.blue }}>{f.folio}</td>
                  <td className="px-5 py-3" style={{ color: C.gray700 }}>{f.periodo}</td>
                  <td className="px-5 py-3 font-bold" style={{ color: C.gray900 }}>{f.monto}</td>
                  <td className="px-5 py-3 text-xs" style={{ color: C.gray500 }}>{f.vence}</td>
                  <td className="px-5 py-3">
                    <Badge
                      label={f.estado}
                      variant={f.estado === "Pagada" ? "green" : f.estado === "Pendiente" ? "amber" : "red"}
                    />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {tab === "convenios" && (
          <div className="p-5">
            {convenios.map((c, i) => (
              <div
                key={i}
                className="flex items-center justify-between p-4 rounded-xl border"
                style={{ borderColor: C.green, background: C.greenMuted }}
              >
                <div className="flex items-center gap-4">
                  <div className="w-10 h-10 rounded-lg flex items-center justify-center" style={{ background: C.green }}>
                    <svg width="18" height="18" fill="none" stroke="white" strokeWidth="2" viewBox="0 0 24 24">
                      <path d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2" />
                      <rect x="9" y="3" width="6" height="4" rx="1" />
                    </svg>
                  </div>
                  <div>
                    <p className="font-semibold text-sm" style={{ color: C.gray900 }}>{c.id} — {c.tipo}</p>
                    <p className="text-xs mt-0.5" style={{ color: C.gray700 }}>{c.cuotas} · {c.monto} · Saldo total: {c.saldo}</p>
                  </div>
                </div>
                <Badge label={c.estado} variant="green" />
              </div>
            ))}
          </div>
        )}

        {tab === "reclamos" && (
          <table className="w-full text-sm">
            <thead>
              <tr style={{ background: C.gray50 }}>
                {["TICKET", "TIPO", "FECHA INGRESO", "ESTADO"].map((h) => (
                  <th key={h} className="px-5 py-3 text-left text-xs font-semibold tracking-wider" style={{ color: C.gray500 }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {reclamosCliente.map((r, i) => (
                <tr key={i} className="border-t hover:bg-gray-50" style={{ borderColor: C.gray200 }}>
                  <td className="px-5 py-3 font-mono text-xs" style={{ color: C.blue }}>{r.ticket}</td>
                  <td className="px-5 py-3" style={{ color: C.gray700 }}>{r.tipo}</td>
                  <td className="px-5 py-3 text-xs" style={{ color: C.gray500 }}>{r.fecha}</td>
                  <td className="px-5 py-3"><Badge label={r.estado} variant="green" /></td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </Card>
    </PageShell>
  );
}

// ─── Mockup 3: Captura de Lecturas (Mobile) ──────────────────────────────────
function LecturasScreen() {
  const [lectura, setLectura] = useState("");
  const [foto, setFoto] = useState(false);
  const promedio = 19.6;
  const lecturaAnterior = 3829;
  const consumoActual = lectura ? parseInt(lectura) - lecturaAnterior : null;
  const esAnomaliaAlta = consumoActual !== null && consumoActual > promedio * 2;
  const esAnomaliaMedia = consumoActual !== null && consumoActual > promedio * 1.5 && !esAnomaliaAlta;

  return (
    <PageShell title="Captura de Lecturas" subtitle="Módulo de terreno — Registro y validación de consumos">
      <div className="flex justify-center">
        <div className="w-full max-w-sm">
          {/* Mobile frame */}
          <div
            className="rounded-3xl overflow-hidden shadow-2xl"
            style={{ border: `3px solid ${C.navy}`, background: C.white }}
          >
            {/* Mobile status bar */}
            <div className="flex items-center justify-between px-5 py-2 text-xs" style={{ background: C.navy, color: C.gray300 }}>
              <span>09:41</span>
              <span className="font-bold text-white text-sm" style={{ fontFamily: "'Outfit', sans-serif" }}>SMAPA Terreno</span>
              <span>⚡ 84%</span>
            </div>

            <div className="p-5 overflow-auto" style={{ background: C.gray50, minHeight: 560 }}>
              {/* Route info */}
              <div
                className="rounded-xl p-3 mb-4 flex items-center gap-3"
                style={{ background: C.navy }}
              >
                <div className="w-8 h-8 rounded-full flex items-center justify-center" style={{ background: C.blueLight }}>
                  <svg width="14" height="14" fill="none" stroke="white" strokeWidth="2" viewBox="0 0 24 24">
                    <circle cx="11" cy="11" r="8" /><path d="m21 21-4.35-4.35" />
                  </svg>
                </div>
                <div className="flex-1">
                  <p className="text-xs text-white font-semibold">Ruta 12-B · Sector Cerrillos Norte</p>
                  <p className="text-xs" style={{ color: C.gray400 }}>18/45 medidores completados</p>
                </div>
                <div className="text-right">
                  <p className="text-xs font-bold text-white">40%</p>
                </div>
              </div>

              {/* Meter card */}
              <div className="rounded-xl p-4 mb-3" style={{ background: C.white, border: `1px solid ${C.gray200}` }}>
                <div className="flex items-start justify-between mb-3">
                  <div>
                    <p className="text-xs font-semibold tracking-widest uppercase mb-0.5" style={{ color: C.gray500 }}>Medidor</p>
                    <p className="text-base font-bold" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>MDR-48821-A</p>
                  </div>
                  <Badge label="Activo" variant="green" />
                </div>
                <div className="grid grid-cols-2 gap-3 text-sm">
                  <div>
                    <p className="text-xs" style={{ color: C.gray500 }}>Cliente</p>
                    <p className="font-semibold text-sm" style={{ color: C.gray900 }}>M. González</p>
                  </div>
                  <div>
                    <p className="text-xs" style={{ color: C.gray500 }}>Dirección</p>
                    <p className="font-semibold text-sm" style={{ color: C.gray900 }}>Pajaritos 3421</p>
                  </div>
                  <div>
                    <p className="text-xs" style={{ color: C.gray500 }}>Lectura Anterior</p>
                    <p className="font-bold text-lg font-mono" style={{ color: C.gray900 }}>03829 m³</p>
                  </div>
                  <div>
                    <p className="text-xs" style={{ color: C.gray500 }}>Promedio Histórico</p>
                    <p className="font-bold text-lg" style={{ color: C.blue }}>19.6 m³/mes</p>
                  </div>
                </div>
              </div>

              {/* Input field */}
              <div className="mb-3">
                <label className="block text-xs font-semibold uppercase tracking-wider mb-1.5" style={{ color: C.gray700 }}>
                  Lectura Actual (m³)
                </label>
                <input
                  type="number"
                  placeholder="03847"
                  value={lectura}
                  onChange={(e) => setLectura(e.target.value)}
                  className="w-full rounded-xl px-4 py-3 text-2xl font-bold font-mono text-center outline-none border-2 transition-all"
                  style={{
                    border: `2px solid ${esAnomaliaAlta ? C.red : esAnomaliaMedia ? C.amber : lectura ? C.green : C.gray200}`,
                    color: C.gray900,
                    fontFamily: "monospace",
                    background: C.white,
                  }}
                />
                {consumoActual !== null && (
                  <p className="text-center text-sm mt-1.5 font-medium" style={{ color: C.gray500 }}>
                    Consumo calculado: <strong style={{ color: C.gray900 }}>{consumoActual} m³</strong>
                  </p>
                )}
              </div>

              {/* Alert */}
              {esAnomaliaAlta && (
                <div
                  className="rounded-xl p-3 mb-3 flex items-start gap-3"
                  style={{ background: C.redMuted, border: `1px solid ${C.red}` }}
                >
                  <span className="text-base mt-0.5">🔴</span>
                  <div>
                    <p className="text-xs font-bold" style={{ color: C.red }}>⚠ Consumo Atípico Alto</p>
                    <p className="text-xs mt-0.5" style={{ color: "#991b1b" }}>
                      El consumo registrado supera {Math.round((consumoActual! / promedio) * 100)}% del promedio histórico.
                      Se requiere adjuntar fotografía como evidencia.
                    </p>
                  </div>
                </div>
              )}
              {esAnomaliaMedia && (
                <div
                  className="rounded-xl p-3 mb-3 flex items-start gap-3"
                  style={{ background: C.amberMuted, border: `1px solid ${C.amber}` }}
                >
                  <span className="text-base mt-0.5">🟡</span>
                  <div>
                    <p className="text-xs font-bold" style={{ color: C.amber }}>Consumo Elevado</p>
                    <p className="text-xs mt-0.5" style={{ color: "#92400e" }}>
                      Consumo superior al 50% del promedio. Verifique lectura.
                    </p>
                  </div>
                </div>
              )}

              {/* Photo button */}
              <button
                onClick={() => setFoto(!foto)}
                className="w-full rounded-xl py-3 mb-3 flex items-center justify-center gap-2 text-sm font-semibold border-2 border-dashed transition-all"
                style={{
                  border: `2px dashed ${foto ? C.green : C.gray300}`,
                  color: foto ? C.green : C.gray500,
                  background: foto ? C.greenMuted : C.gray50,
                }}
              >
                <svg width="18" height="18" fill="none" stroke="currentColor" strokeWidth="2" viewBox="0 0 24 24">
                  <path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z" />
                  <circle cx="12" cy="13" r="4" />
                </svg>
                {foto ? "✓ Fotografía adjuntada" : "Adjuntar Fotografía del Medidor"}
              </button>

              {/* Anomaly type select */}
              <div className="mb-4">
                <label className="block text-xs font-semibold uppercase tracking-wider mb-1.5" style={{ color: C.gray700 }}>
                  Tipo de Incidencia (opcional)
                </label>
                <select
                  className="w-full rounded-xl px-4 py-2.5 text-sm outline-none appearance-none"
                  style={{ border: `1px solid ${C.gray200}`, background: C.white, color: C.gray700 }}
                >
                  <option value="">Sin incidencia</option>
                  <option>Medidor sin lectura visible</option>
                  <option>Medidor dañado</option>
                  <option>Acceso bloqueado</option>
                  <option>Posible fuga</option>
                </select>
              </div>

              {/* Submit */}
              <button
                className="w-full rounded-xl py-3 text-white font-bold text-base transition-all"
                style={{ background: lectura ? C.blue : C.gray300, fontFamily: "'Outfit', sans-serif" }}
                disabled={!lectura}
              >
                Confirmar Lectura
              </button>
            </div>
          </div>

          <p className="text-center text-xs mt-3" style={{ color: C.gray400 }}>
            Vista Móvil — Módulo de Terreno · SMAPA
          </p>
        </div>
      </div>
    </PageShell>
  );
}

// ─── Mockup 4: Facturación ────────────────────────────────────────────────────
const facturasData = [
  { folio: "BL-2026-09-05120", cliente: "Pedro Soto Muñoz", cuenta: "106-031-0042", monto: "$28.900", fecha: "09/09/2026", vence: "25/09/2026", estado: "Pendiente" },
  { folio: "BL-2026-09-05119", cliente: "Rosa Valdés Ibáñez", cuenta: "106-028-7891", monto: "$156.200", fecha: "09/09/2026", vence: "25/09/2026", estado: "Vencida" },
  { folio: "BL-2026-09-05118", cliente: "Jorge Canales Trigo", cuenta: "106-045-2213", monto: "$41.500", fecha: "08/09/2026", vence: "25/09/2026", estado: "Pagada" },
  { folio: "BL-2026-09-05117", cliente: "Marcela Fuentes Díaz", cuenta: "106-012-9934", monto: "$33.100", fecha: "08/09/2026", vence: "25/09/2026", estado: "Pendiente" },
  { folio: "BL-2026-09-05116", cliente: "Tomás Arenas Leal", cuenta: "106-067-1108", monto: "$29.750", fecha: "07/09/2026", vence: "25/09/2026", estado: "Anulada" },
  { folio: "BL-2026-09-05115", cliente: "Sandra Reyes Cruz", cuenta: "106-019-5572", monto: "$38.400", fecha: "07/09/2026", vence: "25/09/2026", estado: "Pagada" },
];

function FacturacionScreen() {
  const [filtro, setFiltro] = useState("Todos");
  const [selected, setSelected] = useState(facturasData[1]);
  const filtros = ["Todos", "Pendiente", "Pagada", "Vencida", "Anulada"];

  const filtered = filtro === "Todos" ? facturasData : facturasData.filter((f) => f.estado === filtro);

  return (
    <PageShell title="Facturación y Cuentas por Cobrar" subtitle="Gestión de ciclos de cobro, conciliación bancaria y DTE">
      {/* Action buttons */}
      <div className="flex items-center justify-between mb-4">
        <div className="flex gap-2">
          {filtros.map((f) => (
            <button
              key={f}
              onClick={() => setFiltro(f)}
              className="px-4 py-1.5 rounded-full text-sm font-medium transition-all"
              style={{
                background: filtro === f ? C.navy : C.white,
                color: filtro === f ? C.white : C.gray700,
                border: `1px solid ${filtro === f ? C.navy : C.gray200}`,
              } as React.CSSProperties}
            >
              {f}
            </button>
          ))}
        </div>
        <div className="flex gap-2">
          <button
            className="px-4 py-2 rounded-lg text-sm font-semibold border transition-colors hover:bg-blue-50"
            style={{ border: `1px solid ${C.blue}`, color: C.blue }}
          >
            Emisión Masiva DTE
          </button>
          <button
            className="px-4 py-2 rounded-lg text-sm font-semibold text-white"
            style={{ background: C.blue }}
          >
            Procesar Conciliación Bancaria
          </button>
        </div>
      </div>

      <div className="grid grid-cols-3 gap-4">
        {/* Table */}
        <div className="col-span-2">
          <Card>
            <table className="w-full text-sm">
              <thead>
                <tr style={{ background: C.gray50 }}>
                  {["FOLIO", "CLIENTE", "MONTO", "EMISIÓN", "VENCIMIENTO", "ESTADO"].map((h) => (
                    <th key={h} className="px-4 py-3 text-left text-xs font-semibold tracking-wider" style={{ color: C.gray500 }}>{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {filtered.map((f, i) => (
                  <tr
                    key={i}
                    onClick={() => setSelected(f)}
                    className="border-t cursor-pointer transition-colors"
                    style={{
                      borderColor: C.gray200,
                      background: selected.folio === f.folio ? C.blueMuted : "transparent",
                    }}
                  >
                    <td className="px-4 py-3 font-mono text-xs" style={{ color: C.blue }}>{f.folio.slice(-8)}</td>
                    <td className="px-4 py-3 font-medium text-sm" style={{ color: C.gray900 }}>{f.cliente}</td>
                    <td className="px-4 py-3 font-bold text-sm" style={{ color: C.gray900 }}>{f.monto}</td>
                    <td className="px-4 py-3 text-xs" style={{ color: C.gray500 }}>{f.fecha}</td>
                    <td className="px-4 py-3 text-xs" style={{ color: C.gray500 }}>{f.vence}</td>
                    <td className="px-4 py-3">
                      <Badge
                        label={f.estado}
                        variant={f.estado === "Pagada" ? "green" : f.estado === "Pendiente" ? "amber" : f.estado === "Vencida" ? "red" : "gray"}
                      />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            <div className="px-4 py-3 border-t flex items-center justify-between" style={{ borderColor: C.gray200 }}>
              <p className="text-xs" style={{ color: C.gray500 }}>
                Mostrando {filtered.length} de {facturasData.length} registros
              </p>
              <div className="flex gap-1">
                <button className="px-3 py-1 text-xs rounded border" style={{ border: `1px solid ${C.gray200}`, color: C.gray500 }}>← Anterior</button>
                <button className="px-3 py-1 text-xs rounded" style={{ background: C.blue, color: C.white }}>1</button>
                <button className="px-3 py-1 text-xs rounded border" style={{ border: `1px solid ${C.gray200}`, color: C.gray500 }}>2</button>
                <button className="px-3 py-1 text-xs rounded border" style={{ border: `1px solid ${C.gray200}`, color: C.gray500 }}>Siguiente →</button>
              </div>
            </div>
          </Card>
        </div>

        {/* Detail panel */}
        <div>
          <Card className="p-4">
            <div className="flex items-center justify-between mb-4 pb-3 border-b" style={{ borderColor: C.gray200 }}>
              <p className="font-semibold text-sm" style={{ color: C.gray900 }}>Desglose de Cobro</p>
              <Badge
                label={selected.estado}
                variant={selected.estado === "Pagada" ? "green" : selected.estado === "Pendiente" ? "amber" : selected.estado === "Vencida" ? "red" : "gray"}
              />
            </div>

            <div className="mb-4">
              <p className="text-xs font-mono" style={{ color: C.blue }}>{selected.folio}</p>
              <p className="font-bold text-base mt-1" style={{ color: C.gray900 }}>{selected.cliente}</p>
              <p className="text-xs mt-0.5" style={{ color: C.gray500 }}>Cuenta: {selected.cuenta}</p>
            </div>

            <div className="space-y-2 mb-4">
              {[
                { label: "Agua Potable", val: "$21.400" },
                { label: "Alcantarillado", val: "$8.300" },
                { label: "Tratamiento Aguas Servidas", val: "$6.200" },
                { label: "Subsidio Aplicado", val: "-$7.100", sub: true },
              ].map((row, i) => (
                <div key={i} className="flex justify-between items-center text-sm">
                  <span style={{ color: row.sub ? C.green : C.gray700 }}>{row.label}</span>
                  <span className="font-semibold" style={{ color: row.sub ? C.green : C.gray900 }}>{row.val}</span>
                </div>
              ))}
              <div
                className="flex justify-between items-center text-base font-bold pt-2 mt-2 border-t"
                style={{ borderColor: C.gray200 }}
              >
                <span style={{ color: C.gray900 }}>Total</span>
                <span style={{ color: C.blue }}>{selected.monto}</span>
              </div>
            </div>

            <div className="space-y-2">
              <button
                className="w-full py-2 rounded-lg text-sm font-semibold border transition-colors hover:bg-gray-50"
                style={{ border: `1px solid ${C.gray200}`, color: C.gray700 }}
              >
                Ver DTE Completo
              </button>
              <button
                className="w-full py-2 rounded-lg text-sm font-semibold text-white"
                style={{ background: selected.estado === "Vencida" ? C.red : C.blue }}
              >
                {selected.estado === "Vencida" ? "Generar Aviso de Cobro" : "Registrar Pago Manual"}
              </button>
              {selected.estado === "Vencida" && (
                <button
                  className="w-full py-2 rounded-lg text-sm font-semibold text-white"
                  style={{ background: C.amber }}
                >
                  Generar Orden de Corte
                </button>
              )}
            </div>
          </Card>

          {/* Summary KPIs */}
          <Card className="p-4 mt-3">
            <p className="text-xs font-semibold uppercase tracking-wider mb-3" style={{ color: C.gray500 }}>
              Resumen Sep 2026
            </p>
            <div className="space-y-3">
              {[
                { label: "Total Emitido", val: "$1.245M", color: C.gray900 },
                { label: "Recaudado", val: "$1.085M", color: C.green },
                { label: "Pendiente", val: "$112.500", color: C.amber },
                { label: "Vencido", val: "$47.300", color: C.red },
              ].map((s, i) => (
                <div key={i} className="flex justify-between items-center">
                  <span className="text-xs" style={{ color: C.gray500 }}>{s.label}</span>
                  <span className="text-sm font-bold" style={{ color: s.color }}>{s.val}</span>
                </div>
              ))}
            </div>
          </Card>
        </div>
      </div>
    </PageShell>
  );
}

// ─── Mockup 5: Sucursal Virtual ──────────────────────────────────────────────
const consumos6m = [
  { mes: "Abr", consumo: 18 },
  { mes: "May", consumo: 21 },
  { mes: "Jun", consumo: 52 },
  { mes: "Jul", consumo: 19 },
  { mes: "Ago", consumo: 20 },
  { mes: "Sep", consumo: 18 },
];

function SucursalScreen() {
  const [tab, setTab] = useState("inicio");

  return (
    <div className="flex-1 overflow-auto" style={{ background: C.gray100, fontFamily: "'Inter', sans-serif" }}>
      {/* Portal header (overrides app nav) */}
      <div style={{ background: C.white, borderBottom: `1px solid ${C.gray200}` }}>
        <div className="max-w-4xl mx-auto px-6 py-3 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="w-9 h-9 rounded-full flex items-center justify-center" style={{ background: C.navy }}>
              <svg width="18" height="18" viewBox="0 0 24 24" fill="none">
                <path d="M12 2C8 8 5 11 5 14.5a7 7 0 0 0 14 0C19 11 16 8 12 2z" fill="white" />
              </svg>
            </div>
            <div>
              <p className="font-bold text-base leading-tight" style={{ fontFamily: "'Outfit', sans-serif", color: C.navy }}>
                SMAPA Maipú
              </p>
              <p className="text-xs leading-tight" style={{ color: C.gray500 }}>Sucursal Virtual</p>
            </div>
          </div>

          <nav className="flex gap-4">
            {[
              { id: "inicio", label: "Inicio" },
              { id: "facturas", label: "Mis Boletas" },
              { id: "consumo", label: "Mi Consumo" },
              { id: "convenio", label: "Convenios" },
            ].map((t) => (
              <button
                key={t.id}
                onClick={() => setTab(t.id)}
                className="text-sm font-medium pb-1 border-b-2 transition-all"
                style={{
                  borderBottomColor: tab === t.id ? C.blue : "transparent",
                  color: tab === t.id ? C.blue : C.gray500,
                  background: "transparent",
                }}
              >
                {t.label}
              </button>
            ))}
          </nav>

          <div className="flex items-center gap-2">
            <div className="w-8 h-8 rounded-full bg-blue-500 flex items-center justify-center text-white text-xs font-bold">
              MG
            </div>
            <div>
              <p className="text-sm font-medium" style={{ color: C.gray900 }}>María González</p>
              <p className="text-xs" style={{ color: C.gray500 }}>Cta. 106-024-8821</p>
            </div>
          </div>
        </div>
      </div>

      <div className="max-w-4xl mx-auto px-6 py-6">
        <p className="text-xs mb-4" style={{ color: C.gray400 }}>
          Vista Portal Web Ciudadano — Sucursal Virtual SMAPA
        </p>

        {/* Saldo card + Pay CTA */}
        <div
          className="rounded-2xl p-6 mb-5 relative overflow-hidden"
          style={{ background: C.navy }}
        >
          <div
            className="absolute top-0 right-0 w-48 h-48 rounded-full opacity-10"
            style={{ background: C.blueLight, transform: "translate(30%, -30%)" }}
          />
          <div className="relative grid grid-cols-3 gap-6 items-center">
            <div>
              <p className="text-xs font-semibold uppercase tracking-widest mb-1" style={{ color: C.gray400 }}>Saldo Actual</p>
              <p className="text-4xl font-bold text-white" style={{ fontFamily: "'Outfit', sans-serif" }}>$38.450</p>
              <div
                className="inline-flex items-center gap-1.5 mt-2 px-2.5 py-1 rounded-full text-xs font-semibold"
                style={{ background: C.amberMuted, color: C.amber }}
              >
                <span className="w-1.5 h-1.5 rounded-full" style={{ background: C.amber }} />
                Vence el 25 de Septiembre 2026
              </div>
            </div>
            <div className="flex flex-col gap-2">
              <div className="flex justify-between text-sm">
                <span style={{ color: C.gray400 }}>Período</span>
                <span className="font-semibold text-white">Septiembre 2026</span>
              </div>
              <div className="flex justify-between text-sm">
                <span style={{ color: C.gray400 }}>N° Cuenta</span>
                <span className="font-semibold text-white">106-024-8821</span>
              </div>
              <div className="flex justify-between text-sm">
                <span style={{ color: C.gray400 }}>Servicio</span>
                <span className="font-semibold" style={{ color: C.green }}>Activo</span>
              </div>
            </div>
            <div className="flex flex-col gap-2">
              <button
                className="w-full py-3 rounded-xl font-bold text-base transition-all hover:opacity-90"
                style={{ background: C.green, color: C.white, fontFamily: "'Outfit', sans-serif" }}
              >
                💳 Pagar Cuenta
              </button>
              <p className="text-center text-xs" style={{ color: C.gray500 }}>Integrado con Webpay / Khipu</p>
              <button
                className="w-full py-2.5 rounded-xl font-semibold text-sm border transition-all"
                style={{ border: `1px solid ${C.navyLight}`, color: C.gray300, background: "transparent" }}
              >
                Suscribir Convenio de Pago
              </button>
            </div>
          </div>
        </div>

        {/* Consumo chart */}
        <Card className="p-5 mb-5">
          <div className="flex items-center justify-between mb-4">
            <div>
              <p className="font-semibold text-base" style={{ fontFamily: "'Outfit', sans-serif", color: C.gray900 }}>
                Mi Consumo — Últimos 6 Meses
              </p>
              <p className="text-xs mt-0.5" style={{ color: C.gray500 }}>Comparado con el promedio de tu zona</p>
            </div>
            <div
              className="flex items-center gap-1.5 text-xs px-3 py-1.5 rounded-full font-medium"
              style={{ background: C.amberMuted, color: C.amber }}
            >
              ⚠ Jun 2026 — Consumo atípico detectado
            </div>
          </div>
          <ResponsiveContainer width="100%" height={200}>
            <BarChart data={consumos6m} barCategoryGap="40%">
              <CartesianGrid strokeDasharray="3 3" stroke={C.gray200} vertical={false} />
              <XAxis dataKey="mes" tick={{ fontSize: 12, fill: C.gray500 }} axisLine={false} tickLine={false} />
              <YAxis tick={{ fontSize: 11, fill: C.gray500 }} axisLine={false} tickLine={false} unit=" m³" />
              <Tooltip
                formatter={(v) => [`${v} m³`, "Consumo"]}
                contentStyle={{ borderRadius: 8, border: `1px solid ${C.gray200}`, fontSize: 12 }}
              />
              <Bar
                dataKey="consumo"
                radius={[6, 6, 0, 0]}
                fill={C.blue}
                // Color Jun bar red for anomaly
              >
                {consumos6m.map((entry, index) => (
                  <Cell key={index} fill={entry.consumo > 40 ? C.red : C.blue} />
                ))}
              </Bar>
            </BarChart>
          </ResponsiveContainer>
          <div className="flex justify-center gap-6 mt-2 text-xs" style={{ color: C.gray500 }}>
            <span className="flex items-center gap-1.5">
              <span className="w-3 h-3 rounded-sm inline-block" style={{ background: C.blue }} />
              Consumo normal
            </span>
            <span className="flex items-center gap-1.5">
              <span className="w-3 h-3 rounded-sm inline-block" style={{ background: C.red }} />
              Consumo atípico
            </span>
          </div>
        </Card>

        {/* Quick actions */}
        <div className="grid grid-cols-4 gap-3">
          {[
            { icon: "📄", label: "Descargar Boleta", sub: "Sep 2026" },
            { icon: "🔔", label: "Activar Aviso de Cobro", sub: "Por email o SMS" },
            { icon: "💰", label: "Historial de Pagos", sub: "Últimos 24 meses" },
            { icon: "📞", label: "Contactar Soporte", sub: "Lun–Sáb 8:00–18:00" },
          ].map((a, i) => (
            <Card key={i} className="p-4 cursor-pointer hover:shadow-md transition-shadow">
              <div className="text-2xl mb-2">{a.icon}</div>
              <p className="text-sm font-semibold" style={{ color: C.gray900 }}>{a.label}</p>
              <p className="text-xs mt-0.5" style={{ color: C.gray500 }}>{a.sub}</p>
            </Card>
          ))}
        </div>
      </div>
    </div>
  );
}

// ─── Root App ─────────────────────────────────────────────────────────────────
export default function App() {
  const [screen, setScreen] = useState("dashboard");

  return (
    <div className="flex flex-col w-full h-full" style={{ fontFamily: "'Inter', sans-serif" }}>
      <TopNav active={screen} onChange={setScreen} />
      {screen === "dashboard" && <DashboardScreen />}
      {screen === "clientes" && <ClienteScreen />}
      {screen === "lecturas" && <LecturasScreen />}
      {screen === "facturacion" && <FacturacionScreen />}
      {screen === "sucursal" && <SucursalScreen />}
    </div>
  );
}
