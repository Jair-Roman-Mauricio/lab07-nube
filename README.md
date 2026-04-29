# Laboratorio — Balanceador de Carga Local con Nginx, Docker, Node.js, React y PostgreSQL

## Descripción

Este laboratorio implementa un entorno completo de balanceo de carga local usando **Nginx** como balanceador (algoritmo Round Robin), tres instancias backend Node.js conectadas a una base de datos **PostgreSQL**, y un frontend en **React**. Todo orquestado con **Docker Compose** para facilitar la gestión y el despliegue.

---

## Requisitos previos

- **Docker** y **Docker Compose** instalados en tu sistema.
  - [Instalar Docker Desktop (Windows/Mac)](https://www.docker.com/products/docker-desktop/)
  - [Instalar Docker en Linux](https://docs.docker.com/engine/install/)
- (Opcional) **curl** para pruebas desde terminal.
- (Opcional) Navegador web moderno para acceder al frontend.

---

## Estructura del proyecto

```
parte_A/
├── backend/           # Node.js + Express + PostgreSQL (3 instancias)
├── frontend/          # React (Vite) + Nginx (estático)
├── nginx/             # Configuración de Nginx (balanceador)
├── docker-compose.yml # Orquestador de todos los servicios
└── README.md          # Esta guía
```

---

## 1. Instalación de Docker y Docker Compose

### Windows/Mac
- Descarga e instala [Docker Desktop](https://www.docker.com/products/docker-desktop/).
- Reinicia tu máquina si es la primera vez que lo instalas.

### Linux (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install -y docker.io docker-compose
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
# Cierra sesión y vuelve a entrar para aplicar el grupo docker
```

Verifica la instalación:
```bash
docker --version
docker compose version
```

---

## 2. Clonar o ubicar el proyecto

Coloca la carpeta `parte_A` en el directorio de trabajo de tu preferencia. Navega dentro de ella:

```bash
cd parte_A
```

---

## 3. Construir y levantar todos los servicios

```bash
docker compose up --build
```
- El parámetro `--build` fuerza la reconstrucción de las imágenes (útil si modificaste código).
- Esto levantará:
  - **PostgreSQL** (persistente en volumen local)
  - **backend1**, **backend2**, **backend3** (Node.js, cada uno en su contenedor)
  - **frontend** (React, servido por Nginx)
  - **nginx-lb** (balanceador de carga en el puerto 80)

Puedes ver los logs en tiempo real en la terminal.

---

## 4. Acceso y pruebas

### Frontend (React)
- Abre tu navegador en: [http://localhost](http://localhost)
- El frontend permite agregar/eliminar tareas (CRUD) y muestra el historial de peticiones, indicando qué backend respondió cada request (colores diferentes).

### API y balanceo
- Todas las rutas `/api/*` son balanceadas por Nginx entre los 3 backends.
- El frontend consume la API vía `/api/tasks`, `/api/health`, etc.

### Pruebas directas a los backends

```bash
curl http://localhost:8081/api/health   # backend1
curl http://localhost:8082/api/health   # backend2
curl http://localhost:8083/api/health   # backend3
```

### Prueba de balanceo Round Robin

```bash
for i in {1..9}; do curl -s http://localhost/api/health; echo; done
```
Verás alternarse los nombres de los 3 backends.

---

## 5. Configuración avanzada de Nginx

El archivo `nginx/nginx.conf` permite alternar entre algoritmos de balanceo:
- **Round Robin** (por defecto)
- **Least Connections**
- **IP Hash** (sticky sessions)
- **Pesos diferenciados**

Para cambiar el algoritmo:
1. Edita el bloque `upstream backend_pool` en `nginx/nginx.conf` (descomenta el algoritmo deseado).
2. Reinicia solo el contenedor de Nginx:
   ```bash
   docker compose restart nginx
   ```

---

## 6. Persistencia de datos

- Los datos de PostgreSQL se almacenan en un volumen Docker (`postgres_data`).
- Si detienes y vuelves a levantar los servicios, las tareas creadas se conservan.

---

## 7. Parar y limpiar los contenedores

Para detener todos los servicios:
```bash
docker compose down
```
Esto elimina los contenedores, pero **no borra los datos** de la base de datos.

Para limpiar todo (incluyendo los datos):
```bash
docker compose down -v
```

---

## 8. Solución de problemas comunes

- **Puerto 80 ocupado:**
  - Cambia el puerto en `docker-compose.yml` o libera el puerto en tu sistema.
- **backend3 falla al iniciar:**
  - Reinicia el contenedor: `docker compose restart backend3`
- **nginx-lb no arranca:**
  - Asegúrate de que todos los backends estén "Up" antes de reiniciar Nginx.
- **Permisos de Docker:**
  - En Linux, asegúrate de estar en el grupo `docker`.

---

## 9. Referencia rápida de comandos útiles

```bash
# Ver estado de los servicios
$ docker compose ps

# Ver logs de un servicio
$ docker compose logs backend1

# Acceso a la base de datos (psql)
$ docker compose exec postgres psql -U labuser -d labdb

# Acceso a un contenedor (shell)
$ docker compose exec backend1 sh
```

---

## 10. Diagrama de arquitectura

```
Cliente (curl/navegador)
        |
        v
   [Nginx:80] (balanceador)
      /   |   \
     v    v    v
[backend1][backend2][backend3] (Node.js)
      \    |   /
        [PostgreSQL]
```

---

## Créditos y licencia

- Laboratorio diseñado para prácticas de balanceo de carga local.
- Puedes modificar y reutilizar este entorno para tus propios experimentos.
