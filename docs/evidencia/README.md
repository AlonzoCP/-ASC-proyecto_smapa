# Evidencia de seguridad (Unidad 3)

La Unidad 3 se evalúa comparando el estado **antes** y **después** de cada medida. Toda la evidencia vive aquí:

```text
docs/evidencia/
├── antes/      línea base: la solución de la Unidad 2 en AWS, sin endurecer (07-12-2026, 11:30–12:45)
└── despues/    el mismo estado medido después de aplicar las medidas (07-12-2026, 17:30–17:55)
```

## Cómo se captura

Con un solo script, `scripts/evidencia/capturar.sh <antes|despues> <ámbito>`, para que el antes y el después se obtengan con los mismos comandos y queden con los mismos nombres de archivo:

| Ámbito | Dónde | Qué captura |
| --- | --- | --- |
| `aws` | CloudShell | Instancias, IMDS, rol, Security Groups, subredes, rutas, NACL, discos, Elastic IP |
| `host` | Cada instancia, con `sudo` | Lynis, `sshd -T`, puertos, servicios, UFW, DOCKER-USER, fail2ban, actualizaciones, IMDS y seguridad de cada contenedor |
| `imagenes` | Cada instancia, con `sudo` | Trivy (HIGH y CRITICAL) sobre las imágenes en ejecución, con un resumen |
| `interno` | EC2-Edge | nmap hacia la IP de EC2-Core (solo esa IP) |
| `externo` | CloudShell (con `nmap` y `bind-utils`) | nmap, cabeceras HTTP/HTTPS, `/api/health`, login genérico y testssl.sh |
| `gitleaks` | Raíz del repositorio | gitleaks sobre todo el historial |
| `cripto` | EC2-Core y EC2-Edge, en `/opt/smapa` | TLS de la aplicación a MySQL, `REQUIRE SSL`, certificado, réplica y secretos de Parameter Store vs `.env` |

Trivy (0.77.0) y gitleaks (8.30.1) se descargan de sus publicaciones oficiales en GitHub y se verifican con su archivo de checksums SHA-256; testssl.sh se clona en la etiqueta v3.2.5. Cada ejecución deja un `.tar.gz` en la carpeta personal para descargarlo y copiarlo aquí.

## Reglas

1. **Cada archivo indica la fecha y el comando exacto** con que se obtuvo, para que cualquiera pueda reproducirlo (Parte E del enunciado). En CloudShell se usa esta función:

   ```bash
   ev() { local f="$1"; shift; mkdir -p ~/evidencia/"$(dirname "$f")"
          { echo "# Fecha: $(date -Is)"; echo "# Comando: $*"; echo; "$@" 2>&1; } | tee ~/evidencia/"$f"; }
   # ejemplo: ev antes/sg-edge.txt aws ec2 describe-security-groups --group-ids sg-...
   ```

2. **El mismo comando antes y después**, con el mismo nombre de archivo en `antes/` y `despues/`, para que la comparación sea directa.
3. Las capturas de pantalla llevan la fecha en el nombre (`2026-12-03-grafana.png`).
4. Los escaneos (nmap, testssl) solo se ejecutan contra las IPs del equipo 2.
5. **Nunca** se guardan aquí contraseñas, tokens, llaves privadas ni el contenido de `.env`.

## Resultados

El análisis y la tabla comparativa están en [`docs/seguridad-u3.md`](../seguridad-u3.md), sección 5. Además, `despues/` tiene tres carpetas sin equivalente en `antes/`, porque miden cosas que no existían en la línea base:

- `servicios/`: rol, llave KMS, bucket, presupuesto y secretos de Parameter Store, generados por `infrastructure/aws/preparar-servicios.sh` en CloudShell (01–14 el 04-12; 15–17 el 07-12).
- `cripto-ec2-core/` y `cripto-ec2-edge/`: TLS de la aplicación a MySQL y secretos de Parameter Store comparados con `.env` sin mostrar valores (`capturar.sh despues cripto`).
- `externo/08-limite-login.txt`: prueba del límite de intentos de login (429), copiada de la terminal de CloudShell.

`despues/s3/` tampoco tiene equivalente en `antes/` porque en la línea base no había respaldos fuera del host; lo generó `scripts/ops/respaldos-s3.sh restaurar-prueba`.

`antes/gitleaks-antes.json` es el resultado inicial (vacío) de la Unidad 3; no registra el comando ni la versión, por eso se repitió con `capturar.sh antes gitleaks` (`antes/gitleaks/`).
