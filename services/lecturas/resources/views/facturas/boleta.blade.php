<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <title>Boleta {{ $factura->numero }}</title>
    <style>
        body { font-family: DejaVu Sans, sans-serif; color: #1e293b; font-size: 12px; }
        .header { border-bottom: 3px solid #1d4ed8; padding-bottom: 14px; margin-bottom: 20px; }
        .brand { color: #1d4ed8; font-size: 22px; font-weight: bold; }
        .subtitle { color: #64748b; margin-top: 4px; }
        .document { float: right; border: 1px solid #94a3b8; padding: 10px 18px; text-align: center; }
        .document-title { font-weight: bold; font-size: 13px; }
        .document-number { color: #1d4ed8; font-size: 16px; margin-top: 5px; }
        .clearfix { clear: both; }
        .section { margin-top: 18px; }
        .section-title { background: #eff6ff; border-left: 4px solid #1d4ed8; padding: 7px; font-weight: bold; }
        table { width: 100%; border-collapse: collapse; margin-top: 8px; }
        td, th { border-bottom: 1px solid #e2e8f0; padding: 8px 6px; text-align: left; }
        th { color: #475569; font-size: 11px; }
        .amount { text-align: right; }
        .total { background: #eff6ff; font-size: 15px; font-weight: bold; }
        .status { font-weight: bold; }
        .footer { color: #64748b; font-size: 10px; margin-top: 28px; border-top: 1px solid #cbd5e1; padding-top: 10px; }
    </style>
</head>
<body>
    <div class="header">
        <div class="document">
            <div class="document-title">{{ $factura->tipo_documento }}</div>
            <div class="document-number">N° {{ $factura->numero }}</div>
            <div>Folio: {{ $factura->folio ?: 'No informado' }}</div>
        </div>
        <div class="brand">SMAPA</div>
        <div class="subtitle">Servicio Municipal de Agua Potable y Alcantarillado</div>
        <div class="subtitle">Comprobante informativo de boleta</div>
        <div class="clearfix"></div>
    </div>

    <div class="section">
        <div class="section-title">Datos del cliente y cuenta</div>
        <table>
            <tr>
                <th>Cliente</th>
                <td>{{ $factura->cuenta->cliente->nombre ?? 'No informado' }} {{ $factura->cuenta->cliente->apellido_paterno ?? '' }}</td>
                <th>RUT</th>
                <td>{{ $factura->cuenta->cliente->rut ?? 'No informado' }}</td>
            </tr>
            <tr>
                <th>N° cuenta</th>
                <td>{{ $factura->cuenta->numero_cuenta }}</td>
                <th>Dirección</th>
                <td>{{ $factura->cuenta->direccion_servicio }}, {{ $factura->cuenta->comuna }}</td>
            </tr>
        </table>
    </div>

    <div class="section">
        <div class="section-title">Información de emisión y consumo</div>
        <table>
            <tr>
                <th>Período</th>
                <td>{{ $factura->periodo }}</td>
                <th>Estado</th>
                <td class="status">{{ $factura->estado }}</td>
            </tr>
            <tr>
                <th>Fecha de emisión</th>
                <td>{{ optional($factura->fecha_emision)->format('d/m/Y') }}</td>
                <th>Fecha de vencimiento</th>
                <td>{{ optional($factura->fecha_vencimiento)->format('d/m/Y') }}</td>
            </tr>
        </table>
        <table>
            <thead>
                <tr>
                    <th>Lectura anterior</th>
                    <th>Lectura actual</th>
                    <th>Consumo</th>
                </tr>
            </thead>
            <tbody>
                <tr>
                    <td>{{ number_format((float) $factura->lectura_anterior, 2, ',', '.') }} m³</td>
                    <td>{{ number_format((float) $factura->lectura_actual, 2, ',', '.') }} m³</td>
                    <td>{{ number_format((float) $factura->consumo, 2, ',', '.') }} m³</td>
                </tr>
            </tbody>
        </table>
    </div>

    <div class="section">
        <div class="section-title">Resumen de cobro</div>
        <table>
            <tr><td>Subtotal</td><td class="amount">${{ number_format((float) $factura->subtotal, 0, ',', '.') }}</td></tr>
            <tr><td>Subsidio</td><td class="amount">-${{ number_format((float) $factura->subsidio, 0, ',', '.') }}</td></tr>
            <tr><td>IVA</td><td class="amount">${{ number_format((float) $factura->iva, 0, ',', '.') }}</td></tr>
            <tr class="total"><td>Total</td><td class="amount">${{ number_format((float) $factura->total, 0, ',', '.') }}</td></tr>
            <tr><td>Saldo pendiente</td><td class="amount">${{ number_format((float) $factura->saldo_pendiente, 0, ',', '.') }}</td></tr>
        </table>
    </div>

    <div class="footer">
        Este documento es una representación informativa de la boleta registrada en el sistema.
        No reemplaza el DTE oficial ni acredita por sí solo su validez tributaria ante el SII.
    </div>
</body>
</html>
