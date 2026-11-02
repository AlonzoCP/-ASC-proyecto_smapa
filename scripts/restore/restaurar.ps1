<#
.SYNOPSIS
    Restaura la base de datos de SMAPA hasta un momento dado.

.DESCRIPTION
    Equivale a restaurar.sh de la Unidad 1. Pasos:
      1. Silencia las alertas 15 minutos (la restauración detiene la API).
      2. El contenedor "backup" arma el archivo de restauración: el último
         respaldo completo anterior a -Hasta + los binlogs hasta ese segundo.
      3. Pide confirmación (escribir RESTAURAR).
      4. Detiene los microservicios (nadie escribe durante la restauración),
         verifica el checksum y aplica el archivo en MySQL.
      5. Vuelve a levantar los microservicios y comprueba la API.
      6. Toma un respaldo completo nuevo: punto de partida limpio.

.PARAMETER Hasta
    Momento hasta el que se recuperan los datos, en hora de Chile, con el
    formato "AAAA-MM-DD HH:MM:SS". Debe ser ANTES del incidente (por ejemplo,
    un segundo antes de un borrado accidental). Sin este parámetro, el script
    muestra los respaldos disponibles.

.PARAMETER Confirmado
    No pide escribir RESTAURAR (lo usa simulacro-restore.ps1).

.EXAMPLE
    .\scripts\restore\restaurar.ps1

.EXAMPLE
    .\scripts\restore\restaurar.ps1 -Hasta "2026-11-03 10:15:00"
#>
param(
    [string]$Hasta,
    [switch]$Confirmado
)

$ErrorActionPreference = 'Continue'
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Raiz = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $Raiz

function Write-Paso([string]$Texto) { Write-Host ""; Write-Host "==> $Texto" -ForegroundColor Cyan }
function Write-Ok([string]$Texto)   { Write-Host "    OK  $Texto" -ForegroundColor Green }
function Write-Aviso([string]$Texto){ Write-Host "    !   $Texto" -ForegroundColor Yellow }
function Stop-Restore([string]$Texto) { Write-Host ""; Write-Host "ERROR: $Texto" -ForegroundColor Red; exit 1 }

# Puerto del gateway (GATEWAY_PORT en .env; por defecto 80)
$Puerto = '80'
if (Test-Path '.env') {
    $linea = Select-String -Path '.env' -Pattern '^GATEWAY_PORT=(\d+)' | Select-Object -First 1
    if ($linea) { $Puerto = $linea.Matches[0].Groups[1].Value }
}
$Microservicios = @('auth-clientes', 'reclamos', 'lecturas')

# El contenedor de respaldos debe estar en ejecución
& docker compose exec -T backup true *> $null
if ($LASTEXITCODE -ne 0) { Stop-Restore 'el contenedor "backup" no está en ejecución (docker compose ps backup).' }

# -------------------------------------------------------------
# Sin -Hasta: mostrar lo disponible y terminar
# -------------------------------------------------------------
if (-not $Hasta) {
    Write-Host "Respaldos completos disponibles (se puede restaurar a cualquier momento" -ForegroundColor Cyan
    Write-Host "posterior al más antiguo, hasta el último segundo registrado):" -ForegroundColor Cyan
    & docker compose exec -T backup sh -c 'ls -1 /respaldos/completos | grep -v sha256'
    Write-Host ""
    Write-Host "Últimas líneas del registro de respaldos:" -ForegroundColor Cyan
    & docker compose exec -T backup tail -n 5 /respaldos/respaldos.log
    Write-Host ""
    Write-Host "Uso:  .\scripts\restore\restaurar.ps1 -Hasta 'AAAA-MM-DD HH:MM:SS'"
    exit 0
}

