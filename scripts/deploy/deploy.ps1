<#
.SYNOPSIS
    Despliega SMAPA (Unidad 2) con Docker Compose.

.DESCRIPTION
    Ejecuta, en orden, todo lo que no puede ocurrir solo al arrancar los
    contenedores:
      1. Verifica Docker Desktop y el archivo .env (agrega las variables
         nuevas que falten) y prepara los secretos de Telegram.
      2. Construye las imágenes.
      3. Levanta MySQL y espera a que esté "healthy".
      4. Ejecuta las migraciones UNA sola vez (desde auth-clientes) y
         crea los usuarios de servicio de MySQL (exporter, respaldos y
         replicación) y configura la réplica de MySQL.
      5. Solo la primera vez: carga el seeder y los datos de demostración.
      6. Levanta el resto del sistema y espera a que todo esté "healthy".
      7. Comprueba la aplicación a través del gateway y el monitoreo.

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
# La salida de docker viene en UTF-8: sin esto, PowerShell 5.1 muestra mal las tildes
[Console]::OutputEncoding = [Text.Encoding]::UTF8

# Trabajar siempre desde la raíz del repositorio (dos carpetas arriba)
$Raiz = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Set-Location $Raiz

$DatosDemo = 'infrastructure/database/datos-demo.sql'
$Usuarios  = 'infrastructure/database/usuarios.sh'

# Redes con subred fija (docker-compose.yml). Si ya existen con otra
# subred (despliegues anteriores), hay que recrearlas.
$Redes = @{
    'smapa-frontend-net'   = '172.29.10.0/24'
    'smapa-backend-net'    = '172.29.20.0/24'
    'smapa-data-net'       = '172.29.30.0/24'
    'smapa-monitoring-net' = '172.29.40.0/24'
}

# cAdvisor es opcional (perfil "recursos" de docker-compose.yml): con el
# almacén de imágenes de containerd de Docker Desktop puede no ver los
# contenedores. Si falla, no detiene el despliegue: se informa como aviso.
$PerfilOpcional = 'recursos'

# Contraseñas de usuarios de servicio de MySQL: se generan automáticamente
$ClavesInternas = @('MYSQL_EXPORTER_PASSWORD', 'MYSQL_BACKUP_PASSWORD', 'MYSQL_REPLICATION_PASSWORD')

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

# Lee un archivo KEY=valor como una tabla de variables
function Read-EnvFile([string]$Ruta) {
    $vars = [ordered]@{}
    foreach ($linea in Get-Content -Path $Ruta -Encoding UTF8) {
        if ($linea -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
            $vars[$Matches[1]] = $Matches[2].Trim().Trim('"').Trim("'")
        }
    }
    return $vars
}

# Escribe un archivo de texto en UTF-8 sin BOM (lo que esperan los contenedores)
function Write-Utf8([string]$Ruta, [string]$Texto) {
    [IO.File]::WriteAllText((Join-Path $Raiz $Ruta), $Texto, (New-Object Text.UTF8Encoding $false))
}

# Clave aleatoria de 32 bytes para APP_KEY (formato de Laravel)
function New-AppKey {
    $bytes = New-Object byte[] 32
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return 'base64:' + [Convert]::ToBase64String($bytes)
}

# Contraseña aleatoria de letras y números (sin caracteres que Compose o sh interpreten)
function New-Clave([int]$Largo = 24) {
    $abc = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    $bytes = New-Object byte[] $Largo
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return -join ($bytes | ForEach-Object { $abc[$_ % $abc.Length] })
}

# Reemplaza el valor de una variable en .env, conservando el resto del archivo
function Set-EnvValue([string]$Clave, [string]$Valor) {
    $ruta = Join-Path $Raiz '.env'
    $texto = [IO.File]::ReadAllText($ruta)
    $texto = [regex]::Replace($texto, "(?m)^$Clave=.*$", "$Clave=$Valor")
    [IO.File]::WriteAllText($ruta, $texto, (New-Object Text.UTF8Encoding $false))
}

