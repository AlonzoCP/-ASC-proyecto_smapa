# Guion de la defensa (15 a 20 minutos)

Sigue el orden del punto 5.6 de la pauta. Todos los comandos se ejecutan en PowerShell, desde la raíz del repositorio. Cada script tiene un nombre que dice lo que hace: no hace falta recordar comandos de Docker.

## Antes de la defensa (15 minutos antes)

1. Abrir **Docker Desktop** y esperar a que indique "Engine running".
2. Desplegar y comprobar que todo quede `healthy`:
   ```powershell
   .\scripts\deploy\deploy.ps1
   ```
   Si se quiere partir con los datos de demostración limpios, usar `-Reiniciar`, que borra los datos y pide confirmación.
3. Dejar abiertas estas pestañas del navegador:
   - http://localhost (aplicación);
   - http://localhost:3000 (Grafana, dashboard "SMAPA - Estado de servicios");
   - http://localhost:9090/targets (Prometheus);
   - el grupo de Telegram "SMAPA - Operación".
4. Tener abierto el diagrama [docs/diagramas/general.png](diagramas/general.png).

## 1. Problema y licitación (2 min)

- **Licitación 2770-120-LR26** de la Municipalidad de Maipú: Sistema de Gestión Integrado para SMAPA, con unos 206.000 clientes, 54.017,67 UF y 54 meses. Ver [licitacion/README.md](licitacion/README.md).
- Se implementa un **corte vertical del módulo comercial**: Sucursal Virtual, lecturas con IA, facturación simplificada y reclamos.
- Requisitos que guían la infraestructura:
  - RS 03, disponibilidad de 98,91 %;
  - RS 05, ciberseguridad y datos personales;
  - bases 9.3, monitores de servicios;
  - bases 9.8, respaldos en dos ubicaciones.

## 2. Infraestructura de la Unidad 1 (3 min)

Mostrar [diagramas/infraestructura-u1.png](diagramas/infraestructura-u1.png):

- 5 VMs en VirtualBox, con dos redes: la pública, donde solo está vm-lb, y la interna.
- vm-lb hace de balanceador, bastión SSH, NAT, monitoreo y respaldos. vm-app1 y vm-app2 son los nodos web. vm-db1 y vm-db2 son MySQL con replicación GTID, con keepalived manteniendo la IP virtual 10.10.10.20.

## 3. Arquitectura de la Unidad 2 (4 min)

Mostrar [diagramas/arquitectura-u2.png](diagramas/arquitectura-u2.png) y luego:

```powershell
docker compose ps
```

Se ven 20 contenedores, todos `(healthy)`. Puntos a explicar:

- **Cada VM se separó en sus procesos:** un contenedor por proceso.
- **Entrada única:** el `gateway`, que enruta por recurso.
- **3 microservicios con 2 réplicas cada uno:** `auth-clientes`, `reclamos` y `lecturas`.
- **4 redes:** `backend-net` y `data-net` son internas, y MySQL está en una red a la que el gateway no pertenece.
- **Sin root, versiones fijas y healthchecks.**
- **Todo en archivos:** si se borra, se recrea igual con un comando.

Para mostrar el balanceo entre réplicas:

```powershell
1..6 | ForEach-Object { (Invoke-RestMethod http://localhost/api/health).node }
```

Aparecen dos identificadores de contenedor distintos que se alternan: las dos réplicas de `lecturas`.

## 4. Demostración funcional (3 min)

En http://localhost:

- **Sucursal Virtual:** RUT `15432876-5`, contraseña `Demo2026!Smapa`. Mostrar cuentas, consumo y boletas, e **ingresar un reclamo**.
- **Panel Interno:** `admin@smapa.cl` / `admin123`. Ver el reclamo recién creado, **asignarlo y responderlo**.

## 5. Monitoreo, respaldo y recuperación (5 min)

**Monitoreo.** En Grafana, recorrer las filas: disponibilidad, rendimiento, réplica de MySQL e IA. Luego:

```powershell
.\scripts\demo\probar-alerta.ps1
```

El aviso llega a Telegram en unos 30 segundos.

**Logs.** Mostrar el dashboard **"SMAPA - Logs"** (enlace arriba a la derecha en el dashboard principal) y luego:

```powershell
.\scripts\demo\probar-logs.ps1
```

1. El script detiene `reclamos` y hace peticiones: el gateway responde 502.
2. En Grafana aparecen:
   - la barra de errores del gateway;
   - "502 /api/tickets" en las respuestas 5xx;
   - en "Solo errores", la línea `reclamos could not be resolved`.
