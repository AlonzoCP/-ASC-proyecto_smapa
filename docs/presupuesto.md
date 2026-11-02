# Presupuesto y cotización — SMAPA (Unidad 2)

Presupuesto estimado para poner en producción la solución de este proyecto: el corte vertical del módulo comercial de la licitación **2770-120-LR26** (Sucursal Virtual, lecturas con IA, facturación simplificada y reclamos), con la arquitectura de contenedores de la Unidad 2, dimensionada para los **206.000 clientes y 250 usuarios internos** de SMAPA. Responde al punto 4.10 de la pauta.

> Valores en pesos chilenos **netos** (sin IVA) salvo que se indique. Tipo de cambio: dólar observado **$991,82** (01-11-2026). UF: **$41.258,26** (02-11-2026).

## 1. Resumen

| Concepto | Monto |
| --- | ---: |
| Desarrollo (una vez, con 10 % de imprevistos) | $46.412.457 |
| Infraestructura Azure (12 meses) | $15.680.424 |
| Operación y mantención (12 meses) | $14.621.976 |
| IA: reentrenamiento trimestral (12 meses) | $1.178.184 |
| **Total año 1 (neto)** | **$77.893.041** |
| IVA (19 %) | $14.799.678 |
| **Total año 1 con IVA** | **$92.692.719** |
| Total año 1 en UF (neto) | 1.887,9 UF |

Desde el segundo año, el costo recurrente es de **$2.623.382 al mes** neto (63,6 UF): infraestructura, operación y reentrenamiento de la IA.

## 2. Supuestos

- **Nube:** Microsoft Azure, región **Chile Central** (Santiago). Los datos personales de los clientes quedan en Chile (Ley 21.719) y la latencia para los usuarios es mínima. Responde a RS 01 (solución en la nube).
- **Mismas imágenes y mismo Compose:** se despliegan las mismas imágenes Docker del proyecto. No se reescribe nada para la nube.
- **Precios de lista de Azure**, pago por uso, Linux. Las VM tienen precio publicado para Chile Central. Para discos, almacenamiento y balanceador se usa el precio de East US multiplicado por **1,40**, que es la diferencia de precio entre ambas regiones para la misma VM (D4s_v5: US$ 0,269/h en Chile Central y US$ 0,192/h en East US).
- **Sueldos:** brutos mensuales de mercado en Chile (fuentes al final). Costo empresa = sueldo × **1,35**: leyes sociales del empleador (~7 %), equipos y gastos generales (~8 %) y margen de la empresa (~20 %).
- **Plazo de desarrollo:** 5 meses. El proyecto académico se construyó en 6 semanas; a producción se agregan pruebas de carga, seguridad, integraciones y puesta en marcha.

## 3. Costos de desarrollo (una vez)

| Rol | Sueldo bruto mensual | Dedicación | Meses | Subtotal |
| --- | ---: | ---: | ---: | ---: |
| Jefe de proyecto | $1.723.763 | 50 % | 5 | $4.309.408 |
| Desarrolladores full stack semi senior (2) | $1.850.000 c/u | 100 % | 5 | $18.500.000 |
| Ingeniero DevOps | $1.757.909 | 50 % | 5 | $4.394.772 |
| Ingeniero de IA / datos | $2.400.000 | 50 % | 2 | $2.400.000 |
| Analista QA | $1.100.000 | 50 % | 3 | $1.650.000 |
| **Suma de sueldos** | | | | **$31.254.180** |
| Costo empresa (× 1,35) | | | | $42.193.143 |
| Imprevistos (10 %) | | | | $4.219.314 |
| **Total desarrollo** | | | | **$46.412.457** (1.124,9 UF) |

El equipo cubre lo que se hizo en este proyecto: la separación en 3 microservicios, el frontend, la infraestructura de contenedores (gateway, réplicas, monitoreo, respaldos, réplica de MySQL), el componente de IA y las pruebas.

## 4. Infraestructura en Azure Chile Central (mensual)

### Producción

| Recurso | US$/mes | CLP/mes |
| --- | ---: | ---: |
| 2 VM D4s_v5 (4 vCPU, 16 GB): nodos de aplicación en zonas 1 y 2 | US$ 392,74 | $389.527 |
| 2 VM D4s_v5: MySQL primario y réplica, en zonas distintas | US$ 392,74 | $389.527 |
| 1 VM D2s_v5 (2 vCPU, 8 GB): monitoreo y respaldos | US$ 97,82 | $97.020 |
| 5 discos Premium SSD P10 (128 GB) | US$ 138,07 | $136.943 |
| Blob Storage frío, 300 GB (segunda ubicación de respaldos) | US$ 4,20 | $4.169 |
| Load Balancer Standard (5 reglas, 500 GB procesados) | US$ 28,07 | $27.839 |
| IP pública estática | US$ 3,65 | $3.620 |
| Tráfico de salida: 300 GB (100 GB gratis) | US$ 36,20 | $35.904 |
| **Subtotal producción** | **US$ 1.093,49** | **$1.084.550** |

### Ambiente de pruebas (bases 9.6)

| Recurso | US$/mes | CLP/mes |
| --- | ---: | ---: |
| 1 VM D4s_v5: ambiente de pruebas con el mismo Compose (bases 9.6) | US$ 196,37 | $194.764 |
| 1 disco Premium SSD P10 | US$ 27,61 | $27.389 |
| **Subtotal pruebas** | **US$ 223,98** | **$222.152** |

**Total infraestructura: US$ 1.317,48 al mes ≈ $1.306.702.**

**Por qué este tamaño:**

