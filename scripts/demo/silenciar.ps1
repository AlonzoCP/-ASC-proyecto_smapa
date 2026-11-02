<#
.SYNOPSIS
    Silencia todas las alertas durante unos minutos (mantención o apagado).

.DESCRIPTION
    Equivale a silenciar.sh de la Unidad 1. Mientras dura el silencio,
    Alertmanager sigue recibiendo las alertas, pero no las envía a Telegram.
    Úselo antes de detener servicios a propósito, para no recibir avisos falsos.

.PARAMETER Minutos
    Duración del silencio (por defecto, 15).

.PARAMETER Motivo
    Comentario que queda registrado en el silencio.

.EXAMPLE
    .\scripts\demo\silenciar.ps1

.EXAMPLE
    .\scripts\demo\silenciar.ps1 -Minutos 30 -Motivo "Mantencion de MySQL"
#>
param(
    [int]$Minutos = 15,
    [string]$Motivo = 'Mantencion programada'
)

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

$salida = & docker compose exec -T alertmanager amtool --enable-feature=classic-mode silence add 'alertname=~.+' `
    "--duration=$($Minutos)m" "--comment=$Motivo" --author=smapa `
    --alertmanager.url=http://localhost:9093
$codigo = $LASTEXITCODE
# amtool imprime un aviso junto al identificador: se extrae solo el identificador
$id = ($salida | Select-String -Pattern '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}').Matches.Value | Select-Object -First 1

if ($codigo -eq 0 -and $id) {
    Write-Host "Alertas silenciadas por $Minutos minutos (silencio $id)." -ForegroundColor Green
    Write-Host 'Para quitarlo antes: docker compose exec alertmanager amtool silence expire --alertmanager.url=http://localhost:9093 ' -NoNewline
    Write-Host $id
} else {
    Write-Host 'No se pudo crear el silencio. ¿Está en ejecución Alertmanager? (docker compose ps alertmanager)' -ForegroundColor Red
    exit 1
}
