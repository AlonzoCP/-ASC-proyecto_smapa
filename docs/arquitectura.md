# Arquitectura containerizada — Unidad 2

Este documento describe cómo la infraestructura de la Unidad 1 (5 máquinas virtuales en VirtualBox, ver [infraestructura-u1.md](infraestructura-u1.md)) se llevó a contenedores con Docker y Docker Compose, conservando el 100 % de las funcionalidades de la aplicación. Cubre los puntos 3 a 7 del apartado 5.4 de la pauta: arquitectura, tecnologías, despliegue, monitoreo, respaldo y recuperación, e IA.

![Arquitectura general](diagramas/general.png)

## 1. De máquinas virtuales a contenedores

En la Unidad 1, cada VM era un computador completo, con sistema operativo, SSH, firewall y servicios instalados a mano. En la Unidad 2, **cada contenedor ejecuta un solo proceso**, y toda la infraestructura queda descrita en archivos de texto: los Dockerfiles y `docker-compose.yml`. Si se borra todo, se recrea idéntico con un comando.

| Unidad 1 (VM) | Qué corría | Unidad 2 (contenedor) |
| --- | --- | --- |
| vm-lb | Nginx balanceador | `gateway` |
| vm-lb | Prometheus, Grafana, Alertmanager y exporters | `prometheus`, `grafana`, `alertmanager`, `blackbox`, `mysqld-exporter` ×2, `nginx-exporter` y `cadvisor` (opcional) |
| vm-lb | cron de respaldos | `backup` |
| vm-app1 / vm-app2 | Nginx con Angular | `frontend` |
| vm-app1 / vm-app2 | PHP-FPM con Laravel (una sola app) | `auth-clientes`, `reclamos` y `lecturas`, 2 réplicas cada uno |
| vm-db1 / vm-db2 | MySQL con keepalived | `mysql` y `mysql-replica` |
| (no existía) | Regla fija de consumos atípicos | `ai-service` (IA) |

| Necesidad | Unidad 1 | Unidad 2 |
| --- | --- | --- |
| Instalar software | `apt install` en cada VM | Dockerfile: la instalación queda escrita y se repite igual en cualquier equipo |
| Arrancar al encender | `systemctl enable` | `restart: unless-stopped` |
| Orden de encendido | Manual: vm-lb, bases de datos y nodos web | `depends_on` con `condition: service_healthy` |
| Direcciones | IPs fijas con netplan | Nombres: el DNS de Docker resuelve `reclamos`, `mysql`, etc. |
| Segmentar la red | Red solo-anfitrión + red interna | 4 redes de Compose; `backend-net` y `data-net` son internas, sin salida a internet |
| Firewall | ufw en cada VM | Solo el gateway publica un puerto; MySQL está en una red a la que el gateway no pertenece |
| Balanceo | `upstream` de Nginx con dos IPs | Nginx consulta el DNS de Docker, que devuelve todas las réplicas |
| Redundancia | Dos VMs idénticas | `deploy.replicas: 2` |
| IP virtual de la base de datos | keepalived | El nombre de red `mysql`, que `promover-replica.ps1` traslada a la réplica |
| Persistencia | Disco de la VM | Volúmenes con nombre (`smapa-mysql-data`, etc.) |
| Despliegue | Pasos manuales en cada nodo | Un comando: `scripts/deploy/deploy.ps1` |

## 2. Servicios

![Arquitectura de la Unidad 2](diagramas/arquitectura-u2.png)