- En Docker Desktop, los 20 contenedores caben en un solo computador: sus límites de memoria suman unos 4,1 GB. En producción se separan en nodos para cumplir **RS 03** (98,91 % de disponibilidad): dos nodos de aplicación en **zonas de disponibilidad distintas** detrás de un balanceador, igual que las 2 réplicas por servicio del proyecto.
- **MySQL primario y réplica en nodos propios**, también en zonas distintas, con 16 GB cada uno: la tabla de lecturas crece unos 2,5 millones de filas al año (206.000 medidores × 12 meses). Es la réplica con failover de la sección 10.
- **Monitoreo y respaldos en un nodo aparte:** si cae un nodo de aplicación, el monitoreo sigue funcionando y avisa. La segunda ubicación de los respaldos pasa de la carpeta de Windows a **Blob Storage** (bases 9.8).
- **Ambiente de pruebas idéntico a producción** (bases 9.6): una VM con el mismo `docker-compose.yml` que se usa en Docker Desktop.

**Optimización:** reservar las VM por 1 año rebaja su precio en torno a 37 %: unos **US$ 399,48 menos al mes** (≈ $396.210). Conviene hacerlo después de 2 o 3 meses, cuando el consumo real confirme el tamaño.

## 5. Operación y mantención (mensual)

| Concepto | CLP/mes |
| --- | ---: |
| DevOps / SRE al 25 % (monitoreo, respaldos, parches, simulacros) | $593.294 |
| Desarrollador al 25 % (mantención correctiva y evolutiva) | $624.375 |
| Dominio .cl (NIC Chile, $9.950 al año) y certificado TLS (Let's Encrypt, sin costo) | $829 |
| **Total operación y mantención** | **$1.218.498** |

Lo que ya está automatizado reduce este costo: el monitoreo avisa solo por Telegram (sin costo), los respaldos corren cada hora, la restauración y el failover son un comando cada uno, y el despliegue es un script. El 25 % de un DevOps alcanza para revisar alertas, aplicar parches, actualizar imágenes y hacer un simulacro de restauración al mes.

## 6. Componente de IA

| Concepto | Costo |
| --- | ---: |
| Desarrollo del modelo e integración | Incluido en desarrollo (ingeniero de IA, 2 meses al 50 %) |
| Infraestructura | **Sin costo adicional:** `ai-service` usa 256 MB y unos 30 ms por evaluación, dentro de los nodos de aplicación |
| Licencias o API externas | **Sin costo:** scikit-learn y FastAPI son software libre; el modelo corre en nuestros servidores y no paga por consulta |
| Reentrenamiento trimestral con datos reales (16 h de ingeniero de IA) | $294.545 por trimestre ≈ $98.182 al mes |

Se eligió un modelo propio y liviano (Isolation Forest) en vez de un servicio de IA externo pagado por consulta: el costo no crece con el número de lecturas (206.000 al mes) y los datos de consumo de los clientes no salen de la infraestructura de SMAPA (Ley 21.719).

## 7. Comparación con la licitación

La licitación estima **54.017,67 UF** para un ERP completo de unos 25 módulos, con 360 días de implementación y 54 meses de contrato. Este proyecto cubre 4 de esos módulos (Sucursal Virtual, lecturas, facturación simplificada y reclamos).

| Horizonte | Neto | UF | % del monto de la licitación |
| --- | ---: | ---: | ---: |
| Año 1 | $77.893.041 | 1.887,9 UF | 3,5 % |
| 54 meses (desarrollo + 54 meses de infraestructura, operación e IA) | $188.075.085 | 4.558,5 UF | 8,4 % |

Una proporción del orden de 8 % para 4 de 25 módulos es coherente: la infraestructura y el monitoreo de este proyecto ya están dimensionados para todo el sistema y servirían a los módulos que se agreguen.

## 8. Fuentes

- Precios de VM en Azure Chile Central y East US (D2s_v5, D4s_v5): [AzureSpeed, precios por región](https://www.azurespeed.com/AzureVmPricing/Regions/chilecentral) y [Standard_D4s_v5](https://www.azurespeed.com/AzureVmPricing/Standard_D4s_v5).
- Disco Premium SSD P10 (US$ 19,71/mes, East US, API de precios de Azure, octubre 2026): [Lucidity, Azure Disk Pricing 2026](https://lucidity.cloud/blog/azure-disk-pricing).
- Blob Storage (frío US$ 0,010/GB) y tráfico de salida desde Sudamérica (US$ 0,181/GB): [Eon, Azure Blob Storage pricing](https://www.eon.io/blog/azure-blob-storage-pricing).
- Load Balancer Standard (US$ 0,025/h por 5 reglas, US$ 0,005/GB): [Pump, Azure Load Balancer pricing](https://www.pump.co/blog/azure-load-balancer/).
- Dólar: [La Tercera, 02-11-2026](https://www.latercera.com/pulso/noticia/el-valor-del-dolar-en-chile-el-2-de-noviembre-de-2026/), [dolaronline.cl](https://www.dolaronline.cl/) y [Bloomberg Línea](https://www.bloomberglinea.com/quote/USDCLP:CUR/). UF: [UF Hoy, noviembre 2026](https://www.uf-hoy.com/valor-uf-noviembre-2026.html).
- Sueldos: jefe de proyecto [ChileTrabajos, julio 2026](https://www.chiletrabajos.cl/sueldos/jefe/proyecto); DevOps [Indeed Chile, agosto 2026](https://cl.indeed.com/career/devops/salaries); desarrollador full stack por nivel [Coderhouse, 2026](https://www.coderhouse.com/cl/sueldos/sueldo-desarrollador-full-stack-chile-2025) (semi senior: punto medio de su rango; IA: nivel senior; QA: nivel junior).
- Monto y alcance de la licitación: bases de la licitación 2770-120-LR26 (Mercado Público).