function Test-Pendiente([string]$Valor) { return ($Valor -like 'cambiar-*' -or $Valor -like 'base64:cambiar*' -or -not $Valor) }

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
    foreach ($interna in $ClavesInternas) {
        $plantilla = $plantilla -replace "(?m)^$interna=.*$", ("$interna=" + (New-Clave))
    }
    Write-Utf8 '.env' $plantilla
    Write-Aviso 'Se creó el archivo .env con una APP_KEY nueva.'
    Write-Aviso 'Complete las contraseñas (valores "cambiar-...") en .env, sin el carácter $, y vuelva a ejecutar.'
    Write-Aviso 'Los datos de Telegram son opcionales: sin ellos, las alertas no llegan al grupo.'
    exit 1
}

# Variables nuevas: un .env creado antes de una actualización no las tiene.
# Se agregan al final con su valor de plantilla, para completarlas.
$Plantilla = Read-EnvFile '.env.example'
$Vars = Read-EnvFile '.env'
$nuevas = @($Plantilla.Keys | Where-Object { -not $Vars.Contains($_) })
if ($nuevas.Count -gt 0) {
    $agregar = "`n# Agregadas por deploy.ps1 ($(Get-Date -Format 'yyyy-MM-dd')): ver .env.example`n"
    foreach ($k in $nuevas) { $agregar += "$k=$($Plantilla[$k])`n" }
    [IO.File]::AppendAllText((Join-Path $Raiz '.env'), $agregar, (New-Object Text.UTF8Encoding $false))
    $Vars = Read-EnvFile '.env'
    Write-Aviso "Se agregaron variables nuevas a .env: $($nuevas -join ', ')"
}

# Las contraseñas de los usuarios de servicio son internas (nadie las
# escribe): se generan solas
foreach ($interna in $ClavesInternas) {
    if (Test-Pendiente $Vars[$interna]) {
        Set-EnvValue $interna (New-Clave)
        $Vars = Read-EnvFile '.env'
        Write-Ok "Contraseña generada en .env: $interna"
    }
}

# Telegram es opcional; el resto es obligatorio
$pendientes = @($Vars.Keys | Where-Object { $_ -notlike 'TELEGRAM_*' -and (Test-Pendiente $Vars[$_]) })
if ($pendientes.Count -gt 0) {
    Stop-Despliegue "complete estas variables en .env: $($pendientes -join ', ')" 'Edite el archivo .env y vuelva a ejecutar.'
}
foreach ($clave in @('DB_PASSWORD', 'MYSQL_ROOT_PASSWORD', 'GRAFANA_ADMIN_PASSWORD') + $ClavesInternas) {
    if ($Vars[$clave] -match '[\$''"\\ ]') {
        Stop-Despliegue "$clave no puede contener `$, comillas, barras invertidas ni espacios." 'Edite el archivo .env y vuelva a ejecutar.'
    }
}
$Puerto = if ($Vars['GATEWAY_PORT']) { $Vars['GATEWAY_PORT'] } else { '80' }
Write-Ok 'Archivo .env completo'

# Segunda ubicación de los respaldos: una carpeta de Windows (fuera de Docker),
# para que una copia sobreviva aunque se borren los volúmenes
$DirRespaldos = if ($Vars['BACKUP_HOST_DIR']) { $Vars['BACKUP_HOST_DIR'] } else { './backups' }
New-Item -ItemType Directory -Force -Path $DirRespaldos | Out-Null
Write-Ok "Carpeta de respaldos en Windows: $((Resolve-Path $DirRespaldos).Path)"

# Secretos de Telegram: archivos fuera de Git que Alertmanager lee en /run/secrets
New-Item -ItemType Directory -Force -Path (Join-Path $Raiz 'secrets') | Out-Null
$TelegramListo = -not (Test-Pendiente $Vars['TELEGRAM_BOT_TOKEN']) -and ($Vars['TELEGRAM_CHAT_ID'] -match '^-?\d+$')
if ($TelegramListo) {
    Write-Utf8 'secrets/telegram_bot_token' $Vars['TELEGRAM_BOT_TOKEN']
    Write-Utf8 'secrets/telegram_chat_id' $Vars['TELEGRAM_CHAT_ID']
    Write-Ok 'Secretos de Telegram preparados'
} else {
    Write-Utf8 'secrets/telegram_bot_token' 'sin-configurar'
    Write-Utf8 'secrets/telegram_chat_id' '0'
    Write-Aviso 'Telegram sin configurar: las alertas se verán en Grafana y Prometheus, pero no llegarán al grupo.'
}

Invoke-Compose config --quiet
Write-Ok 'docker-compose.yml válido'

