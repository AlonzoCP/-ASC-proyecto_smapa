# Unidad 3 — Hardening, criptografía y seguridad perimetral en AWS

**Proyecto:** SMAPA (licitación 2770-120-LR26, Municipalidad de Maipú) · **Equipo 2:** Cristóbal Vidal (Integrante 1: infraestructura, red y perímetro) y Alonso Cabello (Integrante 2: aplicación, contenedores, criptografía y S3) · **Rama:** `unidad-3` · **Defensa:** 10 de diciembre de 2026

La solución de la Unidad 2 (Docker Compose) se migró a AWS, se midió tal como estaba (**antes**), se endureció y se volvió a medir con los mismos comandos (**después**). Toda la evidencia está en [`docs/evidencia/`](evidencia/README.md): cada archivo indica la fecha, el equipo y el comando exacto con que se obtuvo, y se generó con un solo script (`scripts/evidencia/capturar.sh <antes|despues> <ámbito>`).

| | Antes (07-12, 11:30–12:45) | Después (07-12, 17:30–17:55) |
| --- | --- | --- |
| Acceso público | `http://32.201.244.8` (sin HTTPS) | `https://smapa-web.duckdns.org` (Let's Encrypt, **A+** en testssl.sh) |
| Puertos abiertos desde Internet | 22 y 80 | 80 (solo redirige a HTTPS) y 443 |
| Índice Lynis Edge / Core | 60 / 60 | 68 / 74 |
| Trivy HIGH / CRITICAL (todas las imágenes) | 1271 / 50 | 847 / 17 |
| Discos EBS | sin cifrar | cifrados con KMS (llave propia) |
| Aplicación → MySQL | sin TLS | TLS 1.3 obligatorio, servidor verificado con la CA del equipo |
| Secretos | solo en `.env` | Parameter Store (SecureString con KMS), rotación probada |

Contenido: [1. Arquitectura](#1-arquitectura-en-aws-y-migración) · [2. Hardening](#2-hardening-de-instancias-y-contenedores) · [3. Criptografía y datos](#3-mapa-criptográfico-e-inventario-de-datos-ley-21719) · [4. Firewalls](#4-firewalls-y-perímetro) · [5. Antes y después](#5-comparativa-antes--después) · [6. Responsabilidad compartida](#6-modelo-de-responsabilidad-compartida) · [7. Limitaciones y apagado](#7-limitaciones-riesgos-residuales-y-apagado) · [Anexo](#anexo-cómo-reproducir-el-despliegue)

---

## 1. Arquitectura en AWS y migración

### 1.1 Entorno

- **Cuenta AWS estándar dentro de AWS Organizations**, compartida por unos 8 equipos. El equipo usa el usuario IAM `equipo2` (grupo `Estudiantes`). Región obligatoria **us-east-1** (política `SoloVirginia`); CloudFormation no está permitido, por eso toda la infraestructura se crea con scripts de AWS CLI en [`infrastructure/aws/`](../infrastructure/aws/) desde CloudShell.
- Todos los recursos se llaman `equipo-2-smapa-*` y llevan las etiquetas `Proyecto=SMAPA` y `Equipo=equipo2`, para distinguirlos de los de los otros equipos.
- **VPC por defecto** (172.31.0.0/16), por indicación del profesor: la cuota de VPC de la región estaba agotada (5/5) y él recomendó no pedir más. Dentro de ella el equipo creó **sus propias subredes y tablas de rutas**; no se modificó ninguna subred ni tabla de otro equipo (ver [sección 7](#71-limitaciones-del-entorno)).

### 1.2 Diagrama de red

```mermaid
flowchart LR
    U([Usuarios<br/>Internet]) -->|"443 HTTPS<br/>80 → 301 a HTTPS"| EIP
    A([Administración<br/>179.60.70.167/32]) -->|"22 SSH (Ed25519)"| EIP
    subgraph VPC["VPC por defecto 172.31.0.0/16 · us-east-1a"]
        subgraph PUB["Subred pública 172.31.100.0/24 · rtb-pública: 0.0.0.0/0 → IGW"]
            EIP["Elastic IP 32.201.244.8"] --- EDGE
            EDGE["EC2-Edge t3.medium · 172.31.100.10<br/>SG-Edge · UFW · DOCKER-USER<br/>gateway Nginx (termina TLS) · frontend<br/>Prometheus · Grafana · Alertmanager · Loki · Alloy<br/>NAT (iptables MASQUERADE) · bastión SSH"]
        end
        subgraph PRIV["Subred privada 172.31.101.0/24 · rtb-privada: 0.0.0.0/0 → EC2-Edge"]
            CORE["EC2-Core t3.large · 172.31.101.10 (sin IP pública)<br/>SG-Core · UFW · DOCKER-USER<br/>3 microservicios Laravel ×2 (PHP-FPM) · ai-service<br/>MySQL primario + réplica · backup · exporters · Alloy"]
        end
        EDGE -->|"9001–9006 FastCGI · 8000 IA<br/>9104/9105 métricas · 12345 Alloy · 22 SSH"| CORE
        CORE -->|"3100 logs a Loki<br/>80/443 salida por el NAT"| EDGE
    end
    IGW[[Internet Gateway<br/>por defecto]] --- EIP
    CORE -.->|"443 por el NAT de Edge<br/>respaldos con SSE-KMS"| S3[(S3 equipo-2-smapa-respaldos)]
    CORE -.-> KMS{{KMS alias/equipo-2-smapa}}
```

**Dónde termina TLS:** en el contenedor `gateway` de EC2-Edge (puerto 443 → 8443). Desde ahí al backend el tráfico viaja sin TLS por la red privada (FastCGI a Core), pero solo entre las dos IPs del equipo y filtrado por tres capas ([sección 4](#4-firewalls-y-perímetro)). Los microservicios hablan con MySQL por **TLS 1.3**, verificando el certificado del servidor con la CA del equipo, y la réplica también usa TLS (`SOURCE_SSL=1`, usuario `replicador` con `REQUIRE SSL`). Las llamadas a S3 y a KMS usan HTTPS (la política del bucket rechaza conexiones sin TLS).

| Elemento | Valor | Evidencia |
| --- | --- | --- |
| Subred pública | 172.31.100.0/24, `subnet-0feda942a07df9f01`, ruta 0.0.0.0/0 → IGW por defecto | `despues/aws/04-subredes.txt`, `05-tablas-de-rutas.txt` |
| Subred privada | 172.31.101.0/24, `subnet-065d0c4100faadca5`, ruta 0.0.0.0/0 → interfaz de EC2-Edge | ídem |
| EC2-Edge | `i-058c5ff2fa27a5e9d`, t3.medium, 30 GB gp3 cifrado, Elastic IP 32.201.244.8, comprobación origen/destino desactivada (hace NAT) | `despues/aws/01-instancias.txt`, `07-discos.txt`, `09-origen-destino-edge.txt` |
| EC2-Core | `i-0266bbdb08ea6e14c`, t3.large, 40 GB gp3 cifrado, sin IP pública | ídem |
| Sistema | Ubuntu 24.04 LTS (AMI oficial de Canonical), Docker Engine y Compose oficiales | `despues/host-ec2-*/01-sistema.txt`, `16-docker-version.txt` |

**NAT en EC2-Edge en vez de NAT Gateway.** Un NAT Gateway cobra por hora (≈ US$ 33 al mes más el tráfico) aunque no se use; Core solo necesita salida para paquetes, imágenes y S3. EC2-Edge ya está encendida y hace NAT con `iptables MASQUERADE` (servicio `smapa-nat`). El costo es que la salida de Core depende de Edge: si Edge se detiene, Core queda sin Internet (pero sigue funcionando).

### 1.3 Redes Docker y subredes de AWS

El Compose de la Unidad 2 se dividió en dos: [`compose.edge.yml`](../compose.edge.yml) (proyecto `smapa-edge`) y [`compose.core.yml`](../compose.core.yml) (proyecto `smapa-core`). Las redes conservan sus nombres y rangos, pero cada host tiene su propia copia: lo que antes se resolvía por DNS de Docker entre redes ahora pasa por la IP privada de Core.

| Red Docker | Rango | Dónde existe | Quién está | Cómo sale del host |
| --- | --- | --- | --- | --- |
| `smapa-frontend-net` | 172.29.10.0/24 | Edge | gateway, frontend | El gateway publica 80 y 443 en todas las interfaces (subred pública) |
| `smapa-backend-net` | 172.29.20.0/24 | Edge y Core (una por host) | Edge: gateway, Prometheus, blackbox. Core: 3 microservicios ×2, ai-service | En Core se publica **solo en 172.31.101.10**: 9001–9006 (PHP-FPM) y 8000 (IA), hacia la subred pública |
| `smapa-data-net` | 172.29.30.0/24, **`internal: true`** | Core | MySQL primario y réplica, backup, microservicios, exporters | No sale del host: Docker no le da ruta al exterior. MySQL no publica puertos |
| `smapa-monitoring-net` | 172.29.40.0/24 | Edge y Core | Edge: Prometheus, Grafana, Loki, Alertmanager, Alloy, exporters. Core: Alloy, ai-service, exporters | Grafana y Prometheus solo en 127.0.0.1 de Edge (túnel SSH); Loki en 172.31.100.10:3100; exporters de Core en 172.31.101.10:9104/9105 |

**Justificación frente a la pauta 3.2 ("publicar hacia el exterior únicamente los puertos del gateway").** Hacia Internet solo están publicados los puertos del gateway (80 y 443; `despues/externo/01-nmap-tcp.txt`). Core publica 10 puertos, pero **solo en su IP privada** (`despues/host-ec2-core/02-puertos-escuchando.txt`) y protegidos por tres capas independientes: SG-Core los acepta solo desde SG-Edge, la cadena `SMAPA-ENTRADA` de `DOCKER-USER` solo desde 172.31.100.10, y la subred no tiene ruta de entrada desde Internet. La alternativa (todo el Compose en un solo host) no permitía separar la base de datos en una subred privada, que es lo que pide la Parte A.

### 1.4 Identidad de las instancias y gobierno

- **Rol de instancia `equipo-2-smapa-ec2`** (con el permissions boundary `BoundaryEstudiantes` que exige la cuenta), asociado a ambas instancias. Su política `equipo-2-smapa-ec2-minimo` no usa `*` en acciones de datos: listar y leer/escribir objetos **de un solo bucket** (sin `DeleteObject`), cifrar/descifrar **con una sola llave KMS** y leer parámetros `/smapa/*`. Solo las acciones de Session Manager usan recurso `*`, porque AWS no permite acotarlas. Script: [`preparar-servicios.sh`](../infrastructure/aws/preparar-servicios.sh); evidencia en `despues/servicios/01` y `11`.
- **IMDSv2 obligatorio** (`HttpTokens=required`) en ambas; límite de saltos **1 en Edge** (ningún contenedor de Edge puede obtener las credenciales del rol) y **2 en Core** (se dejó por si un contenedor de Core necesita el rol; hoy la copia a S3 corre en el host, así que podría bajarse a 1). Comprobado desde el host: IMDSv1 → HTTP 401, IMDSv2 → 200 (`despues/host-ec2-*/14-imds.txt`).
- **Alerta de presupuesto:** AWS Budgets `equipo-2-smapa` de US$ 30 mensuales, filtrado por la etiqueta `Equipo=equipo2`, con avisos por correo al 50 % y 80 % del gasto real y al 100 % del pronosticado (`despues/servicios/12` y `13`). Limitación en la [sección 7](#71-limitaciones-del-entorno).

### 1.5 Costo estimado (on-demand, us-east-1)

| Recurso | Precio | Si queda encendido 24/7 (30 días) |
| --- | --- | --- |
| EC2-Edge t3.medium | US$ 0,0416/h | US$ 30,4 |
| EC2-Core t3.large | US$ 0,0832/h | US$ 60,7 |
| EBS gp3 70 GB | US$ 0,08 por GB-mes | US$ 5,6 (se cobra aunque las instancias estén detenidas) |
| IPv4 pública (Elastic IP) | US$ 0,005/h | US$ 3,7 (se cobra siempre mientras exista) |
| Llave KMS | US$ 1 al mes | US$ 1 |
| S3 (≈ 3 MB) y tráfico | — | < US$ 0,1 |

Con las instancias detenidas fuera de las sesiones de trabajo, el costo baja a unos US$ 10 al mes (discos, IP y llave). El procedimiento de detención y eliminación está en la [sección 7.3](#73-procedimiento-de-detención-y-eliminación).

---

## 2. Hardening de instancias y contenedores

### 2.1 Instancias (script [`infrastructure/host/endurecer-host.sh`](../infrastructure/host/endurecer-host.sh))

El script se ejecuta con `sudo` en cada instancia, detecta si es Edge o Core y es idempotente.

**SSH** (drop-in `/etc/ssh/sshd_config.d/10-smapa.conf`, validado con `sshd -t` antes de recargar). Valores efectivos según `sshd -T` (`*/host-ec2-*/05-sshd-config-efectiva.txt`):

| Directiva | Antes | Después | Por qué |
| --- | --- | --- | --- |
| `PermitRootLogin` | `without-password` | `no` | root nunca entra por SSH; se usa `ubuntu` + `sudo` |
| `PasswordAuthentication` / `KbdInteractiveAuthentication` | `no` / `no` | `no` / `no` | Solo llaves (ya venía así en la AMI; se fija explícitamente) |
| `AuthenticationMethods` | `any` | `publickey` | |
| `AllowUsers` | (sin restricción) | `ubuntu` | Ningún otro usuario puede entrar aunque tenga llave |
| `MaxAuthTries` | 6 | 3 | Menos intentos por conexión |
| `LoginGraceTime` | 120 | 30 | Menos tiempo para conexiones a medio autenticar |
| `ClientAliveInterval` / `CountMax` | 0 | 300 / 2 | Cierra sesiones abandonadas a los 10 minutos |
| `X11Forwarding` | `yes` | `no` | |
| `AllowTcpForwarding` | `yes` | `local` en Edge (túneles a Grafana y salto a Core), `no` en Core | |
| Algoritmos | incluían `hmac-sha1`, `umac-64`, `ecdh-nistp*`, CTR | Kex `sntrup761x25519` / `curve25519`; cifrados `chacha20-poly1305` / `aes-gcm`; MAC solo `-etm` | Solo algoritmos modernos con forward secrecy |
| Banner | — | `/etc/issue.net` (aviso de acceso restringido) | |

Llaves **Ed25519** (una por integrante, con frase de contraseña); `authorized_keys` contiene solo esas dos (`despues/host-ec2-*/06-llaves-autorizadas.txt`). A Core se llega solo saltando por Edge (`ProxyJump`).

**Otras medidas:**

- **fail2ban** con la jaula `sshd` (backend systemd, modo agresivo), sin bloquear las IPs del equipo (`11-fail2ban.txt`).
- **Actualizaciones:** se aplicaron los 7 parches pendientes de cada host y `unattended-upgrades` queda activo para parches de seguridad, sin reinicio automático (el reinicio se programa a mano para no cortar el servicio). Pendientes después: 0 (`13-actualizaciones-pendientes.txt`). `unattended-upgrades` ya venía instalado en la AMI; lo nuevo es su configuración y haber aplicado lo pendiente.
- **Servicios y paquetes innecesarios:** se desactivaron `multipathd`, `udisks2`, `ModemManager` y `fwupd`, y se purgaron `telnet` y `ftp`. Se mantiene `snapd` porque de él depende el agente de SSM (`03-servicios-activos.txt`).
- **Kernel (sysctl):** `kptr_restrict=2`, `dmesg_restrict=1`, BPF sin privilegios desactivado, `tcp_syncookies`, sin redirecciones ICMP ni source routing, registro de paquetes marcianos. No se toca `ip_forward` (lo necesitan Docker y el NAT).
- **Firewall de host:** UFW con política por defecto *deny* + cadena `SMAPA-ENTRADA` en `DOCKER-USER` (detalle en la [sección 4](#4-firewalls-y-perímetro)).

Resultado de Lynis (`*/host-ec2-*/21-lynis-resumen.txt`): Edge **60 → 68** y Core **60 → 74**; sugerencias 48 → 42 y 49 → 41. La advertencia que queda en Edge (PKGS-7392, "paquetes vulnerables") se explica en la [sección 7.2](#72-riesgos-residuales).

### 2.2 Contenedores (`compose.edge.yml` y `compose.core.yml`)

| Medida | Antes | Después |
| --- | --- | --- |
| `cap_drop: [ALL]` | ningún contenedor | **todos** (22). MySQL, réplica y backup recuperan solo `CHOWN`, `DAC_OVERRIDE`, `FOWNER`, `SETGID` y `SETUID`, que necesita su entrypoint para bajar de root al usuario `mysql` |
| `no-new-privileges:true` | ninguno | todos |
| `read_only: true` (con `tmpfs` donde hace falta escribir) | solo ai-service | 11 de 22: gateway, frontend, Prometheus, Alertmanager, blackbox, nginx-exporter, ai-service, los 2 mysqld-exporter y Alloy en ambos nodos. Quedan con escritura los que guardan datos o compilan vistas: MySQL ×2, backup, Laravel ×6, Grafana y Loki |
| Contenedores `privileged` | cAdvisor | **ninguno** (cAdvisor eliminado; las métricas de contenedores se obtienen de los exporters y de Loki) |
| Socket de Docker montado | Alloy en Edge y Core | **ninguno**: Alloy lee los logs desde `/var/lib/docker/containers` en solo lectura, usando las etiquetas que agrega el driver `json-file` |
| Límite de memoria | todos | todos (32 MB a 768 MB) |
| Imágenes propias | sin parches del sistema base | `apk upgrade` / `apt-get upgrade` al construir; versiones nuevas: gateway 1.4, frontend 1.3, auth-clientes 1.2, reclamos 1.2, lecturas 1.3, ai-service 1.1, backup 1.1 |

Evidencia: `antes/` y `despues/host-ec2-*/18-seguridad-contenedores.txt`.

**Escaneo de imágenes (Trivy 0.77.0, solo HIGH y CRITICAL;** `*/imagenes-ec2-*/*-trivy-resumen.txt`):

| Imagen | Antes | Después |
| --- | --- | --- |
| smapa/gateway | 1.2: 77 / 3 | 1.4: **0 / 0** |
| smapa/frontend | 1.2: 77 / 3 | 1.3: **0 / 0** |
| smapa/auth-clientes, reclamos, lecturas (c/u) | 18 / 0 | **2 / 0** |
| smapa/ai-service | 1.0: 132 / 9 | 1.1: 81 / 2 |
| smapa/backup | 1.0: 235 / 22 | 1.1: 152 / 6 |
| ghcr.io/google/cadvisor 0.56.1 | 88 / 4 | eliminada |
| mysql:8.0.40 | 263 / 5 | 263 / 5 (sin cambio, ver 7.2) |
| Imágenes de terceros de monitoreo (Grafana, Loki, Prometheus, Alertmanager, blackbox, exporters, Alloy) | 345 / 4 | 345 / 4 (sin cambio) |
| **Total** | **1271 / 50** | **847 / 17** |

Las imágenes propias que exponen la aplicación (gateway y frontend) quedaron sin vulnerabilidades HIGH ni CRITICAL. Lo que queda está en imágenes de terceros fijadas en una versión, cuya actualización se dejó fuera de alcance para no romper el monitoreo y la base de datos días antes de la defensa (sección 7.2).

**Cambios de aplicación:**

- **Se eliminó `POST /api/auth/login`**, un login genérico que el frontend no usaba: antes respondía **HTTP 500** con la página de error de Laravel; ahora el gateway responde **404** en JSON (`*/externo/05-login-generico.txt`).
- **CORS de desarrollo eliminado:** antes `/api/*` respondía `Access-Control-Allow-Origin: http://localhost:4200` con `Allow-Credentials: true`; ahora `allowed_origins => []` en los 3 servicios (el frontend se sirve desde el mismo origen) (`*/externo/04-api-health.txt`).
- **Cabeceras y límites de peticiones** en el gateway: ver [sección 4.4](#44-capa-de-aplicación-nginx).

---

## 3. Mapa criptográfico e inventario de datos (Ley 21.719)

### 3.1 Mapa criptográfico

| Dónde | Qué protege | Mecanismo y parámetros | Llaves o secretos: dónde viven y quién los rota |
| --- | --- | --- | --- |
| Navegador ↔ gateway (Edge) | Toda la aplicación y la API | **TLS 1.2 y 1.3** (1.0/1.1 y SSL desactivados), solo ECDHE + AEAD, curvas X25519/P-256/P-384, sin session tickets, HTTP/2, **HSTS 1 año** con subdominios. Certificado Let's Encrypt ECDSA P-256, emisor YE2. testssl.sh: **A+**, sin vulnerabilidades conocidas | Llave privada en `/opt/smapa/secrets/tls` (0400, uid del contenedor, fuera de Git). Renovación automática con `certbot.timer`; un gancho copia el certificado nuevo y recarga Nginx (`renew --dry-run` probado) |
| Administración ↔ instancias | Acceso SSH | Ed25519; Kex `sntrup761x25519` (poscuántico híbrido) / `curve25519`; `chacha20-poly1305` / `aes-gcm`; MAC `-etm` | Llaves privadas solo en el PC de cada integrante, con frase de contraseña. Rotación: generar llave nueva, agregarla a `authorized_keys` y quitar la antigua (se hizo el 04-12) |
| Discos EBS de Edge y Core | Sistema, `.env`, datos de MySQL, respaldos locales | AES-256 de EBS con la llave KMS del equipo `alias/equipo-2-smapa` | Llave KMS simétrica con **rotación anual automática** (próxima: 04-12-2027); su política no delega en la cuenta: solo el usuario `equipo2` y el rol de las instancias pueden usarla, los otros equipos no (`despues/servicios/02` a `04`) |
| Respaldos en S3 | Respaldos completos y binlogs de MySQL | **SSE-KMS** con la misma llave (obligatorio por política del bucket), transporte solo por TLS (`aws:SecureTransport`), versionado, Block Public Access, acceso solo para `equipo2` y el rol | Integridad: cada archivo lleva su SHA-256, que se verifica antes de restaurar. Configuración del bucket: `despues/servicios/05` a `10` |
| Réplica MySQL | Binlogs entre primario y réplica | TLS (`SOURCE_SSL=1`) con el certificado del equipo; el usuario `replicador` tiene `REQUIRE SSL`. La réplica no verifica el certificado del primario (riesgo residual, 7.2) | Contraseña en Parameter Store (3.3) |
| Microservicios ↔ MySQL | Consultas de la aplicación | **TLS 1.3** (`TLS_AES_256_GCM_SHA384`). MySQL usa un certificado ECDSA P-256 firmado por una CA propia, válido para `mysql` y `mysql-replica` (también tras un failover). Laravel lo verifica con `MYSQL_ATTR_SSL_CA`, incluido el nombre del servidor; el usuario de la aplicación tiene `REQUIRE SSL`, así que sin TLS la conexión se rechaza. Solo TLS 1.2 y 1.3 | Certificados en `/opt/smapa/secrets/mysql-tls` (llave 0400, dueño `mysql`). La llave de la CA no se guarda: para renovar se generan CA y certificado nuevos con `deploy.sh core --renovar-tls-mysql`; `deploy.sh` también los renueva solo si faltan menos de 30 días para su vencimiento (el actual vence el 11-03-2029) |
| Contraseñas de usuarios | Clientes y funcionarios | **bcrypt** (`Hash::make` de Laravel, costo 12) | — |
| Sesiones de la API | Autenticación | Tokens de Laravel Sanctum (aleatorios; en la base solo se guarda su SHA-256) | Sin expiración (`expiration => null`): riesgo residual (7.2) |
| Cookies y datos cifrados de Laravel | Sesión y cifrado simétrico | `APP_KEY` AES-256-CBC + HMAC-SHA256 | Generada con `openssl rand`; guardada en Parameter Store (3.3) |
| Contraseñas de servicio (MySQL root, app, réplica, backup, exporter, Grafana) | Acceso a servicios | Aleatorias de 24 caracteres (`openssl rand`) | **Parameter Store**, SecureString cifrado con la llave KMS del equipo (3.3); copia generada en `.env` (0600, disco cifrado) al desplegar. Nunca en Git: gitleaks 8.30.1, **0 hallazgos** en todo el historial (61 commits escaneados) |
| Repositorio de paquetes e imágenes | Cadena de suministro | Repos APT firmados; Trivy y gitleaks descargados de GitHub y verificados con SHA-256 | — |

### 3.2 Inventario de datos personales

SMAPA trata datos de clientes de un servicio sanitario. Todos los datos del entorno son **ficticios** (`infrastructure/database/datos-demo.sql`), pero el sistema está diseñado para datos reales.

| Datos | Tablas | Clasificación | Dónde están | Medidas |
| --- | --- | --- | --- | --- |
| Identificación y contacto: RUT, nombre, apellidos, correo, teléfono, dirección, comuna | `clientes`, `cuentas` | Personal | MySQL (Core), réplica, respaldos (Core y S3) | Red interna sin salida, disco cifrado, S3 cifrado, acceso por API autenticada |
| Credenciales de acceso | `users`, contraseñas de clientes | Personal, crítico | MySQL | bcrypt; login con límite de 10 intentos por minuto por IP |
| Consumo, lecturas y fotos de medidores | `lecturas`, `medidores`, `historial_medidores` | Personal (revela hábitos del hogar) | MySQL | Ídem |
| Facturación, deuda, pagos, convenios y órdenes de corte | `facturas`, `pagos`, `convenio_pagos`, `cuota_convenios`, `orden_cortes`, `dtes` | Personal financiero | MySQL | Ídem |
| **Subsidio al consumo** | `facturas.subsidio` | **Sensible**: revela la situación socioeconómica del titular | MySQL | Ídem; candidato a cifrado a nivel de columna (no implementado) |
| Medios de pago tokenizados | `suscripcion_pagos.token_pago` | Personal financiero | MySQL | No se guardan números de tarjeta, solo un token |
| Reclamos y notificaciones | `tickets`, `notificaciones` | Personal (texto libre) | MySQL | Ídem |
| Registros de acceso | Logs de Nginx y de los servicios | Personal (IP, agente de usuario) | Loki en Edge (disco cifrado) | Acceso a Grafana solo por túnel SSH |

### 3.3 Gestión de secretos (Parameter Store) y rotación

**Dónde viven.** Cada secreto es un parámetro `SecureString` de AWS Systems Manager Parameter Store, cifrado con la llave `alias/equipo-2-smapa`, con el nombre `/smapa/<instancia>/<VARIABLE>`: 6 en Core (`APP_KEY`, `DB_PASSWORD`, `MYSQL_ROOT_PASSWORD`, `MYSQL_EXPORTER_PASSWORD`, `MYSQL_BACKUP_PASSWORD`, `MYSQL_REPLICATION_PASSWORD`) y 1 en Edge (`GRAFANA_ADMIN_PASSWORD`). Parameter Store es la fuente de verdad: `deploy.sh` los lee con el rol de la instancia y los escribe en `.env` (permisos 600, disco cifrado) justo antes de levantar los contenedores. Ningún script muestra los valores.

**Quién puede qué.** El rol de las instancias solo puede **leer** `/smapa/*` y descifrar con la llave del equipo. Para la migración inicial (subir lo que ya estaba en `.env` sin que pasara por la consola ni por un chat) se le dio un permiso de escritura **temporal** (`preparar-servicios.sh secretos-abrir`), que se quitó al terminar (`secretos-cerrar`): el rol volvió a tener solo `equipo-2-smapa-ec2-minimo` (`despues/servicios/15` a `17`). Los cambios de valor se hacen desde CloudShell con el usuario `equipo2`.

**Rotación.** Un valor nuevo se genera en Parameter Store y se aplica con un despliegue:

| Secreto | Procedimiento | Estado |
| --- | --- | --- |
| `MYSQL_EXPORTER_PASSWORD`, `MYSQL_BACKUP_PASSWORD` | CloudShell: `./scripts/ops/secretos.sh rotar core <VARIABLE>`. Core: `./scripts/ops/deploy.sh core --sin-construir` (escribe `.env`, recrea MySQL y el contenedor afectado; `usuarios.sh` hace `ALTER USER`). Verificar con `./scripts/ops/secretos.sh comprobar core` | Exporter **probado el 07-12**: versión 2, exporters `healthy` |
| `DB_PASSWORD` (usuario de la aplicación) | Valor nuevo en Parameter Store (`aws ssm put-parameter --overwrite`); desplegar Core; luego `ALTER USER` del usuario de la aplicación con root dentro del contenedor `mysql`, usando su variable `MYSQL_PASSWORD` ya actualizada; verificar con `tls_app_mysql` | Documentado, no ejecutado |
| `MYSQL_ROOT_PASSWORD` | `ALTER USER root` con la contraseña actual, luego el valor nuevo en Parameter Store y desplegar (el cambio se replica a la réplica) | Documentado, no ejecutado |
| `MYSQL_REPLICATION_PASSWORD` | `ALTER USER replicador`; en la réplica `STOP REPLICA`, `CHANGE REPLICATION SOURCE TO SOURCE_PASSWORD=…`, `START REPLICA`; valor nuevo en Parameter Store | Documentado, no ejecutado |
| `GRAFANA_ADMIN_PASSWORD` | Valor nuevo en Parameter Store, desplegar Edge y `grafana cli admin reset-admin-password` dentro del contenedor (Grafana solo lee la variable al crear su base) | Documentado, no ejecutado |
| `APP_KEY` | Agregar la llave anterior a `APP_PREVIOUS_KEYS` antes de cambiarla, para no perder lo cifrado; las sesiones activas se cierran | Documentado, no ejecutado |
| Certificados TLS de MySQL | `./scripts/ops/deploy.sh core --sin-construir --renovar-tls-mysql` | Generación probada localmente |

Evidencia: `despues/cripto-ec2-core/06-secretos-parameter-store.txt` y `despues/cripto-ec2-edge/01-secretos-parameter-store.txt` (`.env` igual a Parameter Store, sin valores) y `despues/servicios/17-secretos-parametros.txt` (los 7 parámetros, tipo, llave y versión).

### 3.4 Relación con la Ley 21.719

La Ley 21.719 reforma la Ley 19.628 sobre protección de datos personales. **Su entrada en vigencia, prevista para el 1 de diciembre de 2026, fue postergada al 15 de octubre de 2027 por la Ley 21.855** (Diario Oficial, 23 de noviembre de 2026), que no cambió sus obligaciones. SMAPA, como servicio municipal, quedará sujeto a ella; estas medidas preparan ese cumplimiento:

- **Seguridad de los datos** (deber de adoptar medidas técnicas proporcionales al riesgo): cifrado en tránsito y en reposo, mínimo privilegio en IAM y en MySQL, segmentación de red, respaldos verificados.
- **Datos sensibles:** la ley incluye la situación socioeconómica entre los datos sensibles; por eso el subsidio se marca aparte y se propone cifrarlo a nivel de columna.
- **Notificación de brechas:** el registro centralizado en Loki, el registro de descartes del firewall (`SMAPA-DESCARTE:`) y fail2ban dan la información para detectar y acotar un incidente. Falta un procedimiento formal de notificación a la Agencia y a los titulares.
- **Minimización y conservación:** las versiones antiguas de los respaldos se borran a los 30 días (regla de ciclo de vida del bucket). Faltaría definir plazos de conservación para los datos vigentes.
- **Datos de prueba:** el entorno usa solo datos ficticios, como exige la pauta.

---

## 4. Firewalls y perímetro

Hay tres capas, cada una suficiente por sí sola para lo que protege, para que un error en una no deje expuesto el servicio:

1. **Security Groups** (AWS, con estado), con reglas de entrada **y de salida**.
2. **UFW** con política por defecto *deny* en el host.
3. **Cadena `SMAPA-ENTRADA` en `DOCKER-USER`**, porque Docker inserta sus propias reglas antes que las de UFW: sin esta cadena, un puerto publicado por un contenedor quedaría abierto aunque UFW lo negara.

Las reglas están en scripts, no se crearon a mano en la consola: [`endurecer-aws.sh red`](../infrastructure/aws/endurecer-aws.sh) para los Security Groups y [`endurecer-host.sh`](../infrastructure/host/endurecer-host.sh) para UFW y `DOCKER-USER` (servicio `smapa-firewall`, se aplica en cada arranque).

### 4.1 Security Groups

**SG-Edge (`sg-088f23b1e90366fbb`)**

| Sentido | Puerto | Origen / destino | Motivo |
| --- | --- | --- | --- |
| Entrada | 443 | 0.0.0.0/0 | HTTPS público |
| Entrada | 80 | 0.0.0.0/0 | Solo redirige a HTTPS y valida certificados (ACME) |
| Entrada | 22 | **179.60.70.167/32** (`ORIGEN_SSH`) | Administración |
| Entrada | 80, 443 | SG-Core | Tráfico de Core que sale por el NAT |
| Entrada | 3100 | SG-Core | Logs de Core hacia Loki |
| Salida | 80, 443 | 0.0.0.0/0 | Paquetes, imágenes, Let's Encrypt, S3 y salida NAT de Core |
| Salida | 22, 8000, 9001–9006, 9104, 9105, 12345 | SG-Core | Gateway, Prometheus y bastión hacia Core |

**SG-Core (`sg-0be02961fe9f30c26`)**

| Sentido | Puerto | Origen / destino | Motivo |
| --- | --- | --- | --- |
| Entrada | 22 | SG-Edge | SSH solo desde el bastión |
| Entrada | 9001–9006, 8000, 9104, 9105, 12345 | SG-Edge | Microservicios, IA, exporters y Alloy |
| Salida | 80, 443 | 0.0.0.0/0 | Sale por el NAT de Edge (paquetes, imágenes, S3) |
| Salida | 3100 | SG-Edge | Logs a Loki |

Antes, SG-Edge aceptaba 22 y 80 desde todo Internet y **todo el tráfico** desde las dos subredes del equipo; SG-Core aceptaba todo desde esas subredes, y ambos permitían **cualquier salida**. Los SG de ambos sentidos están encadenados por *grupo*, no por IP: si cambia la IP de una instancia, las reglas siguen valiendo. Las NACL de la VPC por defecto se dejaron como están (permiten todo) porque las comparten los otros equipos (`despues/aws/06-nacl.txt`).

### 4.2 UFW

- **Edge:** *deny* entrante por defecto; `limit 22/tcp` (máximo 6 conexiones en 30 s por IP). Los puertos de Docker se filtran en `DOCKER-USER`.
- **Core:** *deny* entrante por defecto; 22 solo desde 172.31.100.10.

### 4.3 `DOCKER-USER`

Todo lo que entra por la interfaz `ens5` hacia un contenedor pasa por `SMAPA-ENTRADA` (`despues/host-ec2-*/08-iptables-docker-user.txt`). Se usa `--ctorigdstport` porque Docker ya cambió el puerto de destino (DNAT) cuando el paquete llega a esta cadena.

- **Edge:** acepta conexiones establecidas, puertos originales 80 y 443, y todo lo que viene de Core (172.31.101.10). Además, las dos reglas del NAT permiten reenviar el tráfico de la subred privada hacia Internet.
- **Core:** acepta conexiones establecidas y, **solo desde 172.31.100.10**, los puertos 9001–9006, 8000, 9104, 9105 y 12345.
- En ambos, lo demás se **registra** (`SMAPA-DESCARTE:`, máximo 6 por minuto) y se **descarta**.

Efecto visible en el escaneo interno desde Edge (`*/interno/01-nmap-core-tcp.txt`): antes los puertos no publicados respondían *closed* (RST), porque el SG dejaba pasar todo; después responden *filtered* (descartados sin respuesta). Los 11 puertos que se ven abiertos son los permitidos para Edge.

### 4.4 Capa de aplicación (Nginx)

- **Redirección:** HTTP → `301` a HTTPS, salvo `/health` interno y la validación ACME.
- **Cabeceras** en todas las respuestas (`despues/externo/03-https-cabeceras.txt`): `Strict-Transport-Security: max-age=31536000; includeSubDomains`; `Content-Security-Policy` restrictiva (solo el propio origen, Google Fonts y el logo; un solo script en línea autorizado por su hash; `object-src 'none'`; `frame-ancestors 'self'`); `X-Content-Type-Options: nosniff`; `X-Frame-Options: SAMEORIGIN`; `Referrer-Policy: strict-origin-when-cross-origin`; `Permissions-Policy` sin cámara, micrófono, geolocalización ni pagos; `Cross-Origin-Opener-Policy: same-origin`. `Server: nginx` sin versión. La CSP se probó en el navegador sin violaciones.
- **Límite de peticiones** (`limit_req`, respuesta **429**): 30 peticiones por segundo por IP con ráfaga de 60 para toda la API, y **10 por minuto con ráfaga de 5** para los dos logins (`/api/auth/cliente/login` y `/api/auth/interno/login`), contra fuerza bruta. Prueba del 07-12 desde CloudShell, 12 intentos seguidos: los 6 primeros pasan (1 más la ráfaga de 5) y los 6 siguientes reciben **429** (`despues/externo/08-limite-login.txt`).

### 4.5 Escaneo externo (desde CloudShell)

| | Antes | Después |
| --- | --- | --- |
| Puertos TCP abiertos (de 65535) | 22 y 80 | 80 y 443 (22 filtrado: CloudShell no es `ORIGEN_SSH`) |
| HTTPS | no existe (timeout) | TLS 1.2/1.3, **A+** |
| `GET /api/health` | 200 por HTTP, con CORS de desarrollo | 301 → 200 por HTTPS, sin CORS, con todas las cabeceras |
| `POST /api/auth/login` | 500 | 404 |

Los escaneos se hicieron solo contra las IPs del equipo 2 (32.201.244.8 y 172.31.101.10).

---

## 5. Comparativa antes / después

Mismo script y mismos nombres de archivo en [`evidencia/antes/`](evidencia/antes/) y [`evidencia/despues/`](evidencia/despues/).

| Control | Antes | Después | Evidencia (`antes/` y `despues/`) |
| --- | --- | --- | --- |
| Puertos expuestos a Internet | 22, 80 | 80 (→ 443), 443 | `externo/01-nmap-tcp.txt` |
| SSH desde Internet | abierto a 0.0.0.0/0 | solo 179.60.70.167/32 | `aws/02-security-group-edge.txt` |
| SG-Core | todo desde 172.31.100.0/23 | 10 puertos, solo desde SG-Edge | `aws/03-security-group-core.txt` |
| Salida (egress) | todo a 0.0.0.0/0 | Edge: 80/443 + puertos de Core; Core: 80/443 + Loki | `aws/02-*`, `aws/03-*` |
| Puertos no permitidos en Core (vistos desde Edge) | *closed* (RST) | *filtered* (descartados) | `interno/01-nmap-core-tcp.txt` |
| HTTPS | no | TLS 1.2/1.3, ECDHE+AEAD, HSTS, A+ | `externo/03-*`, `externo/07-testssl.txt` |
| Cabeceras de seguridad | nosniff, X-Frame-Options, Referrer-Policy | + HSTS, CSP, Permissions-Policy, COOP | `externo/02-*`, `03-*` |
| CORS | `localhost:4200` con credenciales | sin CORS | `externo/04-api-health.txt` |
| Login genérico | HTTP 500 | HTTP 404 | `externo/05-login-generico.txt` |
| UFW | inactivo | activo, *deny* por defecto | `host-ec2-*/07-ufw.txt` |
| `DOCKER-USER` | solo NAT | `SMAPA-ENTRADA` con descarte y registro | `host-ec2-*/08-iptables-docker-user.txt` |
| fail2ban | no instalado | jaula `sshd` activa | `host-ec2-*/11-fail2ban.txt` |
| SSH | root sin contraseña, 6 intentos, X11 y túneles, MAC débiles | ver tabla de la sección 2.1 | `host-ec2-*/05-sshd-config-efectiva.txt` |
| Parches pendientes | 7 en cada host | 0 | `host-ec2-*/13-actualizaciones-pendientes.txt` |
| Lynis (índice, advertencias, sugerencias) | Edge 60 / 1 / 48 · Core 60 / 1 / 49 | Edge 68 / 1 / 42 · Core **74 / 0** / 41 | `host-ec2-*/21-lynis-resumen.txt` |
| Rol de instancia | ninguno | `equipo-2-smapa-ec2`, mínimo privilegio | `aws/01-instancias.txt` |
| IMDS | v2 obligatorio, hop 2 (venía de la AMI) | v2 obligatorio, hop 1 en Edge y 2 en Core | `aws/01-instancias.txt`, `host-ec2-*/14-imds.txt` |
| Discos EBS | sin cifrar | cifrados con KMS del equipo | `aws/07-discos.txt` |
| Respaldos fuera del host | no | S3 con SSE-KMS; restauración probada: conteos iguales a producción | `despues/s3/` |
| Contenedores privilegiados / con socket Docker | cAdvisor / Alloy ×2 | ninguno / ninguno | `host-ec2-*/18-seguridad-contenedores.txt` |
| `cap_drop: ALL` + `no-new-privileges` | 0 de 23 | 22 de 22 | ídem |
| Trivy HIGH / CRITICAL | 1271 / 50 | 847 / 17 | `imagenes-ec2-*/*-trivy-resumen.txt` |
| Secretos en Git (gitleaks) | 0 (54 commits escaneados) | 0 (61 commits escaneados) | `gitleaks/03-gitleaks.txt` |
| Gestión de secretos | `.env` en cada host | Parameter Store, SecureString con la llave del equipo; rol de solo lectura; rotación probada | `despues/cripto-ec2-*/`, `despues/servicios/15-17` |
| Aplicación → MySQL | sin TLS | TLS 1.3, servidor verificado, `REQUIRE SSL`; sin TLS se rechaza | `despues/cripto-ec2-core/01` a `05` |
| Fuerza bruta al login | sin límite | 429 desde el 7.º intento por minuto | `despues/externo/08-limite-login.txt` |

**Restauración desde S3** (`despues/s3/01-restauracion-desde-s3.txt`, 07-12): se descargó el último respaldo completo por TLS, se verificó su SHA-256 y se importó en un MySQL temporal sin red (producción no se toca). Conteos restaurados vs producción: clientes 21/21, cuentas 21/21, lecturas 45/45, facturas 21/21, tickets 11/11, usuarios 7/7. El bucket tenía 24 objetos, todos con `aws:kms` y la llave del equipo.

---

## 6. Modelo de responsabilidad compartida

| Capa | AWS | Equipo 2 | Cómo lo cumplimos |
| --- | --- | --- | --- |
| Centros de datos, hardware, hipervisor, red física | ✔ | | — |
| Servicios administrados (disponibilidad de S3, KMS, IAM, EBS) | ✔ | | Usamos sus garantías de durabilidad y cifrado |
| Configuración de red de la VPC (subredes, rutas, SG, NACL) | | ✔ | Subredes propias, SG encadenados con egress, sección 4 |
| Identidad y acceso (IAM, llaves SSH) | | ✔ | Rol con mínimo privilegio, IMDSv2, Ed25519, sin root |
| Sistema operativo invitado (parches, servicios, firewall) | | ✔ | `endurecer-host.sh`, unattended-upgrades, Lynis |
| Contenedores e imágenes | | ✔ | cap_drop, read_only, sin privileged, Trivy, parches en imágenes propias |
| Aplicación (autenticación, CORS, cabeceras, límites) | | ✔ | bcrypt, login genérico eliminado, CSP/HSTS, rate limiting |
| Cifrado de datos | AWS provee el mecanismo (EBS, S3, KMS) | ✔ decidir activarlo, con qué llave y quién la usa | Llave propia, política sin delegar en la cuenta, rotación anual, S3 obligatorio KMS + TLS |
| Datos personales y cumplimiento legal | | ✔ | Inventario y medidas de la sección 3 |
| Respaldos y su prueba | AWS da durabilidad de S3 | ✔ | Respaldos horarios/semanales, copia a S3, restauración verificada |
| Gobierno de la cuenta (Organizations, boundaries, cuotas) | Profesor / administrador de la cuenta | ✔ dentro de lo permitido | Nombres `equipo-2-*`, etiquetas, Budgets |

La frontera práctica: AWS garantiza que nadie entre a nuestras instancias por debajo del sistema operativo; **todo lo que está desde el sistema operativo hacia arriba es nuestro**. Por ejemplo, AWS cifró los discos, pero solo porque nosotros lo pedimos y elegimos la llave; y un SG abierto a 0.0.0.0/0 (como en la línea base) es un error del cliente, no de AWS.

---

## 7. Limitaciones, riesgos residuales y apagado

### 7.1 Limitaciones del entorno

| Limitación | Efecto | Qué hicimos |
| --- | --- | --- |
| **VPC por defecto** en vez de una propia (la pauta 2.1 pide no usarla) | La cuota de VPC de us-east-1 estaba agotada (5/5) por otros equipos; el profesor indicó usar la VPC por defecto | Subredes y tablas de rutas propias dentro de ella (172.31.100.0/24 y 172.31.101.0/24); SG que solo confían en SG del equipo, nunca en el CIDR de la VPC; no se tocaron recursos de otros equipos |
| **Usuario IAM compartido** (`equipo2`) por los dos integrantes, y CloudShell compartido | No hay trazabilidad por persona en CloudTrail | Se documenta quién ejecutó cada paso; en una cuenta propia se usarían usuarios o SSO por persona con MFA |
| Roles `equipo-*` modificables por cualquier equipo | Otro equipo podría cambiar nuestro rol | La llave KMS no confía en la cuenta, solo en `equipo2` y en el rol; el bucket solo en esos dos principales |
| Budgets mide toda la cuenta; `ce:ListCostAllocationTags` denegado | No podemos verificar si la etiqueta `Equipo` está activada como etiqueta de costos; si no lo está, el presupuesto filtrado no ve gasto | Presupuesto creado con el filtro; además, procedimiento de detención (7.3) |
| `iam:TagInstanceProfile` denegado | El instance profile no lleva etiquetas | El rol sí las lleva |
| CloudFormation denegado; solo us-east-1 | — | Infraestructura como scripts de AWS CLI, idempotentes y versionados |
| No se activó el cifrado EBS **por defecto** de la cuenta | Afectaría a los otros 7 equipos | Se cifraron nuestros discos uno por uno (snapshot → volumen cifrado → cambio de disco raíz) |

### 7.2 Riesgos residuales

| Riesgo | Por qué queda | Mitigación actual / siguiente paso |
| --- | --- | --- |
| Puertos de Core publicados en la VPC (PHP-FPM no tiene autenticación) | Arquitectura de dos hosts (sección 1.3) | Solo en la IP privada + SG-Core + `DOCKER-USER` desde una sola IP. Siguiente paso: TLS o autenticación mutua entre gateway y backend |
| `smapa-backend-net` no es `internal` | Docker no puede publicar puertos de una red `internal`, y Core debe publicar los puertos de los microservicios hacia Edge | Salida del host limitada a 80/443 por el SG-Core |
| Los secretos se materializan en `.env` y en las variables de los contenedores | Docker Compose los necesita al levantar; Parameter Store es la fuente, pero el valor queda en el host | `.env` 0600 en disco cifrado, generado en cada despliegue. Siguiente paso: Docker secrets (archivos en tmpfs) en los servicios que aceptan `*_FILE` |
| Rotación manual de root, aplicación, replicador, Grafana y `APP_KEY` | Cambiar solo el parámetro dejaría la base o Grafana con la clave antigua | Procedimientos en 3.3; automatizados solo los del exporter y backup |
| La réplica no verifica el certificado del primario | `replica.sh` usa `SOURCE_SSL=1` sin CA | Tráfico cifrado dentro de `data-net` (interna). Siguiente paso: `SOURCE_SSL_CA` y `SOURCE_SSL_VERIFY_SERVER_CERT=1` |
| Tokens de Sanctum sin expiración | Configuración de la Unidad 2 | Siguiente paso: `expiration` de algunas horas |
| mysql:8.0.40 (263 HIGH / 5 CRITICAL) | Versión fijada en la Unidad 2; la llave del repositorio APT de MySQL dentro de la imagen está vencida (EXPKEYSIG), por eso la imagen de backup se parchea solo desde Debian | Sin puertos publicados, en red interna. Siguiente paso: subir a la última 8.0.x/8.4 LTS con prueba de restauración |
| Imágenes de monitoreo de terceros con vulnerabilidades | Versiones fijadas; actualizarlas a días de la defensa podía romper el monitoreo | Grafana y Prometheus solo en 127.0.0.1; ninguna publicada a Internet |
| Advertencia Lynis PKGS-7392 en Edge | `apt-get upgrade` no muestra pendientes; Lynis detecta paquetes retenidos (*phased updates* o cambios de dependencias) | Revisar con `apt-get -s dist-upgrade` y reiniciar en una ventana de mantención |
| SSH abierto desde una sola IP de administración | Cambia si el integrante cambia de red | `ORIGEN_SSH=<ip>/32 ./infrastructure/aws/endurecer-aws.sh red`; alternativa sin puerto 22: Session Manager (el rol tiene los permisos; no se probó) |
| Sin límites de CPU por contenedor | Solo hay límites de memoria | Siguiente paso: `cpus:` en los servicios con más carga |
| IMDSv2 y unattended-upgrades ya venían en la AMI | El "antes" ya los tenía | Se documenta como estado inicial; la mejora fue el rol, el hop 1 en Edge y aplicar los parches |
| Alertas por Telegram sin configurar en AWS | Faltan el token y el chat del bot (Docker secrets `secrets/telegram_*`) | Alertmanager funciona; sin canal externo |
| Datos sensibles (subsidio) sin cifrado de columna | Cambio de aplicación | Discos y respaldos cifrados |

### 7.3 Procedimiento de detención y eliminación

**Al terminar cada sesión de trabajo** (desde CloudShell): detener las instancias. Se deja de pagar el cómputo; siguen cobrándose discos, IP y llave (≈ US$ 10 al mes).

```bash
source ~/equipo-2-smapa.env
aws ec2 stop-instances --instance-ids "$EDGE_ID" "$CORE_ID"
aws ec2 describe-instances --instance-ids "$EDGE_ID" "$CORE_ID" --query 'Reservations[].Instances[].State.Name'
```

Para volver: `aws ec2 start-instances --instance-ids "$EDGE_ID" "$CORE_ID"`. La Elastic IP no cambia, todo arranca solo (políticas `restart` de Compose y servicios `smapa-nat` y `smapa-firewall`; comprobado el 07-12) y el certificado se renueva por su temporizador.

**Al terminar el semestre** (eliminación total, en este orden):

1. `./infrastructure/aws/endurecer-aws.sh limpiar-discos`: borra los discos sin cifrar y los snapshots que quedaron del cambio de disco.
2. `./infrastructure/aws/borrar-todo.sh` (pide escribir `BORRAR`): termina las instancias, libera la Elastic IP, borra los SG, subredes, tablas de rutas y discos sobrantes. **Nunca** borra la VPC ni el Internet Gateway por defecto, que usan los otros equipos.
3. `./infrastructure/aws/preparar-servicios.sh borrar` (pide escribir `BORRAR`): vacía y borra el bucket (todas las versiones), programa la eliminación de la llave KMS en 7 días y borra el presupuesto, el rol y el instance profile. **Antes**, si se quieren conservar los respaldos, descargarlos: sin la llave no se pueden descifrar.
4. Comprobar que no queda nada con la etiqueta del equipo: `aws resourcegroupstaggingapi get-resources --tag-filters Key=Equipo,Values=equipo2`.
5. Borrar el registro `smapa-web` en DuckDNS.

---

## Anexo: cómo reproducir el despliegue

Desde CloudShell, en la raíz del repositorio (rama `unidad-3`):

| Paso | Comando | Dónde |
| --- | --- | --- |
| 1. Servicios (rol, KMS, bucket, Budgets) | `./infrastructure/aws/preparar-servicios.sh rol kms bucket permisos presupuesto` | CloudShell |
| 2. Línea base | `CLAVE_COMPANERO="ssh-ed25519 …" ./infrastructure/aws/crear-linea-base.sh` | CloudShell |
| 3. Despliegue | `./scripts/ops/deploy.sh core` y luego `./scripts/ops/deploy.sh edge` | Core y Edge |
| 4. Evidencia "antes" | `capturar.sh antes aws|gitleaks|externo` · `sudo capturar.sh antes host|imagenes` · `capturar.sh antes interno` | CloudShell / instancias / Edge |
| 5. Perímetro AWS | `ORIGEN_SSH=<ip>/32 ./infrastructure/aws/endurecer-aws.sh red` y `… instancias` | CloudShell |
| 6. Host | `sudo ./infrastructure/host/endurecer-host.sh` | Edge y Core |
| 7. Discos cifrados | `./infrastructure/aws/endurecer-aws.sh discos core` y `… discos edge` | CloudShell |
| 8. Contenedores e imágenes | `git pull` y `./scripts/ops/deploy.sh core|edge` | Core y Edge |
| 9. HTTPS | `sudo ./infrastructure/proxy/habilitar-https.sh smapa-web.duckdns.org <correo>` | Edge |
| 10. Respaldos a S3 | `sudo ./scripts/ops/respaldos-s3.sh instalar` y `… restaurar-prueba` | Core |
| 11. Secretos a Parameter Store | CloudShell: `preparar-servicios.sh secretos-abrir`; en cada instancia `./scripts/ops/secretos.sh subir core|edge`; CloudShell: `secretos-cerrar` | CloudShell e instancias |
| 12. TLS a MySQL y secretos en uso | `./scripts/ops/deploy.sh core --sin-construir` y `… edge --sin-construir` | Core y Edge |
| 13. Evidencia "después" | los mismos comandos del paso 4 con `despues`, más `capturar.sh despues cripto` en cada instancia | — |
