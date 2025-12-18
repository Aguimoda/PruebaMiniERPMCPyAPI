# Guía de Instalación - MiniERP

## Requisitos Previos

- Docker Desktop instalado y corriendo
- Python 3.11+ (solo para MCP local)
- Git (opcional, para clonar)
- 2GB de RAM disponible
- 5GB de espacio en disco

## Instalación Rápida (1 comando)

```bash
make setup
```

Esto hará:
1. Limpiar instalaciones previas
2. Construir imágenes Docker
3. Arrancar servicios
4. Esperar a que todo esté listo
5. Inicializar datos demo
6. Ejecutar tests de verificación

## Instalación Manual (paso a paso)

### 1. Clonar o copiar el proyecto

```bash
cd /ruta/donde/quieras
git clone <repo> MiniERP
cd MiniERP
```

O simplemente copia la carpeta completa.

### 2. Configuración (opcional)

Si quieres personalizar la configuración:

```bash
cp .env.example .env
nano .env  # Editar configuración
```

### 3. Construir imágenes

```bash
make build
# O directamente:
docker-compose build
```

### 4. Arrancar servicios

```bash
make up
# O directamente:
docker-compose up -d
```

### 5. Esperar a que arranquen

```bash
# Espera 30-45 segundos
sleep 45

# Verificar logs
make logs
```

Busca el mensaje: `✅ Database initialized & embeddings generated`

### 6. Inicializar datos demo

```bash
make init
# O directamente:
docker-compose exec backend python init_data.py
```

Debes ver: `✅ Demo data initialized`

### 7. Verificar que funciona

```bash
make test
# O directamente:
./QUICK_TEST.sh
```

Debes ver respuestas JSON en los 3 tests.

## Verificación de Instalación

### Opción 1: Con make

```bash
make status
```

### Opción 2: Manual

```bash
# 1. Verificar contenedores
docker-compose ps
# Deben estar "Up" los 3: backend, db, redis

# 2. Verificar API
curl http://localhost:8000/health
# Debe devolver: {"status":"OK"}

# 3. Verificar búsqueda semántica
curl -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear cliente"}'
# Debe devolver lista de herramientas
```

## Problemas Comunes

### Error: "User not found"

**Causa**: Los datos demo no están inicializados.

**Solución**:
```bash
make init
```

### Error: "Connection refused"

**Causa**: Los servicios no han arrancado completamente.

**Solución**:
```bash
# Esperar más tiempo
sleep 30
make status

# Si sigue fallando, reiniciar
make restart
sleep 30
make status
```

### Error: "could not translate host name 'db'"

**Causa**: Problema de red Docker.

**Solución**:
```bash
make down
make up
```

### Error: "relation 'groups' does not exist"

**Causa**: Las tablas no se crearon.

**Solución**:
```bash
make fix
```

### Reparación Automática

Para cualquier problema:

```bash
make fix
```

Este comando:
1. Verifica que el backend responda
2. Reinicia si es necesario
3. Crea las tablas si faltan
4. Inicializa datos si faltan
5. Ejecuta tests finales

## Desinstalación

### Detener servicios (mantiene datos)

```bash
make down
```

### Desinstalación completa (elimina todo)

```bash
make clean
```

**ADVERTENCIA**: Esto elimina:
- Todos los contenedores
- Todos los volúmenes
- Toda la base de datos
- Todos los datos

## Instalación en Otro Ordenador

### Opción 1: Copiar carpeta completa

1. Copia toda la carpeta `MiniERPPruebaFastAPIMCP`
2. En el nuevo ordenador:
   ```bash
   cd MiniERPPruebaFastAPIMCP
   make setup
   ```

### Opción 2: Desde Git (recomendado)

1. Crear repositorio Git:
   ```bash
   cd MiniERPPruebaFastAPIMCP
   git init
   git add .
   git commit -m "Initial commit"
   git remote add origin <tu-repo>
   git push -u origin main
   ```

2. En el nuevo ordenador:
   ```bash
   git clone <tu-repo> MiniERP
   cd MiniERP
   make setup
   ```

## Integración con Claude Desktop

Ver sección completa en [README.md](README.md#-integración-con-claude-desktop)

### Resumen rápido:

1. Instalar dependencias MCP:
   ```bash
   cd mcp
   pip install -r requirements.txt
   ```

2. Configurar Claude Desktop en:
   - macOS: `~/.config/claude/claude_desktop_config.json`
   - Windows: `%APPDATA%\Claude\claude_desktop_config.json`

3. Añadir configuración (ajustar ruta):
   ```json
   {
     "mcpServers": {
       "minierp": {
         "command": "python",
         "args": ["/ruta/completa/a/MiniERP/mcp/server.py"],
         "env": {
           "FASTAPI_URL": "http://localhost:8000",
           "USER_ID": "1"
         }
       }
     }
   }
   ```

4. Reiniciar Claude Desktop

## Comandos Útiles

```bash
# Ver ayuda
make help

# Ver logs en tiempo real
make logs

# Ver estado completo
make status

# Reiniciar todo
make restart

# Tests rápidos
make test

# Reparar problemas
make fix
```

## Soporte

Si encuentras problemas:

1. Ejecuta `make status` y guarda el output
2. Ejecuta `make logs` y guarda las últimas 50 líneas
3. Intenta `make fix`
4. Si persiste, revisa [README.md](README.md#-troubleshooting)

## Próximos Pasos

Una vez instalado:

1. Lee [README.md](README.md) para documentación completa
2. Explora las APIs en http://localhost:8000/docs
3. Prueba la integración con Claude Desktop
4. Añade tus propias herramientas en `backend/semantic_search.py`