# Contingencia de MySQL activa (la réplica atiende como primario): desplegar
# ahora encendería el primario antiguo y habría dos primarios
$IdReplica = (& docker compose ps -q mysql-replica 2>$null)
if ($IdReplica) {
    $redes = (& docker inspect $IdReplica --format '{{json .NetworkSettings.Networks}}' 2>$null) | ConvertFrom-Json
    $nombres = @($redes.'smapa-data-net'.Aliases) + @($redes.'smapa-data-net'.DNSNames)
    if ($nombres -contains 'mysql') {
        Stop-Despliegue 'hay una contingencia de MySQL activa (la réplica está promovida).' 'Primero termine la contingencia: .\scripts\failover\volver-a-primario.ps1'
    }
}

# -------------------------------------------------------------
# 2. Reinicio opcional y construcción de imágenes
# -------------------------------------------------------------
if ($Reiniciar) {
    Write-Paso '2/7' 'Reinicio completo (se borrará la base de datos)'
    $respuesta = Read-Host '    Escriba REINICIAR para confirmar'
    if ($respuesta -cne 'REINICIAR') { Write-Aviso 'Cancelado por el usuario.'; exit 0 }
    Invoke-Compose --profile $PerfilOpcional down --volumes --remove-orphans
    Write-Ok 'Contenedores y volúmenes eliminados'
    # Los respaldos de Windows son de la base que se acaba de borrar: se
    # guardan aparte (no se pierden) para no mezclarlos con los nuevos
    if (Get-ChildItem -Path $DirRespaldos -Force -ErrorAction SilentlyContinue) {
        $anterior = "$((Resolve-Path $DirRespaldos).Path.TrimEnd('\'))-anterior-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Move-Item -Path $DirRespaldos -Destination $anterior
        New-Item -ItemType Directory -Force -Path $DirRespaldos | Out-Null
        Write-Ok "Respaldos de la base anterior guardados en $anterior"
    }
} else {
    # Redes de un despliegue anterior con otra subred: se recrean
    # (docker compose down las borra; los volúmenes y los datos se conservan)
    $recrear = @()
    foreach ($red in $Redes.Keys) {
        $actual = & docker network inspect $red --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}' 2>$null
        if ($LASTEXITCODE -eq 0 -and $actual -and $actual -ne $Redes[$red]) { $recrear += "$red ($actual)" }
    }
    if ($recrear.Count -gt 0) {
        Write-Paso '2/7' 'Actualizando las redes a sus subredes fijas'
        Write-Aviso "Redes con otra subred: $($recrear -join ', ')"
        Invoke-Compose --profile $PerfilOpcional down --remove-orphans
        Write-Ok 'Contenedores detenidos y redes eliminadas (los datos se conservan)'
    }
}

if ($SinConstruir) {
    Write-Paso '2/7' 'Construcción de imágenes omitida (-SinConstruir)'
} else {
    Write-Paso '2/7' 'Construyendo imágenes (la primera vez tarda varios minutos)'
    Invoke-Compose build
    Write-Ok 'Imágenes construidas'
}