| Servicio | Imagen | Función | Redes | Réplicas | Memoria |
| --- | --- | --- | --- | ---: | ---: |
| `gateway` | `smapa/gateway:1.2` (nginx:1.27-alpine) | Entrada única; enruta por recurso; puerto interno 8081 para monitoreo | frontend, backend, monitoring | 1 | 64 MB |
| `frontend` | `smapa/frontend:1.2` (node:22 → nginx:1.27) | Sucursal Virtual y Panel Interno (Angular 19) | frontend | 1 | 64 MB |
| `auth-clientes` | `smapa/auth-clientes:1.1` (php:8.3-fpm-alpine) | Identidad (Sanctum), clientes, perfil, personal, enrolamiento | backend, data | 2 | 256 MB |
| `reclamos` | `smapa/reclamos:1.1` | Tickets: crear, asignar, responder y cerrar | backend, data | 2 | 256 MB |
| `lecturas` | `smapa/lecturas:1.2` | Medidores, lecturas, cuentas, boletas, pagos, convenios, cortes y reportes | backend, data | 2 | 256 MB |
| `ai-service` | `smapa/ai-service:1.0` (python:3.12.8-slim) | IA: detección de consumos atípicos (Isolation Forest) | backend, monitoring | 1 | 256 MB |
| `mysql` | `mysql:8.0.40` | Base de datos primaria (binlog + GTID) | data | 1 | 768 MB |
| `mysql-replica` | `mysql:8.0.40` | Réplica en solo lectura (`super_read_only`) | data | 1 | 512 MB |
| `backup` | `smapa/backup:1.0` (mysql:8.0.40-debian) | Respaldo completo semanal + incremental cada hora | data | 1 | 128 MB |
| `prometheus` | `prom/prometheus:v3.13.4` | Métricas y reglas de alerta | monitoring, backend | 1 | 256 MB |
| `alertmanager` | `prom/alertmanager:v0.33.1` | Envío de alertas a Telegram | monitoring | 1 | 64 MB |
| `grafana` | `grafana/grafana:13.2.3` | Dashboard "SMAPA - Estado de servicios" | monitoring | 1 | 256 MB |
| `blackbox` | `prom/blackbox-exporter:v0.28.0` | Sondas HTTP y TCP a cada servicio y réplica | monitoring, backend | 1 | 32 MB |
| `mysqld-exporter` ×2 | `prom/mysqld-exporter:v0.20.0` | Métricas del primario y de la réplica | data, monitoring | 1 | 32 MB |
| `nginx-exporter` | `nginx/nginx-prometheus-exporter:1.5.1` | Conexiones y peticiones del gateway | monitoring | 1 | 32 MB |
| `cadvisor` (perfil `recursos`) | `ghcr.io/google/cadvisor:0.56.1` | CPU y memoria por contenedor (opcional) | monitoring | 1 | 160 MB |
| `loki` | `grafana/loki:3.7.6` | Almacena los logs de todos los contenedores (7 días) y evalúa alertas sobre ellos | monitoring | 1 | 384 MB |
| `alloy` | `grafana/alloy:v1.20.1` | Recolecta los logs de cada contenedor por la API de Docker y los envía a Loki | monitoring | 1 | 256 MB |

En total son 19 servicios y 22 contenedores, con 4 redes y 8 volúmenes.

### Microservicios (pauta 4.5)

La aplicación Laravel se dividió en tres servicios con responsabilidades claras, que se ejecutan, despliegan y escalan por separado:

| Servicio | Responsabilidad | Rutas principales |
| --- | --- | --- |
| `auth-clientes` | Identidad y clientes | `/api/auth/*`, `/api/me`, `/api/logout`, `/api/perfil`, `/api/clientes`, `/api/cliente/perfil`, `/api/interno/(perfil, personal, enrolamientos)` |
| `reclamos` | Atención de reclamos | `/api/tickets`, `/api/notificaciones`, `/api/cliente/(tickets, notificaciones)`, `/api/interno/tickets` |
| `lecturas` | Comercial y lecturas | Todo el resto de `/api/`: lecturas, medidores, cuentas, facturas, pagos, convenios, cortes y reportes |

Se comunican por **HTTP a través del gateway**, que enruta según el recurso de la URL. Así, el frontend no tuvo que cambiar sus URLs. `lecturas` llama además a `ai-service` por HTTP interno.

Los tres comparten la base de datos (patrón "base de datos compartida"): los controladores cruzan tablas entre servicios y separar las bases habría obligado a reescribir buena parte de la app. Cualquier servicio verifica un token Sanctum buscándolo en `personal_access_tokens`, y al cerrar sesión deja de servir en los tres al instante.

### Redes

