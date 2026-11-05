# Presupuesto académico — SMAPA (Unidad 2)

Presupuesto referencial para desplegar y mantener el corte vertical desarrollado
por dos estudiantes durante dos meses: Sucursal Virtual, lecturas con IA,
facturación simplificada y reclamos. Este escenario corresponde a una
demostración académica y no a una operación municipal productiva para 206.000
clientes.

> Valores en pesos chilenos netos (sin IVA). Los montos son estimaciones
> referenciales y deben confirmarse con una cotización vigente del proveedor.

## 1. Resumen

| Concepto | Cálculo | Monto |
| --- | ---: | ---: |
| Desarrollo del sistema (dos meses) | Precio cerrado del proyecto | $3.500.000 |
| VPS NVMe 8 (primer año) | $7.500 aprox. × 12 meses | $90.000 |
| Mantenimiento durante el primer año | $200.000 × 10 meses | $2.000.000 |
| **Total primer año (neto)** |  | **$5.590.000** |
| IVA (19 %) |  | $1.062.100 |
| **Total primer año con IVA** |  | **$6.652.100** |

El mantenimiento se cobra durante 10 meses el primer año, porque se considera
un período inicial de garantía y puesta en marcha. Desde el segundo año se
consideran 12 meses de mantenimiento:

| Período | Desarrollo | VPS | Mantenimiento | Total neto |
| --- | ---: | ---: | ---: | ---: |
| Año 1 | $3.500.000 | $90.000 | $2.000.000 | **$5.590.000** |
| Año 2 | — | $90.000 | $2.400.000 | **$2.490.000** |
| Año 3 | — | $90.000 | $2.400.000 | **$2.490.000** |
| **Total 3 años** | **$3.500.000** | **$270.000** | **$6.800.000** | **$10.570.000** |

## 2. Supuestos del escenario académico

- El sistema se despliega completo en un único VPS Linux con Docker Engine y
  Docker Compose.
- El VPS considerado tiene como referencia 4 vCPU, 8 GB de RAM, 120 GB NVMe,
  IPv4 pública y Ubuntu Server 22.04/24.04 LTS. Si el plan NVMe 8 ofrece menos
  recursos, se debe validar el rendimiento antes de contratarlo.
- Se mantienen los contenedores actuales, las cuatro redes Docker, el
  monitoreo, los respaldos, la réplica de MySQL y el servicio de IA.
- El VPS es suficiente para demostraciones y carga baja; no garantiza la
  disponibilidad, capacidad ni separación física requeridas para una
  operación municipal.
- El precio del VPS se estima en $90.000 por año, equivalente a $269.568 por
  tres años según la referencia considerada. La diferencia se debe confirmar
  con el proveedor y puede incluir impuestos, promociones o renovación.
- El desarrollo corresponde a dos estudiantes durante dos meses. El monto
  incluye implementación, integración, pruebas básicas, documentación y
  despliegue inicial.
- El dominio, los respaldos externos y eventuales servicios adicionales no
  están incluidos, salvo que se acuerde expresamente.

## 3. Costos de desarrollo

| Actividad | Alcance | Monto |
| --- | --- | ---: |
| Análisis y planificación | Revisión del alcance y preparación del entorno | Incluido |
| Desarrollo de la aplicación | Frontend, microservicios y funcionalidades comerciales | Incluido |
| Infraestructura | Docker Compose, redes, volúmenes y configuración | Incluido |
| Datos y continuidad | MySQL, réplica, respaldos y restauración | Incluido |
| Monitoreo | Prometheus, Grafana, alertas y logs | Incluido |
| IA | `ai-service`, Isolation Forest e integración con lecturas | Incluido |
| Pruebas y documentación | Validaciones básicas, manuales y despliegue | Incluido |
| **Precio de desarrollo por dos meses** |  | **$3.500.000** |

El precio es una referencia comercial para el trabajo realizado por el equipo
académico. No equivale al costo de contratar cinco roles profesionales ni
incluye pruebas de carga, auditorías de seguridad, SLA o soporte 24/7.

## 4. Infraestructura del VPS

### Requisitos recomendados

