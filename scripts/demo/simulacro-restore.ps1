<#
.SYNOPSIS
    Simulacro de desastre: borra la base de datos y la recupera.

.DESCRIPTION
    Demostración de la pauta 4.7 (respaldos y recuperación), paso a paso:
      1. Cuenta los registros de las tablas principales.
      2. Crea un ticket de prueba DESPUÉS del último respaldo completo:
         solo puede recuperarse desde los binlogs (respaldo incremental).
      3. Anota la hora (punto de restauración) y BORRA la base de datos.
      4. Muestra que la API ya no tiene base de datos.
      5. Restaura hasta la hora anotada (restaurar.ps1).
      6. Compara los conteos y busca el ticket de prueba.

    Úselo solo en el ambiente de demostración.

.PARAMETER Confirmado
    No pide escribir SIMULACRO.

.EXAMPLE
    .\scripts\demo\simulacro-restore.ps1
#>
param([switch]$Confirmado)

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..\..'))

function Write-Paso([string]$Texto) { Write-Host ""; Write-Host "==> $Texto" -ForegroundColor Cyan }
function Write-Ok([string]$Texto)   { Write-Host "    OK  $Texto" -ForegroundColor Green }
function Write-Aviso([string]$Texto){ Write-Host "    !   $Texto" -ForegroundColor Yellow }

$Puerto = '80'
if (Test-Path '.env') {
    $linea = Select-String -Path '.env' -Pattern '^GATEWAY_PORT=(\d+)' | Select-Object -First 1
    if ($linea) { $Puerto = $linea.Matches[0].Groups[1].Value }
}

# Conteo de registros (lo hace el usuario "backup", de solo lectura)
function Get-Conteo {
    $tabla = [ordered]@{}
    foreach ($l in (& docker compose exec -T backup contar.sh)) {
        $p = $l -split '\s+'
        if ($p.Count -ge 2) { $tabla[$p[0]] = [int]$p[1] }
    }
    return $tabla
}

# Ejecuta SQL como root dentro del contenedor (la contraseña no pasa por la consola).
# El SQL va por la entrada estándar: así no hay problemas de comillas en PowerShell.
function Invoke-SqlRoot([string]$Sql) {
    $Sql | & docker compose exec -T mysql sh -c 'MYSQL_PWD=$MYSQL_ROOT_PASSWORD mysql -uroot -N $MYSQL_DATABASE'
}

& docker compose exec -T backup true *> $null
if ($LASTEXITCODE -ne 0) { Write-Host 'El contenedor "backup" no está en ejecución.' -ForegroundColor Red; exit 1 }

# -------------------------------------------------------------
Write-Paso '1. Estado inicial'
$antes = Get-Conteo
$antes.GetEnumerator() | ForEach-Object { Write-Host ("    {0,-10} {1,6}" -f $_.Key, $_.Value) }
$completo = & docker compose exec -T backup sh -c 'ls -1t /respaldos/completos | grep -v sha256 | head -n 1'
Write-Ok "Último respaldo completo: $completo"

# -------------------------------------------------------------
Write-Paso '2. Ticket de prueba creado DESPUÉS del último respaldo completo'
$Marca = 'SIMULACRO-' + (Get-Date -Format 'HHmmss')
# Texto sin tildes: la entrada estándar de PowerShell 5.1 no es UTF-8
Invoke-SqlRoot "INSERT INTO tickets (numero_ticket, tipo, titulo, descripcion, created_at, updated_at) VALUES ('$Marca', 'Consulta', 'Ticket del simulacro de respaldo', 'Solo existe en los binlogs (respaldo incremental)', NOW(), NOW());" | Out-Null
$antes['tickets'] += 1
Write-Ok "Ticket $Marca creado (no está en ningún respaldo completo)"

Start-Sleep -Seconds 2
$Hasta = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
Start-Sleep -Seconds 2
Write-Ok "Punto de restauración anotado: $Hasta"

# -------------------------------------------------------------
Write-Paso '3. Desastre: se borra la base de datos completa'
if (-not $Confirmado) {
    $r = Read-Host '    Escriba SIMULACRO para borrar la base de datos'
    if ($r -cne 'SIMULACRO') { Write-Aviso 'Cancelado (el ticket de prueba quedó creado).'; exit 0 }
}
& (Join-Path $PSScriptRoot 'silenciar.ps1') -Minutos 15 -Motivo 'Simulacro de restauracion' | Out-Null
& docker compose exec -T mysql sh -c 'MYSQL_PWD=$MYSQL_ROOT_PASSWORD mysqladmin -uroot -f drop $MYSQL_DATABASE' | Out-Host
Write-Aviso 'Base de datos BORRADA'

# -------------------------------------------------------------
Write-Paso '4. La aplicación quedó sin datos'
try {
    $api = Invoke-RestMethod -Uri "http://localhost:$Puerto/api/health" -TimeoutSec 10
    Write-Aviso "API: $($api.status) - base de datos: $($api.db)"
} catch {
    Write-Aviso "API: $($_.Exception.Message)"
}
$durante = Get-Conteo
Write-Aviso ("Tablas legibles: " + $(if ($durante.Contains('sin-base')) { 'ninguna' } else { $durante.Count }))

# -------------------------------------------------------------
Write-Paso '5. Recuperación hasta el punto anotado'
$t0 = Get-Date
& (Join-Path $PSScriptRoot '..\restore\restaurar.ps1') -Hasta $Hasta -Confirmado
if ($LASTEXITCODE -ne 0) { Write-Host 'La restauración falló (ver arriba).' -ForegroundColor Red; exit 1 }
$duracion = [int]((Get-Date) - $t0).TotalSeconds

# -------------------------------------------------------------
Write-Paso '6. Comparación'
$despues = Get-Conteo
$iguales = $true
Write-Host ("    {0,-10} {1,7} {2,8}" -f 'tabla', 'antes', 'después')
foreach ($k in $antes.Keys) {
    $ok = ($antes[$k] -eq $despues[$k])
    if (-not $ok) { $iguales = $false }
    $color = if ($ok) { 'Green' } else { 'Red' }
    Write-Host ("    {0,-10} {1,7} {2,8}" -f $k, $antes[$k], $despues[$k]) -ForegroundColor $color
}
$hallado = Invoke-SqlRoot "SELECT COUNT(*) FROM tickets WHERE numero_ticket = '$Marca';"
if ("$hallado".Trim() -eq '1') { Write-Ok "El ticket $Marca se recuperó desde los binlogs" }
else { $iguales = $false; Write-Aviso "No se encontró el ticket $Marca" }

Write-Host ""
if ($iguales) {
    Write-Host "SIMULACRO EXITOSO: datos recuperados hasta $Hasta en $duracion s (sin pérdida)." -ForegroundColor Green
} else {
    Write-Host 'SIMULACRO CON DIFERENCIAS: revise la tabla de arriba.' -ForegroundColor Red
    exit 1
}