| Red | Subred | Interna | Quién está |
| --- | --- | --- | --- |
| `frontend-net` | 172.29.10.0/24 | No | gateway, frontend |
| `backend-net` | 172.29.20.0/24 | Sí | gateway, 3 microservicios, ai-service, prometheus, blackbox |
| `data-net` | 172.29.30.0/24 | Sí | 3 microservicios, mysql, mysql-replica, backup, exporters de MySQL |
| `monitoring-net` | 172.29.40.0/24 | No (Alertmanager sale a Telegram) | monitoreo, gateway (8081), ai-service |

Las subredes son fijas porque los usuarios de servicio de MySQL (`exporter`, `backup`, `replicador`) solo se aceptan desde `172.29.30.%`, igual que en la Unidad 1 solo se aceptaban desde la red interna.

### Flujo entre servicios

![Flujo al registrar una lectura](diagramas/flujo-servicios.png)

## 3. Tecnologías y justificación

| Tecnología | Uso | Por qué |
| --- | --- | --- |
| Docker + Docker Compose | Contenedores y orquestación | Lo pide la pauta. Un solo archivo describe toda la infraestructura y la hace reproducible: el ambiente de pruebas **es** producción (bases 9.6) |
| Nginx 1.27 | Gateway y frontend | El mismo de la Unidad 1; consulta el DNS de Docker para balancear entre réplicas |
| PHP 8.3-FPM + Laravel 12 | Microservicios | La aplicación existente, sin reescribirla |
| Angular 19 | Frontend | La aplicación existente; build en dos etapas (Node solo para compilar) |
| MySQL 8.0.40 | Base de datos | El de la Unidad 1. GTID permite respaldos incrementales y una réplica que se promueve y vuelve sin calcular posiciones |
| Python 3.12 + FastAPI + scikit-learn | IA | Ecosistema estándar de IA; modelo liviano, explicable y sin costo por consulta |
| Prometheus + Grafana + Alertmanager | Monitoreo | Los mismos de la Unidad 1, con la misma configuración como código; poco consumo de memoria |
| PowerShell (`scripts/`) | Operación | Docker Desktop en Windows: cada tarea es un script con nombre claro |

**Buenas prácticas en las imágenes (pauta 4.2):**

- versiones fijas, nunca `latest`;
- build en dos etapas: Composer y Node no quedan en la imagen final;
- usuario sin privilegios (`www-data`, `nginx`, `mysql` o `ia`);
- `HEALTHCHECK` en cada servicio crítico;
- `LABEL` con metadatos;
- `.dockerignore`, para que `.env` y `vendor/` no entren a la imagen;
- `ai-service` con disco de solo lectura.

Las excepciones a "sin root" son cAdvisor y Alloy. cAdvisor necesita leer los cgroups del anfitrión. Alloy necesita leer el socket de Docker para obtener los logs de los demás contenedores. Ambos usan montajes de solo lectura, no publican puertos y solo están en `monitoring-net`.

## 4. Despliegue

Requisitos: Docker Desktop (Windows) en ejecución y PowerShell.

```powershell
.\scripts\deploy\deploy.ps1              # despliegue completo (idempotente)
.\scripts\deploy\deploy.ps1 -Reiniciar   # borra los datos y despliega desde cero (pide confirmación)
```

`deploy.ps1` hace en orden lo que no puede ocurrir solo al arrancar los contenedores:

1. Verifica Docker y `.env`. Si `.env` no existe, lo crea desde `.env.example` con una `APP_KEY` nueva; también agrega las variables nuevas y genera las contraseñas internas. Luego prepara los secretos de Telegram y valida el Compose. Si hay una contingencia de MySQL activa, se detiene.
2. Construye las imágenes y descarga las publicadas. Si Docker Hub no responde pero las imágenes ya están en el equipo, continúa.
3. Levanta MySQL y espera a que esté `healthy`.
4. Ejecuta las migraciones **una sola vez** (desde `auth-clientes`), crea los usuarios de servicio y configura la réplica.
5. Solo la primera vez, carga el seeder y los datos de demostración.
6. Levanta el resto y reinicia Prometheus y Alertmanager, para que lean la configuración vigente.
7. Verifica la aplicación, Grafana, Prometheus, los respaldos y cAdvisor.

