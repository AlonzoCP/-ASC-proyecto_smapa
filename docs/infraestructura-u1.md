# Infraestructura de la Unidad 1 (máquinas virtuales)

Resumen de la infraestructura base del proyecto: 5 máquinas virtuales con Ubuntu Server 24.04 LTS en VirtualBox 7.2, organizadas en tres capas (entrada, aplicación y datos) sobre dos redes separadas. El detalle completo está en el documento técnico de la Unidad 1. La Unidad 2 ([arquitectura.md](arquitectura.md)) lleva esta misma arquitectura a contenedores.

![Infraestructura de la Unidad 1](diagramas/infraestructura-u1.png)

## Requisitos de la licitación que guían el diseño

| Requisito | Exigencia | Respuesta de diseño |
| --- | --- | --- |
| RS 01 | Solución en la nube | Prototipo local, portable a un proveedor cloud (ver [presupuesto.md](presupuesto.md)) |
| RS 02 | Navegadores de escritorio y móviles | Aplicación web con un único punto de entrada HTTP |
| RS 03 | 98,91 % de disponibilidad (unos 30 minutos de caída por semana) | Dos nodos web balanceados y dos bases de datos con conmutación automática |
| RS 05 | Ciberseguridad y datos personales (Leyes 21.663 y 21.719) | Segmentación de red, servicios críticos sin exposición pública y acceso por bastión |
| Bases 9.3 | Plan de contingencia con monitores de servicios | Prometheus, Grafana y Alertmanager con avisos a Telegram |
| Bases 9.8 | Respaldos en al menos dos ubicaciones | Respaldos automáticos en vm-lb y copia en el equipo anfitrión |

## Plataforma

Se usó VirtualBox, que corre en el equipo disponible, sin costo, y ofrece redes solo-anfitrión e internas e instantáneas. Proxmox necesitaba un equipo dedicado. Google Cloud consumía créditos y daba menos control sobre la red y el monitoreo, que es justamente lo que evalúa la unidad. El diseño es portable: la red solo-anfitrión equivale a una subred pública, la red interna a una privada y vm-lb a un balanceador con NAT.

## Máquinas virtuales

| VM | Capa | Función | IP | vCPU | RAM |
| --- | --- | --- | --- | ---: | ---: |
| vm-lb | Entrada | Nginx balanceador, bastión SSH, NAT, monitoreo y respaldos | 192.168.56.10 / 10.10.10.1 | 2 | 1,5 GB |
| vm-app1 | Aplicación | Nginx, PHP-FPM 8.3 (Laravel 12) y Angular 19 | 10.10.10.11 | 2 | 1 GB |
| vm-app2 | Aplicación | Idéntica a vm-app1 | 10.10.10.12 | 2 | 1 GB |
| vm-db1 | Datos | MySQL 8.0 y keepalived; primario preferido | 10.10.10.21 | 1 | 1 GB |
| vm-db2 | Datos | MySQL 8.0 y keepalived; standby | 10.10.10.22 | 1 | 768 MB |

El anfitrión tiene unos 13,7 GB de RAM útiles y 12 hilos. Por eso la VM de operación que se había previsto (vm-ops) se eliminó y sus funciones pasaron a vm-lb, la única con visión de ambas redes.

## Redes

- **Pública, solo-anfitrión (192.168.56.0/24):** solo el anfitrión y vm-lb.
- **Interna (10.10.10.0/24):** nodos web y bases de datos, sin ninguna interfaz pública. Para llegar a ellos hay que pasar por vm-lb, que además da salida a internet por NAT para las actualizaciones y Telegram.

Recorrido de una petición: navegador → vm-lb (Nginx, puerto 80) → vm-app1 o vm-app2, de forma alternada → IP virtual 10.10.10.20 → el MySQL que sea primario en ese momento, que replica cada cambio al otro.

## Servicios y administración

- **Configuración en archivos propios del proyecto**, por ejemplo `zz-smapa.cnf` en MySQL o `10-hardening.conf` en SSH, validada antes de aplicar (`nginx -t`, `sshd -t`, `promtool`). Todos los servicios arrancan solos con systemd.
- **SSH solo con llave ed25519**, sin contraseñas ni root. Las VMs internas aceptan SSH solo desde vm-lb, que actúa como bastión (`ProxyJump`).
- **ufw en cada VM**, con solo los flujos necesarios. Los servicios internos de vm-lb escuchan en 127.0.0.1.

## Alta disponibilidad

- **Capa web:** vm-lb balancea entre los dos nodos. Las sesiones están en MySQL y ambos nodos comparten la `APP_KEY`, así que un nodo puede caer sin cerrar sesiones.
- **Capa de datos:** replicación MySQL con GTID en ambos sentidos, cifrada con SSL. keepalived (VRRP) mantiene la IP virtual 10.10.10.20 en el primario. Si vm-db1 cae, vm-db2 la toma en unos 4 segundos y `rol_mysql.sh` la pasa a escritura. La aplicación siempre se conecta a la IP virtual, así que no se entera del cambio.

## Monitoreo

Prometheus en vm-lb consulta 12 objetivos cada 15 s:

- `node_exporter` en las 5 VMs;
- `mysqld_exporter` en las 2 bases de datos;
- el exporter de Nginx;
- `blackbox`, con sondas a `/api/health`.

Hay 12 reglas de alerta, entre ellas `VMCaida`, `NodoAplicacionNoDisponible`, `ReplicaDetenida`, `SinPrimarioBD`, `DosPrimariosBD` y `ConmutacionBD`. Llegan al grupo de Telegram "SMAPA - Operación". Grafana 13.2.3 muestra el estado de las VMs, de `/api/health`, de la replicación y del rol de cada base de datos. En cada VM, htop sirve para el diagnóstico local.

## Respaldos

- **Completo:** semanal, con `mysqldump`. **Incremental:** cada hora, copiando los binlogs. vm-lb los descarga de vm-db1 (modalidad pull) con un usuario sin permisos de escritura.
- **Segunda ubicación:** una tarea programada de Windows los copia cada hora al anfitrión.
- **Retención:** 28 días para los completos y 35 para los binlogs.
- **Restauración a un punto en el tiempo:** probada borrando la base completa.

## Qué cambió en la Unidad 2

La Unidad 2 conserva esta arquitectura, pero la describe en archivos (Dockerfiles y Compose) en lugar de configurarla a mano en cada VM. Además:

- separa la aplicación en 3 microservicios;
- agrega la IA;
- cambia la conmutación automática de keepalived por una promoción con un comando, que mueve el nombre de red `mysql`.

La comparación detallada está en [arquitectura.md](arquitectura.md#1-de-máquinas-virtuales-a-contenedores).
