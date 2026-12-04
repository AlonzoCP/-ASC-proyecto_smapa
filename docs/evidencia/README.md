# Evidencia de seguridad (Unidad 3)

La Unidad 3 se evalúa comparando el estado **antes** y **después** de cada medida. Toda la evidencia vive aquí:

```text
docs/evidencia/
├── entorno/    restricciones de la cuenta AWS (región, cuotas, permisos)
├── antes/      línea base: la solución de la Unidad 2 en AWS, sin endurecer
└── despues/    el mismo estado medido después de aplicar las medidas
```

## Cómo se captura

Con un solo script, `scripts/evidencia/capturar.sh <antes|despues> <ámbito>`, para que el antes y el después se obtengan con los mismos comandos y queden con los mismos nombres de archivo:

| Ámbito | Dónde | Qué captura |
| --- | --- | --- |
| `aws` | CloudShell | Instancias, IMDS, rol, Security Groups, subredes, rutas, NACL, discos, Elastic IP |
| `host` | Cada instancia, con `sudo` | Lynis, `sshd -T`, puertos, servicios, UFW, DOCKER-USER, fail2ban, actualizaciones, IMDS y seguridad de cada contenedor |
| `imagenes` | Cada instancia, con `sudo` | Trivy (HIGH y CRITICAL) sobre las imágenes en ejecución, con un resumen |
| `interno` | EC2-Edge | nmap hacia la IP de EC2-Core (solo esa IP) |
| `externo` | PC del equipo | nmap, cabeceras HTTP/HTTPS, `/api/health`, login genérico y testssl.sh |
| `gitleaks` | Raíz del repositorio | gitleaks sobre todo el historial |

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

## Pendiente

- `antes/gitleaks-antes.json` (resultado vacío: sin secretos en el historial) no registra el comando ni la versión de gitleaks con que se generó. Conviene repetirlo con la función `ev` (el historial anterior a la Unidad 3 no cambió, así que el resultado es equivalente) y guardar el comando junto al resultado.
