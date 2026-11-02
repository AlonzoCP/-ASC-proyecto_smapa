# Licitación 2770-120-LR26 — Sistema de Gestión Integrado SMAPA

| Dato | Valor |
| --- | --- |
| Código | 2770-120-LR26 |
| Organismo | Municipalidad de Maipú, a través de SMAPA (Servicio Municipal de Agua Potable y Alcantarillado de Maipú) |
| Publicación | 10-08-2026, en Mercado Público |
| Objeto | Sistema de Gestión Integrado (ERP) web y móvil, en arquitectura cloud: unos 25 módulos |
| Escala | Unos 206.000 clientes y 250 usuarios internos |
| Plazos | 360 días de implementación y 54 meses de contrato |
| Monto estimado | 54.017,67 UF |
| Ficha | https://www.mercadopublico.cl/Procurement/Modules/RFB/DetailsAcquisition.aspx?idlicitacion=2770-120-LR26 |

## Problema que aborda el proyecto

SMAPA atiende a los clientes de agua potable de Maipú y necesita reemplazar su sistema de gestión. La licitación es enorme, así que el proyecto implementa un **corte vertical funcional del módulo comercial**: un flujo completo y demostrable de punta a punta.

- **Sucursal Virtual (clientes):** iniciar sesión, ver cuentas, consumo y boletas, pagar e ingresar reclamos.
- **Panel Interno (funcionarios):** gestión de clientes, registro de lecturas en terreno, facturación simplificada y atención de reclamos (asignar, responder y cerrar).
- **Pérdidas comerciales:** detección de consumos atípicos con IA (posibles fugas o medidores detenidos).

**Fuera de alcance, justificado por tamaño:** la facturación electrónica real ante el SII, las integraciones con ArcGIS y SCADA, RRHH, contabilidad, bodega y los reportes regulatorios de la SISS.

## Requisitos que el proyecto implementa

| Requisito | Exigencia | Dónde se resuelve |
| --- | --- | --- |
| RU 01 | Autenticación por perfiles | Sanctum en `auth-clientes`; portales Cliente e Interno |
| RU 05 y RU 06 | Ingreso y estado de reclamos | Microservicio `reclamos` |
| RU 18 a RU 20 | Registro y validación de lecturas; detección de consumos atípicos | `lecturas` + `ai-service` |
| RS 01 | Solución en la nube | Contenedores portables; cotización en Azure Chile Central ([presupuesto](../presupuesto.md)) |
| RS 02 | Navegadores de escritorio y móviles | Frontend web por un único punto de entrada |
| RS 03 | Disponibilidad de 98,91 % | Réplicas, healthchecks, réplica de MySQL con failover |
| RS 05 | Ciberseguridad y datos personales (Leyes 21.663 y 21.719) | Redes internas, contenedores sin root, secretos fuera del repositorio |
| Bases 9.3 | Plan de contingencia con monitores de servicios | Prometheus, Grafana y Alertmanager con avisos a Telegram |
| Bases 9.6 | Servidor de pruebas similar a producción | El mismo `docker-compose.yml` en cualquier equipo |
| Bases 9.8 | Respaldo completo semanal + incremental, en dos ubicaciones, con prueba de restauración | Contenedor `backup`, restauración a un punto en el tiempo, simulacro |

Las bases técnicas y administrativas completas están publicadas en la ficha de Mercado Público.
