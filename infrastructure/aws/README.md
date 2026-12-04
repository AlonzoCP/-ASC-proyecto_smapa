# Infraestructura en AWS (Unidad 3)

Scripts de AWS CLI que crean y borran la infraestructura del equipo 2. Se ejecutan en **CloudShell, región us-east-1**.

La cuenta del curso no permite CloudFormation (`cloudformation:CreateStack` sin permiso para el grupo `Estudiantes`), así que la infraestructura reproducible es un script. La política `SoloVirginia` de la cuenta bloquea EC2 fuera de us-east-1.

## Por qué la VPC por defecto

La pauta (2.1) pide una VPC propia, pero la cuenta compartida llegó al máximo de 5 VPC en us-east-1 (`VpcLimitExceeded`, 2 de diciembre) y el profesor indicó usar la VPC por defecto (4 de diciembre). Para conservar la segmentación, dentro de ella se crean **subredes y tablas de rutas propias** (`172.31.100.0/24` pública y `172.31.101.0/24` privada), separadas de las subredes por defecto que usan los demás equipos. Los escaneos internos apuntan solo a las IPs del equipo.

## Qué crea `crear-linea-base.sh`

```text
VPC por defecto de la cuenta (172.31.0.0/16), zona us-east-1a; subredes y rutas propias
├── Subred pública 172.31.100.0/24 ── ruta 0.0.0.0/0 → Internet Gateway
│   └── EC2-Edge  t3.medium, 172.31.100.10, Elastic IP
│       gateway, frontend y monitoreo (compose.edge.yml) + NAT de la subred privada
└── Subred privada 172.31.101.0/24 ── ruta 0.0.0.0/0 → EC2-Edge (NAT)
    └── EC2-Core  t3.large, 172.31.101.10, sin IP pública
        microservicios, IA, MySQL, réplica y respaldos (compose.core.yml)
```

- Ubuntu Server 24.04 LTS (AMI oficial de Canonical) con Docker Engine y Compose desde el repositorio oficial de Docker, 2 GB de swap y este repositorio clonado en `/opt/smapa` (rama `unidad-3`).
- **NAT en EC2-Edge** (iptables `MASQUERADE` + reglas en `DOCKER-USER`, servicio `smapa-nat`) en lugar de un NAT Gateway, que cobra por hora aunque no se use.
- Todo con las etiquetas `Proyecto=SMAPA` y `Equipo=equipo2` y nombres `equipo-2-smapa-*` (la cuenta la comparten unos 8 equipos).
- Es la **línea base**: los Security Groups son permisivos a propósito (SSH y HTTP abiertos en edge; todo el tráfico de la VPC permitido) y los discos no están cifrados. Este estado se mide (evidencia "antes") y luego se endurece.

Los identificadores quedan en `~/equipo-2-smapa.env` de CloudShell. Como los dos integrantes usan el mismo usuario IAM, comparten ese archivo.

## Uso

```bash
# Crear (opcional: CLAVE_COMPANERO='ssh-ed25519 ...' para agregar la llave del Integrante 2)
./crear-linea-base.sh

# Apagar al terminar cada sesión de trabajo / volver a encender
source ~/equipo-2-smapa.env
aws ec2 stop-instances  --instance-ids $EDGE_ID $CORE_ID
aws ec2 start-instances --instance-ids $EDGE_ID $CORE_ID

# Borrar todo al final del proyecto (pide escribir BORRAR)
./borrar-todo.sh
```

## Acceso por SSH

`crear-linea-base.sh` imprime al final el bloque para `~/.ssh/config`. A EC2-Core se entra pasando por EC2-Edge (`ProxyJump`):

```bash
ssh smapa-edge
ssh smapa-core
```

## Despliegue de la aplicación

```bash
# En EC2-Core (primero)
cd /opt/smapa && ./scripts/ops/deploy.sh core
# En EC2-Edge
cd /opt/smapa && ./scripts/ops/deploy.sh edge
```

## Costos que siguen corriendo con las instancias apagadas

Los discos EBS (30 y 40 GB gp3) y la IPv4 pública de la Elastic IP se cobran aunque las instancias estén detenidas. `borrar-todo.sh` los elimina y al final comprueba que no quede ningún recurso con la etiqueta `Equipo=equipo2`.
