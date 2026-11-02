<#
.SYNOPSIS
    Termina la contingencia: el primario vuelve a ser primario y la réplica,
    réplica.

.DESCRIPTION
    Se usa después de promover-replica.ps1, cuando el primario ya se puede
    encender. Pasos:
      1. Detiene los microservicios (nadie escribe durante el cambio).
      2. Quita el nombre "mysql" a la réplica y enciende el primario.
      3. El primario copia, desde la réplica, los cambios hechos durante la
         contingencia (GTID: sabe exactamente cuáles le faltan).
      4. La réplica vuelve a ser réplica del primario, en solo lectura.
      5. Levanta los microservicios, reanuda los respaldos con un respaldo
         completo nuevo y comprueba la API.

.PARAMETER Confirmado
    No pide escribir VOLVER.

.EXAMPLE
    .\scripts\failover\volver-a-primario.ps1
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
$Microservicios = @('auth-clientes', 'reclamos', 'lecturas')
$Puerto = '80'
if (Test-Path '.env') {
    $l = Select-String -Path '.env' -Pattern '^GATEWAY_PORT=(\d+)' | Select-Object -First 1
    if ($l) { $Puerto = $l.Matches[0].Groups[1].Value }
}

function Get-NombresReplica([string]$Id) {
    $redes = (& docker inspect $Id --format '{{json .NetworkSettings.Networks}}') | ConvertFrom-Json
    $r = $redes.$Red
    return @($r.Aliases) + @($r.DNSNames) | Where-Object { $_ }
}

function Invoke-Failover([string]$Servicio, [string]$Accion) {
    & docker compose cp infrastructure/database/failover.sh "${Servicio}:/tmp/failover.sh" *> $null
    & docker compose exec -T $Servicio sh -c "tr -d '\015' < /tmp/failover.sh > /tmp/f.sh && sh /tmp/f.sh $Accion"
}

$Replica = (& docker compose ps -q mysql-replica)
if (-not $Replica) { Stop-Script 'el contenedor mysql-replica no está en ejecución.' }
if (-not ((Get-NombresReplica $Replica) -contains 'mysql')) { Stop-Script 'no hay una contingencia activa (la réplica no está promovida).' }

if (-not $Confirmado) {
    Write-Host "Se detendrá la aplicación unos segundos para devolver el primario a su rol." -ForegroundColor Yellow
    $r = Read-Host '    Escriba VOLVER para continuar'
    if ($r -cne 'VOLVER') { Write-Host 'Cancelado: no se modificó nada.'; exit 0 }
}

Write-Paso 'Silenciando alertas por 10 minutos (la aplicación se detiene unos segundos)'
& (Join-Path $PSScriptRoot '..\demo\silenciar.ps1') -Minutos 10 -Motivo 'Fin de contingencia de MySQL' | Out-Null

Write-Paso 'Deteniendo los microservicios'
& docker compose stop $Microservicios *> $null
Write-Ok 'Microservicios detenidos: nadie escribe durante el cambio'

Write-Paso 'Quitando el nombre "mysql" a la réplica'
& docker network disconnect $Red $Replica *> $null
& docker network connect --alias mysql-replica $Red $Replica
if ($LASTEXITCODE -ne 0) { Stop-Script "no se pudo reconectar la réplica a $Red." }
Write-Ok 'La réplica vuelve a llamarse solo "mysql-replica"'

Write-Paso 'Encendiendo el primario'
& docker compose up --detach --no-recreate --wait --wait-timeout 180 mysql *> $null
if ($LASTEXITCODE -ne 0) { Stop-Script 'el primario no quedó healthy: docker compose logs mysql' }
Write-Ok 'Primario healthy'

Write-Paso 'El primario copia los cambios hechos durante la contingencia'
Invoke-Failover 'mysql' 'alcanzar mysql-replica'
if ($LASTEXITCODE -ne 0) {
    Write-Aviso 'El primario quedó en solo lectura y los microservicios detenidos.'
    Write-Aviso 'Para seguir atendiendo con la réplica mientras se revisa: .\scripts\failover\promover-replica.ps1 -Confirmado'
    Stop-Script 'no se pudo poner al día el primario (ver el mensaje de arriba).'
}

Write-Paso 'La réplica vuelve a ser réplica del primario'
Invoke-Failover 'mysql-replica' 'replicar mysql'
if ($LASTEXITCODE -ne 0) { Write-Aviso 'La réplica no quedó replicando: revise con docker compose logs mysql-replica (el primario ya funciona).' }

Write-Paso 'Levantando los microservicios'
& docker compose up --detach --no-recreate --wait --wait-timeout 180 $Microservicios *> $null
if ($LASTEXITCODE -ne 0) { Stop-Script 'los microservicios no quedaron healthy: docker compose ps' }
try {
    $api = Invoke-RestMethod -Uri "http://localhost:$Puerto/api/health" -TimeoutSec 10
    Write-Ok "API: $($api.status) - base de datos: $($api.db)"
} catch { Write-Aviso "La API aún no responde en http://localhost:$Puerto/api/health" }

Write-Paso 'Reanudando los respaldos con un respaldo completo nuevo'
& docker compose up --detach --no-recreate backup *> $null
Start-Sleep -Seconds 10
& docker compose exec -T backup respaldo-completo.sh
if ($LASTEXITCODE -eq 0) { Write-Ok 'Respaldos reanudados' }
else { Write-Aviso 'El respaldo completo falló: docker compose logs backup' }

Write-Host ""
Write-Host "Contingencia terminada: mysql es otra vez el primario y mysql-replica su réplica." -ForegroundColor Green
exit 0
