<#
.SYNOPSIS
    Despliega SMAPA (Unidad 2) con Docker Compose.

.DESCRIPTION
    Ejecuta, en orden, todo lo que no puede ocurrir solo al arrancar los
    contenedores:
      1. Verifica Docker Desktop y el archivo .env.
      2. Construye las imágenes.
      3. Levanta MySQL y espera a que esté "healthy".
      4. Ejecuta las migraciones UNA sola vez (desde auth-clientes).
      5. Solo la primera vez: carga el seeder y los datos de demostración.
      6. Levanta el resto del sistema y espera a que todo esté "healthy".
      7. Comprueba el sistema a través del gateway.

    Se puede ejecutar todas las veces que se quiera: si la base de datos
    ya tiene datos, no los vuelve a cargar.

.PARAMETER Reiniciar
    Borra la base de datos (volumen de MySQL) y despliega desde cero.
    Pide confirmación.

.PARAMETER SinConstruir
    No reconstruye las imágenes; usa las que ya existen.

.EXAMPLE
    .\scripts\deploy\deploy.ps1

.EXAMPLE
    .\scripts\deploy\deploy.ps1 -Reiniciar
#>
[CmdletBinding()]
param(
    [switch]$Reiniciar,
    [switch]$SinConstruir
)

# Los comandos externos (docker) informan errores con su código de salida,
# que se revisa en cada paso. 'Continue' evita que PowerShell trate como
# error los mensajes de progreso que Docker escribe en stderr.
$ErrorActionPreference = 'Continue'

# Trabajar siempre desde la raíz del repositorio (dos carpetas arriba)
$Raiz = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $Raiz

$DatosDemo = 'infrastructure/database/datos-demo.sql'

# -------------------------------------------------------------
# Funciones de apoyo
# -------------------------------------------------------------
function Write-Paso([string]$Numero, [string]$Texto) {
    Write-Host ""
    Write-Host "[$Numero] $Texto" -ForegroundColor Cyan
}
function Write-Ok([string]$Texto)    { Write-Host "    OK  $Texto" -ForegroundColor Green }
function Write-Aviso([string]$Texto) { Write-Host "    !   $Texto" -ForegroundColor Yellow }
function Stop-Despliegue([string]$Texto, [string]$Ayuda = 'Revise los registros con: docker compose logs <servicio>') {
    Write-Host ""
    Write-Host "    ERROR: $Texto" -ForegroundColor Red
    if ($Ayuda) { Write-Host "    $Ayuda" -ForegroundColor Red }
    exit 1
}

# Ejecuta "docker compose ..." y detiene el despliegue si falla
function Invoke-Compose {
    & docker compose @args
    if ($LASTEXITCODE -ne 0) { Stop-Despliegue "falló: docker compose $($args -join ' ')" }
}

# Lee el archivo .env como una tabla de variables
function Read-EnvFile([string]$Ruta) {
    $vars = @{}
    foreach ($linea in Get-Content -Path $Ruta -Encoding UTF8) {
        if ($linea -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
            $vars[$Matches[1]] = $Matches[2].Trim().Trim('"').Trim("'")
        }
    }
    return $vars
}

# Clave aleatoria de 32 bytes para APP_KEY (formato de Laravel)
function New-AppKey {
    $bytes = New-Object byte[] 32
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return 'base64:' + [Convert]::ToBase64String($bytes)
}

Write-Host "=============================================================" -ForegroundColor Cyan
Write-Host " SMAPA - Despliegue Unidad 2 (Docker Compose)"                  -ForegroundColor Cyan
Write-Host "=============================================================" -ForegroundColor Cyan

# -------------------------------------------------------------
# 1. Requisitos previos
# -------------------------------------------------------------
Write-Paso '1/7' 'Verificando requisitos'

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Stop-Despliegue 'no se encontró Docker.' 'Instale Docker Desktop y vuelva a ejecutar.'
}
& docker info --format '{{.ServerVersion}}' *> $null
if ($LASTEXITCODE -ne 0) {
    Stop-Despliegue 'Docker Desktop no está en ejecución.' 'Ábralo, espere a que indique "Engine running" y vuelva a ejecutar.'
}
Write-Ok 'Docker Desktop en ejecución'

if (-not (Test-Path '.env')) {
    # Primera vez: crear .env desde la plantilla, con una APP_KEY nueva
    $plantilla = Get-Content -Path '.env.example' -Raw -Encoding UTF8
    $plantilla = $plantilla -replace '(?m)^APP_KEY=.*$', ('APP_KEY=' + (New-AppKey))
    [IO.File]::WriteAllText((Join-Path $Raiz '.env'), $plantilla, (New-Object Text.UTF8Encoding $false))
    Write-Aviso 'Se creó el archivo .env con una APP_KEY nueva.'
    Write-Aviso 'Complete DB_PASSWORD y MYSQL_ROOT_PASSWORD en .env (sin el carácter $) y vuelva a ejecutar.'
    exit 1
}

$Vars = Read-EnvFile '.env'
$pendientes = @($Vars.Keys | Where-Object { $Vars[$_] -like 'cambiar-*' -or $Vars[$_] -like 'base64:cambiar*' })
if ($pendientes.Count -gt 0) {
    Stop-Despliegue "complete estas variables en .env: $($pendientes -join ', ')" 'Edite el archivo .env y vuelva a ejecutar.'
}
foreach ($clave in 'DB_PASSWORD', 'MYSQL_ROOT_PASSWORD') {
    if ($Vars[$clave] -match '\$') { Stop-Despliegue "$clave no puede contener el carácter `$ (Compose lo interpreta como variable)." 'Edite el archivo .env y vuelva a ejecutar.' }
}
$Puerto = if ($Vars['GATEWAY_PORT']) { $Vars['GATEWAY_PORT'] } else { '80' }
Write-Ok 'Archivo .env completo'

