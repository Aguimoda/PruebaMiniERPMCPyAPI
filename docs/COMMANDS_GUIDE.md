# 📋 Guía de Comandos - MiniERP

**Referencia completa de todos los comandos disponibles.**

---

## 🔍 Tabla rápida

| Necesitas | Comando | Tiempo |
|-----------|---------|--------|
| **Setup completo** | `make setup` | 2-3 min |
| **Verificar estado** | `make status` | 5 seg |
| **Tests rápidos** | `make test` | 1-2 min |
| **Reparar problemas** | `make fix` | 1-2 min |
| **Ver logs** | `make logs` | ∞ |
| **Parar servicios** | `make down` | 10 seg |
| **Limpiar todo** | `make clean` | 20 seg |

---

## 🔨 Comandos make

### `make help`
**Qué hace**: Muestra todos los comandos disponibles

```bash
make help
```

**Output**: Lista de comandos con descripción

---

### `make setup` (⭐ RECOMENDADO)
**Qué hace**: Setup completo desde cero

```bash
make setup
```

**Realiza**:
1. `make clean` - Limpia instalaciones previas
2. `make build` - Construye imágenes
3. `make up` - Arranca servicios
4. Espera 45 segundos
5. `make init` - Inicializa datos
6. `make test` - Ejecuta tests
7. `make verify` - Verificación completa

**Tiempo**: 2-3 minutos  
**Resultado esperado**: "✅ Setup completado exitosamente"

**Cuándo usar**: Primera instalación o después de `make clean`

---

### `make build`
**Qué hace**: Construir imágenes Docker sin cache

```bash
make build
```

Equivalente a:
```bash
docker-compose build
```

**Tiempo**: 1-2 minutos  
**Cuándo usar**: Después de cambios en `Dockerfile` o `requirements.txt`

---

### `make up`
**Qué hace**: Arrancar servicios en background

```bash
make up
```

Equivalente a:
```bash
docker-compose up -d
```

**Tiempo**: 5-10 segundos de inicio  
**Cuándo usar**: Después de `make build` o `make down`

**Verifica que arranque**:
```bash
make status
```

---

### `make down`
**Qué hace**: Detener servicios (mantiene datos)

```bash
make down
```

Equivalente a:
```bash
docker-compose down
```

**Tiempo**: 10 segundos  
**Resultado**: Contenedores detenidos, datos persistidos  
**Cuándo usar**: Cambios en `docker-compose.yml` o pausa de desarrollo

---

### `make restart`
**Qué hace**: Reiniciar servicios

```bash
make restart
```

Equivalente a:
```bash
docker-compose restart
```

**Tiempo**: 20 segundos  
**Cuándo usar**: Cuando algo no responde

---

### `make clean` (⚠️ DESTRUCTIVO)
**Qué hace**: Eliminar todo (contenedores, volúmenes, datos)

```bash
make clean
```

Equivalente a:
```bash
docker-compose down -v
```

**Advertencia**: 🚠 **ELIMINA TODOS LOS DATOS**  
**Tiempo**: 20 segundos  
**Cuándo usar**: Cuando necesites empezar desde cero

**Después de `make clean`, siempre**:
```bash
make setup
```

---

### `make init`
**Qué hace**: Inicializar datos demo

```bash
make init
```

Equivalente a:
```bash
docker-compose exec backend python init_data.py
```

**Tiempo**: 5 segundos  
**Resultado esperado**: "✅ Demo data initialized"  
**Cuándo usar**: Después de `make up` (si no se hizo automáticamente)

---

### `make logs`
**Qué hace**: Ver logs del backend en tiempo real

```bash
make logs
```

Equivalente a:
```bash
docker-compose logs -f backend
```

**Resultado**: Logs en vivo, actualiza constantemente  
**Salir**: `Ctrl+C`  
**Cuándo usar**: Debuggear problemas

---

### `make test` (🧪 TESTS RÁPIDOS)
**Qué hace**: Ejecutar 3 tests fundamentales

```bash
make test
```

Equivalente a:
```bash
./scripts/test/QUICK_TEST.sh
```

**Tests**:
1. Health check
2. Búsqueda semántica (crear cliente)
3. Crear cliente (validación)

**Tiempo**: 1-2 minutos  
**Cuándo usar**: Verificación rápida de que funciona

---

### `make status`
**Qué hace**: Ver estado del sistema

```bash
make status
```

Equivalente a:
```bash
./scripts/utils/check_status.sh
```

**Muestra**:
- Estado de contenedores (Running/Stopped)
- Puertos asignados
- Accesibilidad de servicios

**Tiempo**: 5 segundos  
**Cuándo usar**: Antes de cualquier cosa

---

### `make verify`
**Qué hace**: Verificación completa de reproducibilidad

```bash
make verify
```

Equivalente a:
```bash
./scripts/test/verify_system.sh
```

**Tests** (20+):
- Infraestructura Docker
- Conectividad (BD, Redis, API)
- Base de datos
- Embeddings
- Búsqueda semántica
- Permisos
- Reglas de negocio
- Reproducibilidad

**Tiempo**: 3-5 minutos  
**Cuándo usar**: Antes de hacer commit, después de cambios importantes

---

### `make fix`
**Qué hace**: Reparación automática de problemas

```bash
make fix
```

Equivalente a:
```bash
./scripts/utils/fix_and_retry.sh
```

