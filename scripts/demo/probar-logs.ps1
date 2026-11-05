<#
.SYNOPSIS
    Demostración de los logs en Grafana: provoca errores reales y los muestra.

.DESCRIPTION
    1. Silencia las alertas 10 minutos (es una demostración).
    2. Detiene el microservicio "reclamos" (sus 2 réplicas).
    3. Hace peticiones a /api/tickets: el gateway responde 502 y registra
       el error ("reclamos could not be resolved").
    4. Indica dónde verlo en Grafana (dashboard "SMAPA - Logs").
    5. Al presionar Enter, vuelve a levantar "reclamos".

.PARAMETER Servicio
    Microservicio a detener (por defecto "reclamos").

.EXAMPLE
    .\scripts\demo\probar-logs.ps1
#>
param([ValidateSet('reclamos', 'auth-clientes', 'lecturas')][string]$Servicio = 'reclamos')

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

function Write-Paso([string]$Texto) { Write-Host ""; Write-Host "==> $Texto" -ForegroundColor Cyan }

$Puerto = '80'
if (Test-Path '.env') {
    $l = Select-String -Path '.env' -Pattern '^GATEWAY_PORT=(\d+)' | Select-Object -First 1
    if ($l) { $Puerto = $l.Matches[0].Groups[1].Value }
}
$Ruta = @{ 'reclamos' = '/api/tickets'; 'auth-clientes' = '/api/clientes'; 'lecturas' = '/api/medidores' }[$Servicio]

if (-not (& docker compose ps -q --status running loki)) { Write-Host 'Loki no está en ejecución (docker compose ps loki).' -ForegroundColor Red; exit 1 }

Write-Paso 'Silenciando alertas por 10 minutos (es una demostración)'
& (Join-Path $PSScriptRoot 'silenciar.ps1') -Minutos 10 -Motivo 'Demostracion de logs' | Out-Null

Write-Paso "Deteniendo $Servicio (sus 2 réplicas)"
& docker compose stop $Servicio *> $null

Write-Paso "Peticiones a $Ruta mientras $Servicio está detenido"
for ($i = 1; $i -le 5; $i++) {
    try {
        Invoke-WebRequest -Uri "http://localhost:$Puerto$Ruta" -UseBasicParsing -TimeoutSec 10 -Headers @{ Accept = 'application/json' } | Out-Null
        Write-Host "    $i. respondió (inesperado)"
    } catch {
        $codigo = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'sin respuesta' }
        Write-Host "    $i. HTTP $codigo" -ForegroundColor Yellow
    }
    Start-Sleep -Milliseconds 500
}

Write-Host ""
Write-Host "Ahora, en Grafana (http://localhost:3000) -> dashboard 'SMAPA - Logs':" -ForegroundColor Green
Write-Host "  - 'Líneas de error por servicio': sube la barra del gateway"
Write-Host "  - 'Respuestas 5xx del gateway': aparece 502 $Ruta"
Write-Host "  - 'Solo errores': '$Servicio could not be resolved' (el gateway no encuentra el servicio)"
Write-Host "  - Servicio = ${Servicio}: sus últimas líneas antes de detenerse"
Write-Host "  (los logs llegan a Grafana en unos 5 a 10 segundos)"
Write-Host ""
Read-Host "Presione Enter para volver a levantar $Servicio"

& docker compose up --detach --no-recreate --wait --wait-timeout 120 $Servicio *> $null
if ($LASTEXITCODE -eq 0) { Write-Host "$Servicio en ejecución otra vez (healthy)." -ForegroundColor Green }
else { Write-Host "No se pudo levantar ${Servicio}: docker compose logs $Servicio" -ForegroundColor Red }