Al terminar, la aplicación queda en http://localhost, Grafana en http://localhost:3000 y Prometheus en http://localhost:9090. Grafana y Prometheus solo se pueden abrir desde el equipo anfitrión.

## 5. Alta disponibilidad (pauta 4.6)

- **Réplicas:** 2 por microservicio. El gateway reparte las peticiones y, si una réplica no responde, reintenta en la otra (`fastcgi_next_upstream error timeout`).
- **Recuperación automática:** `restart: unless-stopped` y healthchecks. Docker reinicia lo que termina, y lo que no está sano no recibe tráfico.
- **Persistencia desacoplada:** los datos viven en volúmenes. Borrar un contenedor no borra los datos.
- **Réplica de MySQL:** recibe cada cambio en tiempo real (GTID, conexión cifrada) y está en solo lectura. Si el primario cae:

```powershell
.\scripts\failover\promover-replica.ps1    # la réplica pasa a primario y recibe el nombre "mysql"
.\scripts\failover\volver-a-primario.ps1   # el primario recupera lo escrito y la réplica vuelve a su rol
```

Los microservicios, los exporters y los respaldos se conectan siempre al nombre `mysql`. Al trasladarlo, nadie cambia su configuración ni se reinicia, igual que con la IP virtual de keepalived. La promoción detiene el primario si sigue encendido, y `deploy.ps1` se niega a correr durante la contingencia: nunca hay dos primarios.

## 6. Monitoreo, respaldo y recuperación

### Monitoreo (pauta 4.8)

Prometheus recolecta métricas cada 15 s:

- salud de cada microservicio, por el puerto interno 8081 del gateway;
- cada réplica, descubierta por DNS;
- MySQL primario y réplica, con el estado y el atraso de la replicación;
- el gateway;
- la IA;
- opcionalmente, los recursos por contenedor (cAdvisor).

Hay 13 reglas de alerta, con pruebas unitarias en `infrastructure/monitoring/prometheus/tests/`. Alertmanager las envía a Telegram con reglas de inhibición: si cae MySQL, llega un aviso y no cinco. El dashboard de Grafana tiene filas de disponibilidad, rendimiento, réplica de MySQL, IA y recursos.

**Logs centralizados.** Alloy lee los logs de **todos** los contenedores: accesos y errores del gateway, errores de Laravel, PHP-FPM, la IA, MySQL y los respaldos. Los envía a Loki con las etiquetas `servicio`, `contenedor` y `flujo`. Ningún servicio se modificó: todos escriben en la salida estándar, la práctica recomendada para contenedores.

En Grafana, el dashboard **"SMAPA - Logs"** muestra:
- las líneas por servicio y las líneas de error por servicio;
- las respuestas 5xx del gateway, por ruta;
- un panel "Solo errores" y todos los logs, con filtro por servicio y búsqueda de texto.

La alerta `ErroresEnLogs` (más de 10 líneas de error en 5 minutos), evaluada por Loki, llega a Telegram como las demás. Así se detecta un servicio que sigue "arriba" pero falla en sus peticiones, algo que las métricas no siempre muestran.

```powershell
.\scripts\demo\probar-logs.ps1    # detiene un microservicio y muestra sus errores en Grafana
.\scripts\demo\probar-alerta.ps1   # alerta de prueba a Telegram
.\scripts\demo\silenciar.ps1       # silencia los avisos durante una mantención
```

### Respaldos (pauta 4.7; bases 9.8)

- **Completo:** semanal, con `mysqldump --single-transaction`.
- **Incremental:** cada hora; copia los binlogs con `mysqlbinlog --read-from-remote-server`.
- **Dos ubicaciones:** el volumen `smapa-backups` y la carpeta `backups` de Windows (`BACKUP_HOST_DIR`).
- **Integridad:** cada archivo lleva su checksum SHA-256, verificado antes de restaurar, y cada operación queda en `respaldos.log`.
- **Retención:** 28 días para los completos y 35 para los binlogs.