try {
    $momento = [datetime]::ParseExact($Hasta, 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
} catch {
    Stop-Restore "fecha no válida: '$Hasta'. Formato: AAAA-MM-DD HH:MM:SS (por ejemplo 2026-11-03 10:15:00)"
}
if ($momento -gt (Get-Date)) { Stop-Restore 'la fecha indicada está en el futuro.' }

# -------------------------------------------------------------
# 1. Silenciar alertas (la API estará detenida unos segundos)
# -------------------------------------------------------------
Write-Paso 'Silenciando alertas por 15 minutos'
& (Join-Path $PSScriptRoot '..\demo\silenciar.ps1') -Minutos 15 -Motivo 'Restauracion de base de datos' | Out-Host

# -------------------------------------------------------------
# 2. Preparar el archivo de restauración
# -------------------------------------------------------------
Write-Paso "Preparando la restauración hasta $Hasta"
$salida = & docker compose exec -T backup preparar-restore.sh $Hasta
if ($LASTEXITCODE -ne 0) { Stop-Restore 'no se pudo preparar la restauración (el motivo se indica arriba).' }
$datos = @{}
foreach ($l in $salida) { if ($l -match '^([A-Z]+)=(.*)$') { $datos[$Matches[1]] = $Matches[2] } }
$Archivo = $datos['ARCHIVO']
if ($Archivo -notmatch '^restore-\d{8}-\d{6}\.sql\.gz$') { Stop-Restore "respuesta inesperada del contenedor de respaldos: $salida" }
Write-Ok "Respaldo completo:  $($datos['COMPLETO'])"
Write-Ok "Binlogs a aplicar:  $($datos['BINLOGS']) (cambios hasta $($datos['HASTA']))"
Write-Ok "Archivo preparado:  $Archivo"

# -------------------------------------------------------------
# 3. Confirmación
# -------------------------------------------------------------
if (-not $Confirmado) {
    Write-Host ""
    Write-Aviso 'La base de datos actual se REEMPLAZARÁ por su estado de ese momento.'
    Write-Aviso 'Los cambios posteriores a esa hora se perderán.'
    $respuesta = Read-Host '    Escriba RESTAURAR para continuar'
    if ($respuesta -cne 'RESTAURAR') { Write-Aviso 'Cancelado: no se modificó nada.'; exit 0 }
}

# -------------------------------------------------------------
# 4. Aplicar
# -------------------------------------------------------------
Write-Paso 'Deteniendo los microservicios (nadie escribe durante la restauración)'
& docker compose stop $Microservicios *> $null
Write-Ok 'Microservicios detenidos'

Write-Paso 'Verificando checksum y aplicando en MySQL'
$inicio = Get-Date
# La contraseña de root se lee DENTRO del contenedor: no pasa por la consola.
# El volumen de respaldos está montado en MySQL en solo lectura (/respaldos).
$comando = 'cd /respaldos/restore && sha256sum -c ' + $Archivo + '.sha256 && gunzip -c ' + $Archivo +
           ' | MYSQL_PWD=$MYSQL_ROOT_PASSWORD mysql -uroot --default-character-set=utf8mb4'
& docker compose exec -T mysql sh -c $comando
$codigo = $LASTEXITCODE
if ($codigo -ne 0) {
    Write-Aviso 'Falló la restauración: se vuelven a levantar los microservicios.'
    & docker compose up --detach $Microservicios *> $null
    Stop-Restore 'revise el mensaje de MySQL de arriba.'
}
Write-Ok "Base de datos restaurada en $([int]((Get-Date) - $inicio).TotalSeconds) s"

# -------------------------------------------------------------
# 5. Levantar y comprobar
# -------------------------------------------------------------
Write-Paso 'Levantando los microservicios'
& docker compose up --detach --wait --wait-timeout 180 $Microservicios *> $null
if ($LASTEXITCODE -ne 0) { Stop-Restore 'los microservicios no quedaron healthy: docker compose ps' }
try {
    $api = Invoke-RestMethod -Uri "http://localhost:$Puerto/api/health" -TimeoutSec 10
    Write-Ok "API: $($api.status) - base de datos: $($api.db)"
} catch {
    Write-Aviso "La API no responde todavía en http://localhost:$Puerto/api/health"
}

# -------------------------------------------------------------
# 6. Respaldo completo nuevo
# -------------------------------------------------------------
# La restauración reescribió la base: un completo nuevo es el punto de
# partida limpio para los próximos incrementales.
Write-Paso 'Tomando un respaldo completo nuevo'
& docker compose exec -T backup respaldo-completo.sh
if ($LASTEXITCODE -eq 0) { Write-Ok 'Respaldo completo posterior a la restauración listo' }
else { Write-Aviso 'No se pudo tomar el respaldo completo: docker compose logs backup' }

Write-Host ""
Write-Host "Restauración terminada. Registro: docker compose exec backup cat /respaldos/respaldos.log" -ForegroundColor Green
exit 0
