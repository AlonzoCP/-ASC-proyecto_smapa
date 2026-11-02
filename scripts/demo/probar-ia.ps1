<#
.SYNOPSIS
    Demostración del componente de IA (pauta 4.9).

.DESCRIPTION
    1. Muestra el modelo cargado en ai-service.
    2. Evalúa casos típicos con el servicio en ejecución y los compara con la
       regla anterior de SMAPA (más del doble o menos del 30 % del promedio).
    3. Indica cómo verlo en la aplicación (Panel Interno > Lecturas).

    Con -Respaldo, además demuestra la continuidad: detiene la IA, muestra
    que lecturas sigue funcionando con la regla de promedio y la vuelve a
    levantar.

.EXAMPLE
    .\scripts\demo\probar-ia.ps1

.EXAMPLE
    .\scripts\demo\probar-ia.ps1 -Respaldo
#>
param([switch]$Respaldo)

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

function Write-Paso([string]$Texto) { Write-Host ""; Write-Host "==> $Texto" -ForegroundColor Cyan }

& docker compose exec -T ai-service true *> $null
if ($LASTEXITCODE -ne 0) { Write-Host 'El contenedor "ai-service" no está en ejecución (docker compose ps ai-service).' -ForegroundColor Red; exit 1 }

Write-Paso 'Casos evaluados por la IA en ejecución, comparados con la regla anterior'
& docker compose exec -T ai-service python -m app.demo
if ($LASTEXITCODE -ne 0) { Write-Host 'La demostración falló: docker compose logs ai-service' -ForegroundColor Red; exit 1 }

Write-Paso 'Cómo verlo en la aplicación'
Write-Host '    1. http://localhost  ->  Panel Interno (admin@smapa.cl / admin123)  ->  Lecturas'
Write-Host '    2. Buscar el medidor MED-998877'
Write-Host '    3. Ingresar una lectura normal (anterior + 20): mensaje verde "validada correctamente"'
Write-Host '    4. Ingresar una lectura muy alta (anterior + 70): mensaje amarillo con la explicación de la IA'
Write-Host '    5. En Grafana (http://localhost:3000), fila "Inteligencia artificial": contador de evaluaciones'

if ($Respaldo) {
    Write-Paso 'Continuidad: se detiene la IA'
    & docker compose stop ai-service *> $null
    Write-Host '    ai-service detenido. Registre ahora una lectura en el Panel Interno:'
    Write-Host '    se guarda igual y el mensaje indica "regla de respaldo: IA no disponible".'
    Write-Host '    A los 2 minutos llega a Telegram el aviso IANoDisponible (warning).'
    Read-Host '    Presione Enter para volver a levantar la IA'
    & docker compose up --detach --wait ai-service *> $null
    if ($LASTEXITCODE -eq 0) { Write-Host '    ai-service en ejecución otra vez (healthy).' -ForegroundColor Green }
    else { Write-Host '    No se pudo levantar ai-service: docker compose logs ai-service' -ForegroundColor Red }
}