3. Elegir **Servicio = reclamos** para ver sus últimas líneas.
4. Presionar Enter en la consola para levantar `reclamos` de nuevo.

**Caída de una réplica** (opcional, si hay tiempo):

```powershell
docker stop smapa-reclamos-2
```

La aplicación sigue funcionando y en un minuto y medio llega el aviso "reclamos funciona con 1 de 2 réplicas". Para dejarlo como estaba:

```powershell
docker start smapa-reclamos-2
```

**Respaldo y restauración:**

```powershell
.\scripts\demo\simulacro-restore.ps1
```

Escribir `SIMULACRO`. El script crea un ticket, borra la base completa (la API responde 503) y la recupera hasta el segundo anotado. Debe terminar con **"SIMULACRO EXITOSO"** y los conteos iguales.

**Caída del primario de MySQL:**

```powershell
docker compose stop mysql
.\scripts\failover\promover-replica.ps1
```

Escribir `PROMOVER`. Crear un reclamo en la app: funciona.

```powershell
.\scripts\failover\volver-a-primario.ps1
```

Escribir `VOLVER`. El reclamo creado durante la contingencia sigue ahí.

## 6. Componente de IA (2 min)

```powershell
.\scripts\demo\probar-ia.ps1
```

La tabla muestra los casos en que la IA acierta y la regla anterior no: el verano y el medidor nuevo con fuga.

Después, en la app: Panel Interno → Lecturas → medidor `MED-998877`.

- **Lectura anterior + 20:** mensaje verde.
- **Lectura anterior + 70:** mensaje amarillo con la explicación de la IA. La lectura queda "Pendiente Revisión" y no se factura.

Frase para cerrar: *"La IA es un segundo par de ojos en el momento en que se registra cada lectura: si el consumo no calza con lo esperado para ese medidor en esa época del año, la lectura queda retenida para revisión."*

## 7. Preguntas probables

| Pregunta | Respuesta corta |
| --- | --- |
| ¿Por qué los microservicios comparten la base de datos? | Para conservar la app al 100 % sin reescribirla: los controladores cruzan tablas. Es el patrón "base de datos compartida"; separarla es una mejora futura |
| ¿Cómo se comunican los microservicios? | Por HTTP: el gateway enruta según el recurso de la URL. `lecturas` llama a `ai-service` por HTTP interno. Un token Sanctum vale en los tres porque se verifica en la base compartida |
| ¿Qué pasa si cae la IA? | La lectura se registra igual con la regla anterior, en un máximo de 2 s, y llega la alerta `IANoDisponible` |
| ¿Por qué el failover de MySQL es manual? | Con dos nodos, el mayor riesgo es tener dos primarios. Es un comando y la aplicación no se reinicia |
| ¿Para qué respaldos si hay réplica? | La réplica copia también los errores: un `DROP DATABASE` llega en menos de un segundo. Solo un respaldo permite volver atrás |
| ¿Cómo se agrega una réplica más? | Se cambia `replicas: 2` por 3. El gateway y Prometheus la descubren por DNS, sin otro cambio |
| ¿Dónde están las contraseñas? | En `.env` y `secrets/`, fuera de Git. `deploy.ps1` genera las internas y no pasan por la línea de comandos |
| ¿Cuánto cuesta en la nube? | Año 1: unos $77,9 millones netos (1.888 UF), en Azure Chile Central. Ver [presupuesto.md](presupuesto.md) |

## Si algo falla en vivo

| Síntoma | Qué hacer |
| --- | --- |
| Un contenedor no está `healthy` | `docker compose logs <servicio> --tail 50` |
| La app responde 503 | `docker compose ps`: revisar MySQL y los microservicios. `Invoke-RestMethod http://localhost/api/health` muestra el estado de la base de datos |
| Grafana sin datos | `docker compose restart prometheus` |
| "SMAPA - Logs" vacío | `docker compose logs alloy --tail 20` y `docker compose restart alloy` |
| No llegan avisos a Telegram | Revisar los valores `TELEGRAM_*` en `.env` y luego `docker compose logs alertmanager` (no compartir esa salida: puede contener el token) |
| `deploy.ps1` no descarga imágenes | Si las imágenes ya están en el equipo, el script continúa solo. Si no, revisar la conexión, la VPN o la sesión de Docker Desktop |
| `deploy.ps1` dice "contingencia de MySQL activa" | Ejecutar primero `.\scripts\failover\volver-a-primario.ps1` |