| Recurso | Mínimo funcional | Recomendado |
| --- | ---: | ---: |
| CPU | 2 vCPU | 4 vCPU |
| Memoria RAM | 8 GB | 12–16 GB |
| Almacenamiento | 80 GB NVMe | 120 GB NVMe |
| Sistema operativo | Ubuntu Server 22.04 LTS | Ubuntu Server 24.04 LTS |
| Swap | 2 GB | 2–4 GB |
| Red | IPv4 pública y 100 Mbps | 1 Gbps |

El Compose actual define límites de memoria cercanos a 4,8 GB para todos los
servicios y réplicas. El sistema operativo, Docker, MySQL, los respaldos y el
crecimiento de logs requieren memoria adicional. Por eso 8 GB permite una
demostración con poca carga, mientras que 12–16 GB entrega un margen más
seguro.

Se deben permitir los puertos 22/TCP para administración y 80/443 TCP para la
aplicación. Grafana y Prometheus deben permanecer restringidos a localhost,
VPN o túnel SSH, no expuestos directamente a Internet. Alertmanager necesita
salida HTTPS para enviar avisos a Telegram.

## 5. Operación y mantenimiento

| Actividad | Frecuencia | Cobertura |
| --- | --- | --- |
| Revisión de alertas y salud | Según alerta | Prometheus, Grafana y Telegram |
| Aplicación de actualizaciones | Mensual | Sistema operativo e imágenes Docker |
| Verificación de respaldos | Mensual | Integridad y espacio disponible |
| Simulacro de restauración | Trimestral | Validación de recuperación |
| Corrección de errores menores | Según necesidad | Aplicación y configuración |
| **Mantenimiento** | **10 meses el primer año** | **$200.000 mensuales** |

El primer año se cobran 10 meses de mantenimiento por el período inicial de
garantía y puesta en marcha. Desde el segundo año se cobran 12 meses, por lo
que el mantenimiento anual asciende a $2.400.000.

El mantenimiento no incluye nuevas funcionalidades mayores, migraciones de
arquitectura, atención 24/7, soporte presencial ni garantías de disponibilidad
municipal. Esos servicios se cotizan por separado.

## 6. Componente de IA

| Concepto | Costo |
| --- | ---: |
| Modelo Isolation Forest e integración | Incluido en desarrollo |
| Infraestructura adicional | $0; usa el VPS existente |
| Licencias o API externas | $0; usa FastAPI y scikit-learn |
| Reentrenamiento | Incluido en mantenimiento, si se requiere |

El `ai-service` no requiere GPU ni un proveedor externo de IA. Utiliza poca
memoria y procesa las evaluaciones dentro del mismo VPS. Si la IA no responde,
el servicio `lecturas` utiliza la regla anterior y continúa registrando la
lectura.

## 7. Alcance y limitaciones

Este presupuesto es apropiado para:

- defensa y demostración del proyecto;
- pruebas funcionales y carga baja;
- un entorno académico o piloto;
- acceso remoto mediante un VPS.

No representa una cotización para operar toda la plataforma de SMAPA. Para
producción municipal se necesitarían, entre otros elementos, nodos redundantes,
zonas de disponibilidad, balanceo, respaldos externos, pruebas de carga,
seguridad formal, soporte y un SLA.

La reposición automática de contenedores se mantiene mediante
`restart: unless-stopped`. Sin embargo, la promoción de la réplica de MySQL y
el retorno al primario siguen siendo procedimientos manuales para evitar dos
primarios aceptando escrituras simultáneamente.

## 8. Comparación con el escenario productivo

El presupuesto anterior, basado en Azure y en la escala de la licitación,
estimaba una operación productiva municipal. Este presupuesto académico reduce
el costo al compartir un único VPS y limitar el soporte al mantenimiento
periódico.

| Escenario | Primer año neto | Objetivo |
| --- | ---: | --- |
| Académico en VPS | **$5.590.000** | Demostración, piloto y carga baja |
| Productivo municipal | $77.893.041 | Alta disponibilidad y escala de la licitación |

La diferencia no representa una contradicción: son niveles de servicio y
riesgo distintos. La primera alternativa es la adecuada para el contexto de
dos estudiantes y un presupuesto limitado; la segunda solo sería necesaria si
el sistema se ofreciera como servicio municipal productivo.