# Imágenes publicadas (MySQL y monitoreo): se descargan ANTES de levantar
# nada. Si una etiqueta no existe, el error aparece aquí y nombra la imagen,
# en vez de interrumpir el arranque a mitad de camino.
& docker compose pull --ignore-buildable --quiet
if ($LASTEXITCODE -eq 0) {
    Write-Ok 'Imágenes publicadas descargadas'
} else {
    # Docker Hub puede fallar por un momento (red, VPN, proxy). Si todas las
    # imágenes ya están en este equipo, se sigue con ellas.
    $faltan = @()
    foreach ($img in (& docker compose --profile $PerfilOpcional config --images)) {
        & docker image inspect $img *> $null
        if ($LASTEXITCODE -ne 0) { $faltan += $img }
    }
    if ($faltan.Count -gt 0) {
        Stop-Despliegue "no se pudieron descargar estas imágenes y no están en el equipo: $($faltan -join ', ')" 'Revise la conexión a internet (Docker Hub) y vuelva a intentarlo; si persiste, revise la etiqueta en docker-compose.yml.'
    }
    Write-Aviso 'No se pudo consultar Docker Hub, pero todas las imágenes ya están en el equipo: se continúa con ellas.'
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
# 4. Migraciones y usuarios de servicio
# -------------------------------------------------------------
# Los tres servicios comparten la base de datos y tienen las mismas
# migraciones: se ejecutan solo desde auth-clientes. Si se ejecutaran al
# arrancar cada réplica, varias intentarían crear las mismas tablas a la vez.
Write-Paso '4/7' 'Aplicando migraciones (auth-clientes) y usuarios de servicio'
Invoke-Compose run --rm --no-deps auth-clientes php artisan migrate --force
Write-Ok 'Esquema de base de datos al día'

# Usuario de solo lectura para mysqld-exporter. El script se ejecuta dentro
# del contenedor y lee las contraseñas de sus variables. "tr -d \015" quita
# los saltos de línea de Windows por si el archivo se guardó con CRLF.
Invoke-Compose cp $Usuarios mysql:/tmp/usuarios.sh
Invoke-Compose exec -T mysql sh -c 'tr -d \\015 < /tmp/usuarios.sh | sh && rm -f /tmp/usuarios.sh'
Write-Ok 'Usuarios de servicio listos: exporter (monitoreo), backup (respaldos) y replicador'

# Réplica de MySQL (vm-db2): la primera vez copia la base completa desde el
# primario; después solo comprueba que siga replicando
Invoke-Compose up --detach --wait --wait-timeout 180 mysql-replica
Invoke-Compose cp infrastructure/database/replica.sh mysql-replica:/tmp/replica.sh
Invoke-Compose exec -T mysql-replica sh -c 'tr -d \\015 < /tmp/replica.sh | sh && rm -f /tmp/replica.sh'
Write-Ok 'Réplica de MySQL replicando en solo lectura'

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
Write-Paso '6/7' 'Iniciando microservicios, frontend, gateway, respaldos y monitoreo'
Invoke-Compose up --detach --wait --wait-timeout 240
Write-Ok 'Servicios principales, respaldos y monitoreo healthy'

# Prometheus y Alertmanager leen su configuración solo al arrancar, y Compose
# no los recrea si su definición no cambió. Además, un archivo montado desde
# Windows puede no actualizarse dentro de un contenedor en ejecución. Por eso
# se reinician siempre: así usan la configuración vigente (el historial se
# conserva en sus volúmenes).
Invoke-Compose restart prometheus alertmanager
Invoke-Compose up --detach --wait --wait-timeout 120 prometheus alertmanager
Write-Ok 'Prometheus y Alertmanager con la configuración vigente'

# cAdvisor (opcional): se intenta aparte para que una falla no detenga nada
& docker compose --profile $PerfilOpcional up --detach cadvisor *> $null
$CadvisorIniciado = ($LASTEXITCODE -eq 0)
if ($CadvisorIniciado) { Write-Ok 'cAdvisor iniciado (en el paso 7 se comprueba si ve los contenedores)' }
else { Write-Aviso 'cAdvisor no pudo iniciar: docker compose --profile recursos logs cadvisor (el resto funciona)' }

# -------------------------------------------------------------
# 7. Verificación
# -------------------------------------------------------------
Write-Paso '7/7' 'Verificando la aplicación y el monitoreo'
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

try {
    $graf = Invoke-RestMethod -Uri 'http://localhost:3000/api/health' -TimeoutSec 10
    Write-Ok "Grafana: base de datos $($graf.database), versión $($graf.version)"
} catch {
    Write-Aviso "Grafana no responde en http://localhost:3000: docker compose logs grafana"
}

# Prometheus tarda unos segundos en consultar cada objetivo por primera vez
try {
    for ($i = 0; $i -lt 12; $i++) {
        $objetivos = (Invoke-RestMethod -Uri 'http://localhost:9090/api/v1/targets?state=active' -TimeoutSec 10).data.activeTargets
        if (-not ($objetivos | Where-Object { $_.health -eq 'unknown' })) { break }
        Start-Sleep -Seconds 5
    }
    $arriba = @($objetivos | Where-Object { $_.health -eq 'up' })
    $abajo  = @($objetivos | Where-Object { $_.health -ne 'up' })
    Write-Ok "Prometheus: $($arriba.Count) de $($objetivos.Count) objetivos arriba"
    foreach ($o in $abajo) { Write-Aviso "Objetivo abajo: $($o.labels.job) $($o.labels.instance) ($($o.lastError))" }
} catch {
    Write-Aviso "Prometheus no responde en http://localhost:9090: docker compose logs prometheus"
}

# Logs: Alloy debe estar enviando los logs de los contenedores a Loki
# (Prometheus lee el contador de líneas recibidas de Loki cada 15 s)
$lineas = 0
for ($i = 0; $i -lt 12 -and $lineas -eq 0; $i++) {
    try {
        $r = Invoke-RestMethod -Uri 'http://localhost:9090/api/v1/query?query=sum(loki_distributor_lines_received_total)' -TimeoutSec 5
        if ($r.data.result.Count -gt 0) { $lineas = [int][double]$r.data.result[0].value[1] }
    } catch { }
    if ($lineas -eq 0) { Start-Sleep -Seconds 5 }
}
if ($lineas -gt 0) { Write-Ok "Logs: Loki ya recibió $lineas líneas (Grafana, dashboard SMAPA - Logs)" }
else { Write-Aviso 'Loki aún no recibe logs: docker compose logs alloy' }

# Respaldos: el contenedor hace un ciclo apenas arranca (el primero es completo)
$ultimos = & docker compose exec -T backup tail -n 3 /respaldos/respaldos.log 2>$null
if ($LASTEXITCODE -eq 0 -and ($ultimos -match '\[(COMPLETO|INCREMENTAL)\] OK')) {
    Write-Ok 'Respaldos funcionando. Últimas líneas del registro:'
    foreach ($l in $ultimos) { Write-Host "        $l" }
} else {
    Write-Aviso 'Los respaldos aún no registran un ciclo correcto: docker compose logs backup'
}

# ¿cAdvisor ve los contenedores? Con containerd puede correr sin verlos.
if ($CadvisorIniciado) {
    $vistos = 0
    for ($i = 0; $i -lt 6 -and $vistos -eq 0; $i++) {
        try {
            $q = 'count(container_last_seen{name=~"smapa-.+"})'
            $r = Invoke-RestMethod -Uri ('http://localhost:9090/api/v1/query?query=' + [uri]::EscapeDataString($q)) -TimeoutSec 10
            if ($r.data.result.Count -gt 0) { $vistos = [int]$r.data.result[0].value[1] }
        } catch { }
        if ($vistos -eq 0) { Start-Sleep -Seconds 10 }
    }
    if ($vistos -gt 0) { Write-Ok "cAdvisor ve $vistos contenedores: paneles de CPU y memoria activos" }
    else { Write-Aviso 'cAdvisor no ve los contenedores (Docker Desktop con containerd): los paneles de CPU y memoria quedarán vacíos. Para diagnóstico local use: docker stats' }
}

Write-Host ""
& docker compose ps --format 'table {{.Name}}\t{{.Status}}'
Write-Host ""
Write-Host "=============================================================" -ForegroundColor Green
Write-Host " SMAPA disponible en $Base"                                     -ForegroundColor Green
Write-Host "   Panel Interno:     admin@smapa.cl / admin123"
Write-Host "   Sucursal Virtual:  RUT 15432876-5 / Demo2026!Smapa"
Write-Host " Monitoreo (solo desde este equipo):"                           -ForegroundColor Green
Write-Host "   Grafana:           http://localhost:3000  (usuario admin, contraseña de .env)"
Write-Host "   Prometheus:        http://localhost:9090"
Write-Host "   Logs:              Grafana, dashboard SMAPA - Logs (o .\scripts\demo\probar-logs.ps1)"
Write-Host " Respaldos:"                                                     -ForegroundColor Green
Write-Host "   Copia en Windows:  $((Resolve-Path $DirRespaldos).Path)"
Write-Host "   Restaurar:         .\scripts\restore\restaurar.ps1 -Hasta 'AAAA-MM-DD HH:MM:SS'"
Write-Host " Réplica de MySQL (si el primario falla):"                      -ForegroundColor Green
Write-Host "   Promover réplica:  .\scripts\failover\promover-replica.ps1"
Write-Host "   Volver a normal:   .\scripts\failover\volver-a-primario.ps1"
Write-Host " IA (consumos atípicos):"                                       -ForegroundColor Green
Write-Host "   Demostración:      .\scripts\demo\probar-ia.ps1"
if (-not $TelegramListo) { Write-Host "   Telegram:          sin configurar (TELEGRAM_* en .env)" -ForegroundColor Yellow }
Write-Host "=============================================================" -ForegroundColor Green
