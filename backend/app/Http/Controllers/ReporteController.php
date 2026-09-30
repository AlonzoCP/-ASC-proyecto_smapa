<?php

namespace App\Http\Controllers;

use App\Models\Ticket;
use App\Models\Factura;
use App\Models\Pago;
use App\Models\Lectura;
use App\Models\Cuenta;
use App\Models\Cliente;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ReporteController extends Controller
{
    /**
     * RU 02, RU 15, RU 16: Métricas y KPIs de la plataforma.
     */
    public function dashboardKpis()
    {
        // 1. Estadísticas de Tickets
        $totalTickets = Ticket::count();
        $ticketsPendientes = Ticket::where('estado', 'Pendiente')->count();
        $ticketsEnProceso = Ticket::where('estado', 'En Proceso')->count();
        $ticketsResueltos = Ticket::where('estado', 'Resuelto')->count();

        $ticketsPorCategoria = Ticket::select('categoria', DB::raw('count(*) as total'))
            ->groupBy('categoria')
            ->get();

        // 2. Métricas Financieras
        $montoTotalFacturado = Factura::where('estado', '!=', 'Anulada')->sum('total');
        $montoTotalRecaudado = Pago::where('estado', 'Conciliado')->sum('monto');
        $montoMorosoTotal = Cuenta::sum('saldo_actual');

        return response()->json([
            'status' => 'success',
            'data' => [
                'tickets' => [
                    'total' => $totalTickets,
                    'pendientes' => $ticketsPendientes,
                    'en_proceso' => $ticketsEnProceso,
                    'resueltos' => $ticketsResueltos,
                    'por_categoria' => $ticketsPorCategoria,
                ],
                'finanzas' => [
                    'monto_facturado' => round($montoTotalFacturado, 2),
                    'monto_recaudado' => round($montoTotalRecaudado, 2),
                    'monto_morosidad' => round($montoMorosoTotal, 2),
                ]
            ]
        ], 200);
    }

    /**
     * RU 28: Historial de consumos mensuales para gráficos en Sucursal Virtual.
     */
    public function historialConsumos(Request $request, $cuenta_id)
    {
        $query = Cuenta::with('medidor')->whereKey($cuenta_id);

        if ($request->user() instanceof Cliente) {
            $query->where('cliente_id', $request->user()->id);
        }

        $cuenta = $query->first();

        if (!$cuenta || !$cuenta->medidor) {
            return response()->json(['message' => 'Cuenta o medidor no encontrado.'], 404);
        }

        $consumosHistoricos = Lectura::where('medidor_id', $cuenta->medidor->id)
            ->where('estado_validacion', 'Valida')
            ->orderBy('fecha_lectura', 'asc')
            ->select('fecha_lectura', 'valor', 'consumo', 'tipo_lectura')
            ->get();

        return response()->json([
            'status' => 'success',
            'cuenta' => $cuenta->numero_cuenta,
            'data' => $consumosHistoricos
        ], 200);
    }
}