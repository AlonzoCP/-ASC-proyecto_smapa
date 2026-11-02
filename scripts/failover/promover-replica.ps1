<#
.SYNOPSIS
    Promueve la réplica de MySQL a primario cuando el primario falla.

.DESCRIPTION
    Equivale a keepalived moviendo la IP virtual de vm-db1 a vm-db2 en la
    Unidad 1. Pasos:
      1. Comprueba que la réplica esté al día.
      2. Detiene el primario si sigue encendido: nunca debe haber dos
         primarios recibiendo escrituras a la vez.
      3. Suspende los respaldos durante la contingencia.
      4. La réplica deja de replicar y acepta escrituras.
      5. Le asigna el nombre "mysql" en la red data-net: los microservicios,
         el exporter y los respaldos se conectan a ella sin reiniciar nada.
      6. Comprueba la API.

    Para volver a la normalidad: .\scripts\failover\volver-a-primario.ps1

.PARAMETER Confirmado
    No pide escribir PROMOVER.

.EXAMPLE
    docker compose stop mysql                    # simula la caída del primario
    .\scripts\failover\promover-replica.ps1
#>
param([switch]$Confirmado)

$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

function Write-Paso([string]$Texto) { Write-Host ""; Write-Host "==> $Texto" -ForegroundColor Cyan }
function Write-Ok([string]$Texto)   { Write-Host "    OK  $Texto" -ForegroundColor Green }
function Write-Aviso([string]$Texto){ Write-Host "    !   $Texto" -ForegroundColor Yellow }
function Stop-Script([string]$Texto) { Write-Host ""; Write-Host "ERROR: $Texto" -ForegroundColor Red; exit 1 }

$Red = 'smapa-data-net'
$Puerto = '80'
if (Test-Path '.env') {
    $l = Select-String -Path '.env' -Pattern '^GATEWAY_PORT=(\d+)' | Select-Object -First 1
    if ($l) { $Puerto = $l.Matches[0].Groups[1].Value }
}

# Nombres con que se conoce la réplica en data-net
function Get-NombresReplica([string]$Id) {
    $redes = (& docker inspect $Id --format '{{json .NetworkSettings.Networks}}') | ConvertFrom-Json
    $r = $redes.$Red
    return @($r.Aliases) + @($r.DNSNames) | Where-Object { $_ }
}

# Ejecuta infrastructure/database/failover.sh dentro de un contenedor MySQL
function Invoke-Failover([string]$Servicio, [string]$Accion) {
    & docker compose cp infrastructure/database/failover.sh "${Servicio}:/tmp/failover.sh" *> $null
    & docker compose exec -T $Servicio sh -c "tr -d '\015' < /tmp/failover.sh > /tmp/f.sh && sh /tmp/f.sh $Accion"
}

$Replica = (& docker compose ps -q mysql-replica)
if (-not $Replica) { Stop-Script 'el contenedor mysql-replica no está en ejecución.' }
if ((Get-NombresReplica $Replica) -contains 'mysql') { Stop-Script 'la réplica ya está promovida (contingencia activa). Para volver: .\scripts\failover\volver-a-primario.ps1' }

Write-Paso 'Estado de la réplica'
$estado = @{}
foreach ($l in (Invoke-Failover 'mysql-replica' 'estado')) { if ($l -match '^([A-Z]+)=(.*)$') { $estado[$Matches[1]] = $Matches[2] } }
if ($estado['ROL'] -ne 'replica') { Stop-Script 'mysql-replica no está en modo réplica: revise con docker compose logs mysql-replica' }
if ($estado['ATRASO'] -and $estado['ATRASO'] -ne '0' -and $estado['ATRASO'] -ne 'NULL') { Write-Aviso "La réplica iba $($estado['ATRASO']) s atrasada: esos cambios podrían faltar." }
if ($estado['IO'] -eq 'Yes') { Write-Ok 'Réplica en solo lectura y conectada al primario' }
else { Write-Ok "Réplica en solo lectura; sin conexión con el primario (esperable si cayó): $($estado['IO'])" }

$PrimarioEncendido = [bool](& docker compose ps -q --status running mysql)
if ($PrimarioEncendido) { Write-Aviso 'El primario sigue encendido: se detendrá para que no haya dos primarios.' }

if (-not $Confirmado) {
    Write-Host ""
    $r = Read-Host '    Escriba PROMOVER para que la réplica pase a ser el primario'
    if ($r -cne 'PROMOVER') { Write-Aviso 'Cancelado: no se modificó nada.'; exit 0 }
}

if ($PrimarioEncendido) {
    Write-Paso 'Deteniendo el primario'
    & docker compose stop mysql *> $null
    Write-Ok 'Primario detenido'
}

Write-Paso 'Suspendiendo los respaldos durante la contingencia'
# Los binlogs de la réplica tienen otra numeración: mezclarlos con los del
# primario confundiría una restauración. Al volver se toma un completo nuevo.
& docker compose stop backup *> $null
Write-Ok 'Contenedor backup detenido'

Write-Paso 'Promoviendo la réplica'
Invoke-Failover 'mysql-replica' 'promover'
if ($LASTEXITCODE -ne 0) { Stop-Script 'no se pudo promover la réplica (ver el mensaje de arriba).' }

Write-Paso 'Moviendo el nombre "mysql" a la réplica (equivale a la IP virtual de keepalived)'
& docker network disconnect $Red $Replica *> $null
& docker network connect --alias mysql --alias mysql-replica $Red $Replica
if ($LASTEXITCODE -ne 0) { Stop-Script "no se pudo conectar la réplica a $Red con el nombre mysql." }
Write-Ok 'Los servicios que se conectan a "mysql" ahora llegan a la réplica promovida'

Write-Paso 'Comprobando la aplicación'
$ok = $false
for ($i = 0; $i -lt 10 -and -not $ok; $i++) {
    try {
        $api = Invoke-RestMethod -Uri "http://localhost:$Puerto/api/health" -TimeoutSec 5
        if ($api.db -eq 'up') { $ok = $true; Write-Ok "API: $($api.status) - base de datos: $($api.db)" }
    } catch { Start-Sleep -Seconds 3 }
}
if (-not $ok) { Write-Aviso "La API aún no responde con base de datos: revise http://localhost:$Puerto/api/health" }

Write-Host ""
Write-Host "CONTINGENCIA ACTIVA: la réplica atiende lecturas y escrituras." -ForegroundColor Yellow
Write-Host "  - No inicie el contenedor mysql ni ejecute deploy.ps1 mientras dure."
Write-Host "  - Para volver a la normalidad: .\scripts\failover\volver-a-primario.ps1"
