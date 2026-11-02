# Diagramas

Los cuatro diagramas que pide la pauta (5.5). Cada uno tiene su fuente en Mermaid (`.mmd`), que GitHub dibuja directamente, y su imagen (`.png`), que se usa en los documentos y en el PDF.

| Diagrama | Imagen | Fuente |
| --- | --- | --- |
| Arquitectura general del sistema | [general.png](general.png) | [general.mmd](general.mmd) |
| Infraestructura de la Unidad 1 | [infraestructura-u1.png](infraestructura-u1.png) | [infraestructura-u1.mmd](infraestructura-u1.mmd) |
| Arquitectura containerizada de la Unidad 2 | [arquitectura-u2.png](arquitectura-u2.png) | [arquitectura-u2.mmd](arquitectura-u2.mmd) |
| Flujo entre servicios principales | [flujo-servicios.png](flujo-servicios.png) | [flujo-servicios.mmd](flujo-servicios.mmd) |

Para regenerar las imágenes después de editar una fuente:

```bash
npx -p @mermaid-js/mermaid-cli mmdc -i general.mmd -o general.png -b white -w 1600 -s 2
```

## Arquitectura general

![Arquitectura general](general.png)

## Infraestructura de la Unidad 1

![Infraestructura de la Unidad 1](infraestructura-u1.png)

## Arquitectura containerizada de la Unidad 2

![Arquitectura de la Unidad 2](arquitectura-u2.png)

## Flujo entre servicios: registrar una lectura

![Flujo entre servicios](flujo-servicios.png)
