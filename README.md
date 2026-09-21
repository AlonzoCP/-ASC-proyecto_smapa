# Proyecto de Administración de Sistemas Computacionales

Sistema de Gestión Comercial de la empresa SMAPA.

Este repositorio contiene el código del frontend (Angular) y backend para el proyecto de ASC.

## Estructura del proyecto

```text
.
├── frontend/       # Aplicación Angular
├── backend/        # Servidor backend (en desarrollo)
└── README.md

```

## Requisitos Previos
- [Node.js](https://nodejs.org/) 18 o superior.
- npm (incluido con Node.js) o un gestor compatible.
- Angular CLI (pnpm add -g @angular/cli) (Opcional, pero recomendado)

## FrontEnd (Angular)
# Instalación 

1. Clona el repositorio e ingresa a la carpeta del proyecto:

```text
git clone [https://github.com/AlonzoCP/-ASC-proyecto_smapa.git](https://github.com/AlonzoCP/-ASC-proyecto_smapa.git)
cd -ASC-proyecto_smapa/frontend
```

2. Instala las dependencias con PNPM:

```text
pnpm install
```

3. Levantar la aplicación en desarrollo

```text
pnpm start
```

Una vez compilado, abre tu navegador en http://localhost:4200. La aplicación se recargará automáticamente si cambias alguno de los archivos fuente.

## Comandos útiles

- Generar version de producción (Los archivos compilados se guardarán en el directorio dist/)

```text
	pnpm build
```

- Ejecutar pruebas unitarias

```text
	pnpm test
```

## Estructura principal

- `frontend/src/app/`: Componentes, servicios, módulos y lógica principal de la aplicación Angular.
- `frontend/src/assets`: Archivos estáticos (imágenes, estilos globales, fuentes).
- `frontend/src/environments/`: Configuraciones por entorno (desarrollo, producción).
- `frontend/angular.json`: Configuración principal de CLI de Angular.

## Solución de problemas

- Error de dependencias: Si ocurren problemas al instalar paquetes o levantar la app, borra la carpeta node_modules y el archivo de bloqueo, luego reinstala:

```text
	Remove-Item -Recurse -Force node_modules, pnpm-lock.yaml
	pnpm install
```

- Error de ejecución de scripts en Windows PowerShell: Si al ejecutar comandos te aparece un bloqueo de seguridad, abre PowerShell como Administrador y ejecuta:

```text
	Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```