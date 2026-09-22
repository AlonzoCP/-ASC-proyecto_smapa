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
# FrontEnd (Angular)

## Requisitos Previos
- [Node.js](https://nodejs.org/) 18 o superior.
- npm (incluido con Node.js) o un gestor compatible.
- Angular CLI (pnpm add -g @angular/cli) (Opcional, pero recomendado)

## Instalación 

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

# BackEnd (Laravel)
## Requisitos Previos
- PHP (v8.2 o superior) con las extensiones `zip`, `pdo_mysql` y `mbstring` habilitadas en el `php.ini`.
- Composer (gestor de dependencias PHP).
- Docker Desktop (en ejecución).

## Instalación 

### Paso 1: Levantar la Base de Datos con Docker
1. Asegúrate de que Docker Desktop esté corriendo.
2. Crea la red interna de Docker:
   ```bash
   docker network create smapa-network
   ```
3. Inicia el contenedor de MySQL (configurado en el puerto 3307):
	```bash
   docker run -d --name smapa-mysql --network smapa-network -p 3307:3306 -e MYSQL_ROOT_PASSWORD=rengo -e MYSQL_DATABASE=smapa_comercial -e MYSQL_USER=smapa_user -e MYSQL_PASSWORD=rengo -v smapa_mysql_data:/var/lib/mysql mysql:8.0
	```
5. Verifica que el contenedor esté en estado Up:
   ```bash
   docker ps
   ```

### Paso 2: Configuración del Proyecto Laravel
1. Desde la carpeta backend, instala las dependencias de Composer:
   ```bash
   composer install
   ```
2. Copia el archivo de entorno de ejemplo:
   ```bash
   cp .env.example .env
   ```
4. Configura los parámetros de la base de datos en el archivo .env:
   ```bash
   DB_CONNECTION=mysql
   DB_HOST=127.0.0.1
   DB_PORT=3307
   DB_DATABASE=smapa_comercial
   DB_USERNAME=smapa_user
   DB_PASSWORD=rengo
   ```
6. Genera la clave de encriptación de la aplicación:
   ```bash
   php artisan key:generate
   ```

### Paso 3: Migraciones y Publicación de Rutas API
1. Ejecuta las migraciones de la base de datos para construir todas las tablas del Módulo Comercial:
   ```bash
	php artisan migrate
   ```  
2. (Opcional) Si vuelves a clonar en una máquina limpia, asegúrate de que las rutas API estén instaladas:
   ```bash
	php artisan install:api
   ```

### Paso 4: Levantar el servidor Backend:
1. Inicia el servidor local de desarrollo de Laravel:
   ```bash
	php artisan serve
   ```
El servidor quedará escuchando en http://127.0.0.1:8000.