**Realiza**:
1. Verifica conectividad
2. Reinicia si es necesario
3. Recrea tablas si faltan
4. Reinicializa datos si faltan
5. Ejecuta tests

**Tiempo**: 1-2 minutos  
**Cuándo usar**: Cuando algo no funciona

---

## 📝 Scripts Directos (sin make)

### Setup Scripts

#### `./scripts/setup/autonomous_fix.sh`
Setup autónomo completo con reparación.

```bash
./scripts/setup/autonomous_fix.sh
```

**Equivalente a**: `make setup`

---

#### `./scripts/setup/setup_and_test.sh`
Setup + inicialización + tests.

```bash
./scripts/setup/setup_and_test.sh
```

---

### Test Scripts

#### `./scripts/test/QUICK_TEST.sh`
3 tests rápidos.

```bash
./scripts/test/QUICK_TEST.sh
```

**Equivalente a**: `make test`

---

#### `./scripts/test/comprehensive_audit.sh`
Auditoría exhaustiva (25+ tests).

```bash
./scripts/test/comprehensive_audit.sh
```

**Tiempo**: 5-10 minutos  
**Resultado**: Reporte detallado de todos los componentes

---

#### `./scripts/test/verify_system.sh`
Verificación de reproducibilidad.

```bash
./scripts/test/verify_system.sh
```

**Equivalente a**: `make verify`

---

### Utility Scripts

#### `./scripts/utils/check_status.sh`
Ver estado del sistema.

```bash
./scripts/utils/check_status.sh
```

**Equivalente a**: `make status`

---

#### `./scripts/utils/fix_and_retry.sh`
Reparación automática.

```bash
./scripts/utils/fix_and_retry.sh
```

**Equivalente a**: `make fix`

---

#### `./scripts/utils/monitor_progress.sh`
Monitorear progreso del setup.

```bash
./scripts/utils/monitor_progress.sh
```

---

## 📈 Flujos Completos por Caso de Uso

### ✅ Caso 1: Primera instalación

```bash
# Paso 1: Setup completo
make setup

# Paso 2: Verificar
make status

# Paso 3: Tests rápidos
make test
```

**Tiempo total**: 3-4 minutos

---

### ✅ Caso 2: Desarrollo diario

```bash
# Inicio del día
make up          # Arrancar servicios
make status      # Verificar que todo está
make test        # Tests rápidos

# Durante el día
make logs        # Ver logs si algo falla

# Final del día
make down        # Parar servicios (mantiene datos)
```

---

### ✅ Caso 3: Cambios en código

```bash
# 1. Hacer cambios en backend/
# (editar archivos)

# 2. Reconstruir
make build

# 3. Reiniciar
make up

# 4. Verificar
make test
```

---

### ✅ Caso 4: Algo no funciona

```bash
# Opción 1: Reparación rápida
make fix

# Opción 2: Reparación manual paso a paso
make status           # Verificar estado
make logs             # Ver qué falla
make restart          # Reiniciar
make init             # Reinicializar datos
make test             # Probar
```

---

### ✅ Caso 5: Empezar desde cero

```bash
# ⚠️ ADVERTENCIA: Esto elimina TODOS los datos
make clean

# Después, setup completo
make setup
```

---

### ✅ Caso 6: Antes de hacer commit

```bash
# Verificación exhaustiva
make verify

# Si todo está OK
git add .
git commit -m "feat: Description"
git push
```

---

## ⚡ Troubleshooting

### Problema: "Connection refused"

```bash
# Paso 1: Verificar estado
make status

# Paso 2: Si están down
make up

# Paso 3: Esperar
sleep 30

# Paso 4: Probar
make test

# Si sigue fallando
make fix
```

---

### Problema: "User not found"

```bash
# Reinicializar datos
make init

# Probar
make test
```

---

### Problema: "Database error"

```bash
# Reparación automática
make fix

# Si sigue fallando, limpiar completamente
make clean
make setup
```

---

## 🚠 Operaciones Destructivas

### `make clean` - Destruye TODO

```bash
make clean
```

**Elimina**:
- Contenedores
- Volúmenes
- Base de datos completa
- Todos los datos

**NO recuperable**. Después: `make setup`

---

## 📝 Logs y Debugging

### Ver logs en vivo

```bash
make logs
```

**Busca**:
- Errores ("ERROR")
- Avisos ("WARNING")
- Setup ("Database initialized")

---

### Ver logs guardados

```bash
cat logs/autonomous_fix.log
cat logs/comprehensive_audit.log
```

---

## 📋 Cheat Sheet

```bash
# Setup
make setup              # Completo desde cero
make build              # Solo reconstruir
make up                 # Arrancar
make down               # Parar
make restart            # Reiniciar

# Verificación
make status             # Ver estado
make test               # Tests rápidos (1-2 min)
make verify             # Tests completos (3-5 min)

# Reparación
make fix                # Reparación automática
make logs               # Ver logs
make init               # Reinicializar datos

# Limpieza
make clean              # Limpiar TODO (⚠️)

# Ayuda
make help               # Listar todos los comandos
```

---

## 🔧 Requisitos

- Docker Desktop instalado y corriendo
- 2GB RAM disponible
- 5GB espacio en disco
- Terminal/shell accesible

---

**Para más información**: Ver [docs/INDEX.md](INDEX.md)