```powershell
.\scripts\restore\restaurar.ps1                                  # lista los respaldos
.\scripts\restore\restaurar.ps1 -Hasta "2026-11-03 10:15:00"     # restaura hasta ese segundo
.\scripts\demo\simulacro-restore.ps1                             # borra la base y la recupera (demostración)
```

La restauración lleva la base a **cualquier segundo**: el último completo anterior más los binlogs hasta ese momento. Por eso se puede volver justo antes de un borrado accidental. La réplica no reemplaza a los respaldos: un `DROP DATABASE` llega a la réplica en menos de un segundo, y solo un respaldo permite volver atrás.

## 7. Componente de IA (pauta 4.9)

`ai-service` detecta **consumos de agua atípicos** cada vez que un operador registra una lectura. Es el requisito RU 20 de la licitación. Antes lo resolvía una regla fija: atípico si el consumo superaba el doble del promedio o bajaba del 30 %.

| Caso | Regla fija | IA |
| --- | --- | --- |
| Verano: el consumo sube por riego | Falsa alarma | Normal: considera la estación |
| Medidor nuevo, sin historial, con una fuga | No la detecta | Alto: compara con el consumo típico de la comuna |
| Fuga en un medidor con historial | Atípico, sin explicación | Alto, con explicación: "Consumo 3.0 veces el esperado para noviembre…" |

- **Modelo:** Isolation Forest (scikit-learn), aprendizaje no supervisado. No necesita ejemplos de fugas etiquetados. Considera la estación del año y el historial de cada medidor, y se entrena al construir la imagen.
- **Integración:** `lecturas` consulta a la IA al registrar cada lectura. Si es atípica, la lectura queda "Pendiente Revisión", no se factura hasta revisarla y el operador ve el motivo en pantalla. Si la IA no responde en 2 s, se usa la regla anterior: registrar una lectura nunca depende de la IA.
- **Monitoreo:** métricas propias (evaluaciones por resultado y latencia), fila en Grafana y alerta `IANoDisponible`.

```powershell
.\scripts\demo\probar-ia.ps1             # casos comparados con la regla anterior
.\scripts\demo\probar-ia.ps1 -Respaldo   # además, detiene la IA y muestra la continuidad
```

Detalle técnico: [services/ai-service/README.md](../services/ai-service/README.md).

## 8. Seguridad (RS 05: Leyes 21.663 y 21.719)

- Solo el gateway publica un puerto. Grafana y Prometheus solo se abren desde `127.0.0.1`. MySQL no tiene puertos publicados y está en una red interna a la que el gateway no pertenece.
- Contenedores sin root, versiones fijas, y Nginx sin revelar su versión (`server_tokens off`). El frontend envía cabeceras de seguridad (`X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`).
- Secretos fuera del repositorio: `.env` y `secrets/` están en `.gitignore`. El token de Telegram se entrega como secreto de Docker, no como variable de entorno. Las contraseñas no pasan por la línea de comandos (`MYSQL_PWD` dentro de los contenedores).
- Usuarios de MySQL con permisos mínimos y solo desde `data-net`. La replicación exige conexión cifrada (`REQUIRE SSL`).
- La IA corre en la propia infraestructura: los datos de consumo de los clientes no salen hacia servicios externos.

## 9. Decisiones que se pueden cuestionar

- **"Si son microservicios, ¿por qué comparten la base?"** Para conservar la app al 100 % sin reescribir los controladores, que cruzan tablas. Es un patrón conocido. La separación de bases queda como mejora futura.
- **"¿Por qué la promoción de la réplica es manual?"** Para evitar promociones por una caída de un instante y el riesgo de dos primarios, el mayor peligro de un failover automático con solo dos nodos. Se resuelve con un comando y la aplicación no se reinicia.
- **"¿Por qué no hay SSH ni firewall en los contenedores?"** Porque un contenedor no se administra entrando a él, sino reemplazándolo por uno nuevo construido desde su imagen. El aislamiento lo dan las redes: un contenedor fuera de `data-net` no puede llegar a MySQL.
