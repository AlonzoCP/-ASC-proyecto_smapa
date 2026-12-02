# Infraestructura en AWS (Unidad 3)

Scripts de AWS CLI que crean y borran la infraestructura del equipo 2. Se ejecutan en **CloudShell, región us-east-1**.

La cuenta del curso no permite CloudFormation (`cloudformation:CreateStack` sin permiso para el grupo `Estudiantes`), así que la infraestructura reproducible es un script. La política `SoloVirginia` de la cuenta bloquea EC2 fuera de us-east-1.

## Qué crea `crear-linea-base.sh`

```text
VPC 10.20.0.0/16 (equipo-2-smapa-vpc), zona us-east-1a
├── Subred pública 10.20.1.0/24 ── ruta 0.0.0.0/0 → Internet Gateway
│   └── EC2-Edge  t3.medium, 10.20.1.10, Elastic IP
│       gateway, frontend y monitoreo (compose.edge.yml) + NAT de la subred privada
└── Subred privada 10.20.2.0/24 ── ruta 0.0.0.0/0 → EC2-Edge (NAT)
    └── EC2-Core  t3.large, 10.20.2.10, sin IP pública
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
