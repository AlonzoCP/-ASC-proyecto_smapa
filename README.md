# Proyecto de Administración de Sistemas Computacionales

Sistema de Gestión Comercial de la empresa SMAPA
Este repositorio contiene el código del frontend y backend para el proyecto de ASC.

## Estructura del proyecto

```text
.
├── frontend/       # Aplicación React
└── README.md

Aplicación frontend desarrollada con React y Vite.
## Requisitos
- [Node.js](https://nodejs.org/) 18 o superior.
- npm (incluido con Node.js) o un gestor compatible.

## Instalación

1. Clona el repositorio y entra en su directorio:
	```bash
	git clone <URL_DEL_REPOSITORIO>
	cd frontend
	```

2. Instala las dependencias necesarias:
	```bash
	pnpm install
	```

	Este comando instala React, React DOM, Vite y el resto de dependencias
	declaradas en `package.json`.

3. Si el proyecto utiliza variables de entorno, crea un archivo `.env` en la
	raíz a partir de `.env.example` y completa sus valores.

## Levantar la aplicación en desarrollo
Ejecuta:

```bash
pnpm dev
```

Luego abre en el navegador la URL mostrada por Vite, normalmente
<http://localhost:5173>.

## Otros comandos

```bash
npm run build      # Genera la versión de producción
npm run preview    # Previsualiza la compilación de producción
```

## Estructura principal

- `frontend/src/`: código fuente de la aplicación React.
- `frontend/src/App.tsx`: componente principal.
- `frontend/src/main.tsx`: punto de entrada de la aplicación.

## Solución de problemas

Si aparecen errores de dependencias, elimina `node_modules` y el archivo
`package-lock.json`, vuelve a ejecutar `npm install` y levanta nuevamente el
servidor con `npm run dev`.
