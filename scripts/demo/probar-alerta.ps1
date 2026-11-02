<#
.SYNOPSIS
    Envía una alerta de prueba a Alertmanager para comprobar que llega a Telegram.

.DESCRIPTION
    Equivale a probar_alerta.sh de la Unidad 1. Crea una alerta "warning" que
    se resuelve sola a los 2 minutos: llega un aviso de ALERTA en unos 30
    segundos y uno de RESUELTA al terminar.

.PARAMETER Nombre
    Nombre de la alerta (por defecto, PruebaSMAPA).

.EXAMPLE
    .\scripts\demo\probar-alerta.ps1

.EXAMPLE
    .\scripts\demo\probar-alerta.ps1 -Nombre PruebaDefensa
#>
param([string]$Nombre = 'PruebaSMAPA')

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

# Inicio y término en UTC, el formato que espera Alertmanager
$ahora = (Get-Date).ToUniversalTime()
$inicio = $ahora.ToString('yyyy-MM-ddTHH:mm:ssZ')
$fin = $ahora.AddMinutes(2).ToString('yyyy-MM-ddTHH:mm:ssZ')
$hora = Get-Date -Format 'dd-MM-yyyy HH:mm:ss'

# classic-mode: formato clásico de etiquetas, que no exige comillas
# (PowerShell 5.1 no pasa bien las comillas dentro de los argumentos)
& docker compose exec -T alertmanager amtool --enable-feature=classic-mode alert add $Nombre severity=warning servicio=prueba `
    "--annotation=summary=Prueba de notificacion" `
    "--annotation=description=Alerta de prueba enviada el $hora. Se resuelve sola en 2 minutos." `
    "--start=$inicio" "--end=$fin" --alertmanager.url=http://localhost:9093

if ($LASTEXITCODE -eq 0) {
    Write-Host "Alerta '$Nombre' enviada. Debe llegar a Telegram en unos 30 segundos." -ForegroundColor Green
} else {
    Write-Host 'No se pudo enviar la alerta. ¿Está en ejecución Alertmanager? (docker compose ps alertmanager)' -ForegroundColor Red
    exit 1
}
