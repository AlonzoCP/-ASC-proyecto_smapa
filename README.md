# SMAPA — Sistema de Gestión Comercial en contenedores

Proyecto integrado de Administración de Redes (Unidad 1 y Unidad 2), basado en la licitación pública **2770-120-LR26** de la Municipalidad de Maipú: *Sistema de Gestión Integrado SMAPA*, el servicio municipal de agua potable de Maipú, con unos 206.000 clientes.

El proyecto implementa un corte vertical funcional del módulo comercial:

- **Sucursal Virtual** para clientes: cuentas, consumo, boletas, pagos y reclamos.
- **Panel Interno** para funcionarios: clientes, lecturas en terreno, facturación y atención de reclamos.
- **IA** que detecta consumos de agua atípicos al registrar cada lectura.

En la **Unidad 1** la solución corrió en 5 máquinas virtuales. En la **Unidad 2** corre en 22 contenedores orquestados con Docker Compose, con monitoreo, respaldos, réplica de base de datos e IA.

![Arquitectura general](docs/diagramas/general.png)

## Inicio rápido

Requisitos: **Docker Desktop** (Windows) en ejecución.

```powershell
git clone https://github.com/AlonzoCP/-ASC-proyecto_smapa.git
cd -ASC-proyecto_smapa
.\scripts\deploy\deploy.ps1
```

La primera vez, el script crea `.env` desde `.env.example`, con una `APP_KEY` nueva, y se detiene para que se completen las contraseñas (valores `cambiar-...`). Después se vuelve a ejecutar. El script construye las imágenes, levanta MySQL, ejecuta las migraciones, configura la réplica, carga los datos de demostración y verifica que todo quede `healthy`.

| Acceso | Dirección | Credenciales de demostración |
| --- | --- | --- |
| Aplicación | http://localhost | Panel Interno: `admin@smapa.cl` / `admin123` · Sucursal Virtual: RUT `15432876-5` / `Demo2026!Smapa` |
| Grafana | http://localhost:3000 | usuario `admin`, contraseña de `.env` (solo desde este equipo) |
| Prometheus | http://localhost:9090 | solo desde este equipo |

> **Nota:** si Windows bloquea la ejecución de los scripts por venir de internet, se desbloquean con `Get-ChildItem .\scripts -Recurse -Filter *.ps1 | Unblock-File`.

## Operación

Cada tarea es un script con un nombre claro:

| Tarea | Comando |
| --- | --- |
| Desplegar o actualizar | `.\scripts\deploy\deploy.ps1` (`-Reiniciar` borra los datos y despliega desde cero) |
| Ver el estado | `docker compose ps` |
| Ver los logs de todos los servicios | Grafana → dashboard **SMAPA - Logs** (demostración: `.\scripts\demo\probar-logs.ps1`) |
| Alerta de prueba a Telegram | `.\scripts\demo\probar-alerta.ps1` |
| Silenciar alertas (mantención) | `.\scripts\demo\silenciar.ps1 -Minutos 30` |
| Listar respaldos / restaurar | `.\scripts\restore\restaurar.ps1` / `.\scripts\restore\restaurar.ps1 -Hasta "AAAA-MM-DD HH:MM:SS"` |
| Simulacro de borrado y recuperación | `.\scripts\demo\simulacro-restore.ps1` |
| Si cae el primario de MySQL | `.\scripts\failover\promover-replica.ps1` y, después, `.\scripts\failover\volver-a-primario.ps1` |
| Demostración de la IA | `.\scripts\demo\probar-ia.ps1` |

## Arquitectura en breve

| Capa | Servicios |
| --- | --- |
| Entrada | `gateway` (Nginx): único puerto publicado; enruta por recurso hacia cada microservicio |
| Frontend | `frontend` (Angular 19 servido por Nginx) |
| Microservicios | `auth-clientes`, `reclamos` y `lecturas` (Laravel 12, PHP 8.3-FPM), 2 réplicas cada uno |
| IA | `ai-service` (Python, FastAPI, scikit-learn: Isolation Forest) |
| Datos | `mysql` (primario) y `mysql-replica` (solo lectura, GTID), en una red interna |
| Respaldos | `backup`: completo semanal + incremental cada hora, en dos ubicaciones |
| Monitoreo | `prometheus`, `alertmanager` (Telegram), `grafana`, `blackbox`, exporters y `cadvisor` (opcional) |
| Logs | `loki` (almacena 7 días) y `alloy` (recolecta los logs de todos los contenedores); se ven en Grafana |

## Documentación

| Documento | Contenido |
| --- | --- |
| [docs/licitacion/](docs/licitacion/README.md) | La licitación, el problema abordado y los requisitos implementados |
| [docs/infraestructura-u1.md](docs/infraestructura-u1.md) | Infraestructura de la Unidad 1 (VMs, redes, alta disponibilidad, monitoreo y respaldos) |
| [docs/arquitectura.md](docs/arquitectura.md) | Arquitectura de la Unidad 2: servicios, redes, tecnologías, despliegue, alta disponibilidad, monitoreo, respaldos e IA |
| [docs/diagramas/](docs/diagramas/README.md) | Arquitectura general, Unidad 1, Unidad 2 y flujo entre servicios |
| [docs/presupuesto.md](docs/presupuesto.md) | Presupuesto: desarrollo, infraestructura en la nube, operación e IA |
| [docs/defensa.md](docs/defensa.md) | Guion de la defensa, con los comandos y las preguntas probables |
| [services/ai-service/README.md](services/ai-service/README.md) | Detalle técnico del componente de IA |

## Estructura del repositorio

```text
.
├── docker-compose.yml        # 19 servicios, 4 redes, 8 volúmenes
├── .env.example              # plantilla de variables (.env no se sube a Git)
├── docs/                     # documentación y diagramas
├── services/
│   ├── gateway/              # Nginx: entrada única
│   ├── frontend/             # Angular
│   ├── auth-clientes/        # microservicio de identidad y clientes
│   ├── reclamos/             # microservicio de reclamos
│   ├── lecturas/             # microservicio comercial y de lecturas
│   ├── ai-service/           # IA: consumos atípicos
│   └── backup/               # respaldos de MySQL
├── infrastructure/
│   ├── database/             # datos de demostración, usuarios de servicio, réplica y failover
│   └── monitoring/           # Prometheus, Alertmanager, Grafana y blackbox
└── scripts/
    ├── deploy/               # despliegue
    ├── restore/              # restauración
    ├── failover/             # promoción de la réplica de MySQL
    └── demo/                 # demostraciones y utilidades
```

## Desarrollo local del frontend (opcional)

Para trabajar solo en la interfaz, sin Docker: Node.js 22 y pnpm 10.28.0.

```powershell
cd services\frontend
pnpm install
pnpm start      # http://localhost:4200
```

En modo desarrollo, el frontend llama a la API en `http://127.0.0.1:8000/api` (`src/environments/environment.ts`). En los contenedores usa `/api`, a través del gateway (`environment.prod.ts`).

## Equipo

Proyecto del curso Administración de Redes, Universidad de Talca, 2026-II.