Invoke-Compose config --quiet
Write-Ok 'docker-compose.yml válido'

# -------------------------------------------------------------
# 2. Reinicio opcional y construcción de imágenes
# -------------------------------------------------------------
if ($Reiniciar) {
    Write-Paso '2/7' 'Reinicio completo (se borrará la base de datos)'
    $respuesta = Read-Host '    Escriba REINICIAR para confirmar'
    if ($respuesta -cne 'REINICIAR') { Write-Aviso 'Cancelado por el usuario.'; exit 0 }
    Invoke-Compose down --volumes --remove-orphans
    Write-Ok 'Contenedores y volumen de datos eliminados'
}

if ($SinConstruir) {
    Write-Paso '2/7' 'Construcción de imágenes omitida (-SinConstruir)'
} else {
    Write-Paso '2/7' 'Construyendo imágenes (la primera vez tarda varios minutos)'
    Invoke-Compose build
    Write-Ok 'Imágenes construidas'
}

# -------------------------------------------------------------
# 3. Base de datos
# -------------------------------------------------------------
Write-Paso '3/7' 'Iniciando MySQL'
Invoke-Compose up --detach --wait --wait-timeout 180 mysql
Write-Ok 'MySQL healthy'

# ¿La base ya tiene datos? Si la tabla de migraciones no existe,
# "migrate:status" termina con error: es la primera vez.
& docker compose run --rm --no-deps auth-clientes php artisan migrate:status *> $null
$PrimeraVez = ($LASTEXITCODE -ne 0)

# -------------------------------------------------------------
# 4. Migraciones (una sola vez, desde un único servicio)
# -------------------------------------------------------------
# Los tres servicios comparten la base de datos y tienen las mismas
# migraciones: se ejecutan solo desde auth-clientes. Si se ejecutaran al
# arrancar cada réplica, varias intentarían crear las mismas tablas a la vez.
Write-Paso '4/7' 'Aplicando migraciones (auth-clientes)'
Invoke-Compose run --rm --no-deps auth-clientes php artisan migrate --force
Write-Ok 'Esquema de base de datos al día'

# -------------------------------------------------------------
# 5. Datos iniciales (solo la primera vez)
# -------------------------------------------------------------
if ($PrimeraVez) {
    Write-Paso '5/7' 'Cargando datos iniciales (primera ejecución)'

    # Seeder completo: usuarios base, clientes, cuentas, lecturas, boletas y tickets
    Invoke-Compose run --rm --no-deps reclamos php artisan db:seed --force
    Write-Ok 'Seeder de Laravel cargado'

    # Datos de demostración. Van DESPUÉS de las migraciones porque el
    # archivo solo inserta filas: no crea tablas.
    if (Test-Path $DatosDemo) {
        Invoke-Compose cp $DatosDemo mysql:/tmp/datos-demo.sql
        # La contraseña se lee dentro del contenedor: no pasa por la consola
        Invoke-Compose exec -T mysql sh -c 'MYSQL_PWD=$MYSQL_ROOT_PASSWORD mysql -uroot --default-character-set=utf8mb4 $MYSQL_DATABASE < /tmp/datos-demo.sql && rm -f /tmp/datos-demo.sql'
        Write-Ok "Datos de demostración importados ($DatosDemo)"
    } else {
        Write-Aviso "No se encontró $DatosDemo; se omiten los datos de demostración."
    }
} else {
    Write-Paso '5/7' 'Datos iniciales: la base ya tiene datos, no se modifican'
}

# -------------------------------------------------------------
# 6. Resto del sistema
# -------------------------------------------------------------
Write-Paso '6/7' 'Iniciando microservicios, frontend y gateway'
Invoke-Compose up --detach --wait --wait-timeout 180
Write-Ok 'Todos los servicios healthy'

# -------------------------------------------------------------
# 7. Verificación a través del gateway
# -------------------------------------------------------------
Write-Paso '7/7' 'Verificando a través del gateway'
$Base = "http://localhost:$Puerto"
try {
    $gw = Invoke-RestMethod -Uri "$Base/health" -TimeoutSec 10
    Write-Ok "Gateway: $($gw.status)"
    $api = Invoke-RestMethod -Uri "$Base/api/health" -TimeoutSec 10
    Write-Ok "API: $($api.status) - base de datos: $($api.db) - atendió: $($api.node)"
    $web = Invoke-WebRequest -Uri "$Base/" -UseBasicParsing -TimeoutSec 10
    Write-Ok "Frontend: HTTP $($web.StatusCode)"
} catch {
    Stop-Despliegue "el sistema no responde en $Base ($($_.Exception.Message))"
}

Write-Host ""
& docker compose ps --format 'table {{.Name}}\t{{.Status}}'
Write-Host ""
Write-Host "=============================================================" -ForegroundColor Green
Write-Host " SMAPA disponible en $Base"                                     -ForegroundColor Green
Write-Host "   Panel Interno:     admin@smapa.cl / admin123"
Write-Host "   Sucursal Virtual:  RUT 15432876-5 / Demo2026!Smapa"
Write-Host "=============================================================" -ForegroundColor Green
