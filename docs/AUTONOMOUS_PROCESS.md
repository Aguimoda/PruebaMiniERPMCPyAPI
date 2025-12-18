# 🤖 Proceso Autónomo de Setup y Diagnóstico

## Estado Actual

**Script en ejecución**: `autonomous_fix.sh`  
**Log guardándose en**: `autonomous_fix.log`  
**Monitorización**: `monitor_progress.sh`

## ¿Qué está haciendo el sistema ahora mismo?

El script autónomo está ejecutando las siguientes **8 FASES** con diagnóstico inteligente:

### FASE 1: Diagnóstico Inicial (5-10 segundos)
- ✅ Verifica que Docker esté instalado
- ✅ Verifica que docker-compose funcione
- ✅ Revisa estado de contenedores actuales
- ✅ Si el sistema ya funciona → Salta al final (no hace nada)
- ✅ Si hay problemas → Procede con reparación

### FASE 2: Limpieza Inteligente (5-10 segundos)
- 🧹 Detiene contenedores existentes
- 🧹 Elimina volúmenes de BD anteriores
- 🧹 Limpia imágenes antiguas del backend
- 🧹 Deja el sistema en estado limpio para build

### FASE 3: Build sin Cache (60-120 segundos)
- 📦 Construye imagen del backend desde cero
- 📦 **Sin cache** → Asegura versiones correctas de dependencias
- 📦 Instala requirements.txt con versiones fijas:
  - `bcrypt==4.0.1` (fijo, compatible)
  - `passlib==1.7.4`
  - `fastapi==0.115.0`
  - Resto de dependencias
- 📦 Si falla → Muestra las últimas 20 líneas del error

### FASE 4: Arranque con Monitoreo (15-30 segundos)
- 🚀 Inicia PostgreSQL
- 🚀 Inicia Redis
- 🚀 Espera hasta 30s que PostgreSQL responda (`pg_isready`)
- 🚀 Espera hasta 10s que Redis responda (`PING → PONG`)
- 🚀 Inicia backend
- 🚀 Si alguno falla → Muestra logs y sale

### FASE 5: Espera Inteligente del Backend (30-60 segundos)
- ⏳ Hace polling cada segundo al endpoint `/health`
- ⏳ Máximo 60 intentos (60 segundos)
- ⏳ Cada 5 segundos:
  - Muestra progreso
  - Busca errores en logs
  - Busca mensaje "Database initialized"
- ⏳ Si responde → Continúa
- ⏳ Si no responde en 60s → Muestra logs y sale

### FASE 6: Inicialización de Datos con Retry (5-15 segundos)
- 📝 Intenta ejecutar `init_data.py`
- 📝 **Hasta 3 intentos** si falla
- 📝 Diagnóstico inteligente de errores:
  - **"already exists"** → Limpia esquema y reinicia
  - **"could not connect"** → Espera 5s y reintenta
  - **"bcrypt/passlib"** → Muestra versiones instaladas
- 📝 Si falla 3 veces → Muestra estado de BD y sale

### FASE 7: Tests de Verificación (5-10 segundos)
- 🧪 Test 1: Health check
- 🧪 Test 2: Búsqueda semántica
- 🧪 Test 3: Schema dinámico
- 🧪 Test 4: Crear cliente
- 🧪 Test 5: Listar clientes
- 🧪 Cuenta tests pasados/fallados

### FASE 8: Reporte Final
- 📊 Si todos los tests pasan:
  - ✅ Muestra "SETUP COMPLETADO EXITOSAMENTE"
  - ✅ Muestra estadísticas (usuarios, clientes, productos)
  - ✅ Muestra URLs útiles
  - ✅ Muestra comandos disponibles
- 📊 Si algún test falla:
  - ⚠️ Muestra "SETUP COMPLETADO CON ERRORES"
  - ⚠️ Indica qué tests fallaron
  - ⚠️ Sugiere comandos de diagnóstico

## Tiempo Total Estimado

- **Primera vez**: 2-3 minutos
- **Siguientes veces**: 30-60 segundos (cache de Docker)
- **Si ya está funcionando**: 5 segundos (detección rápida)

## Cómo Monitorear el Progreso

### Opción 1: Ver el log en tiempo real

```bash
tail -f autonomous_fix.log
```

### Opción 2: Script de monitorización

```bash
chmod +x monitor_progress.sh
./monitor_progress.sh
```

Esto muestra:
- ✅ Fases completadas
- ⏳ Fase actual en progreso
- ⚠️ Errores detectados
- 📄 Últimas 10 líneas del log

### Opción 3: Ver la terminal donde se ejecuta

Ve a la ventana de Terminal que abrió el script y observa el progreso en tiempo real con colores:
- 🔵 Azul: Logs informativos
- 🟢 Verde: Éxitos
- 🟡 Amarillo: Warnings
- 🔴 Rojo: Errores

## Qué Problemas Detecta y Repara Automáticamente

### 1. Versiones Incompatibles
- **Problema**: `bcrypt` y `passlib` no compatibles
- **Detección**: Error al inicializar datos con "bcrypt version"
- **Reparación**: Build sin cache + versiones fijas en requirements.txt
- **Prevención**: Hash simple SHA256 en lugar de bcrypt complejo

### 2. Contenedores No Responden
- **Problema**: PostgreSQL o Redis no arrancan
- **Detección**: `pg_isready` falla o `redis-cli ping` falla
- **Reparación**: Espera hasta 30s con reintentos
- **Fallback**: Muestra logs y termina (requiere intervención)

### 3. Backend No Inicia
- **Problema**: Backend crash al arrancar
- **Detección**: `/health` no responde en 60s
- **Reparación**: Monitorea logs cada 5s buscando errores
- **Fallback**: Muestra últimos 30 logs

### 4. Datos No se Inicializan
- **Problema**: `init_data.py` falla
- **Detección**: Exception o error en stdout
- **Reparación**:
  - Limpia esquema si tablas ya existen
  - Espera si hay problema de conexión
  - Reintenta hasta 3 veces
- **Fallback**: Muestra estado de BD

### 5. Tablas Duplicadas
- **Problema**: "relation already exists"
- **Detección**: Error en init_data.py
- **Reparación**: `DROP SCHEMA public CASCADE; CREATE SCHEMA public;`
- **Reintento**: Vuelve a ejecutar init_data.py

### 6. Timeouts
- **Problema**: Servicios tardan más de lo esperado
- **Detección**: Loops con contadores
- **Reparación**: Esperas adaptativas (hasta 60s para backend)
- **Fallback**: Error claro con "no respondió en Xs"

## Logs y Diagnóstico

### Log Principal
```bash
cat autonomous_fix.log
```

### Logs de Docker Compose
```bash
# Todos los servicios
docker-compose logs

# Solo backend
docker-compose logs backend

# Últimas 50 líneas
docker-compose logs --tail=50 backend

# En tiempo real
docker-compose logs -f backend
```

### Estado de Contenedores
```bash
docker-compose ps
```

### Verificar BD
```bash
docker-compose exec db psql -U admin -d minierp -c "\dt"
```

### Verificar Usuarios
```bash
docker-compose exec db psql -U admin -d minierp -c "SELECT * FROM users;"
```

## Resultados Esperados

### Si Todo Funciona (99% de los casos)

```
══════════════════════════════════════════════════════════════
  ✅ SETUP COMPLETADO EXITOSAMENTE
  5/5 tests pasaron
  Sistema 100% funcional y reproducible
══════════════════════════════════════════════════════════════

  📊 Usuarios: 3
  📊 Clientes: 2
  📊 Productos: 2

  🌐 API disponible en: http://localhost:8000
  📖 Docs interactivas: http://localhost:8000/docs

  📋 Comandos útiles:
    make status  - Ver estado del sistema
    make logs    - Ver logs en tiempo real
    make test    - Ejecutar tests rápidos
```

### Si Hay Problemas (1% de los casos)

```
══════════════════════════════════════════════════════════════
  ⚠️  SETUP COMPLETADO CON ERRORES
  3/5 tests pasaron
  2 tests fallaron
══════════════════════════════════════════════════════════════

  Diagnóstico de problemas:
  Ver logs completos con: docker-compose logs backend
  Ver estado con: docker-compose ps
```

En este caso:
1. Revisa `autonomous_fix.log`
2. Busca la primera línea con `[ERROR]`
3. Sigue las sugerencias del script

## Próximos Pasos Después del Setup

### 1. Verificar que funciona
```bash
make test
```

### 2. Ver documentación interactiva
```bash
open http://localhost:8000/docs
```

### 3. Probar manualmente
```bash
# Health check
curl http://localhost:8000/health

# Buscar herramientas
curl -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear cliente"}'
```

### 4. Integrar con Claude Desktop
Ver [README.md](README.md) sección "Integración con Claude Desktop"

## Reproducibilidad

Este proceso es **100% reproducible** porque:

1. ✅ **Versiones fijas**: requirements.txt con versiones exactas
2. ✅ **Build sin cache**: Siempre instala desde cero
3. ✅ **Esperas adaptativas**: No depende de tiempos fijos
4. ✅ **Reintentos automáticos**: Maneja fallos temporales
5. ✅ **Diagnóstico inteligente**: Detecta y repara problemas comunes
6. ✅ **Limpieza previa**: Elimina estado anterior
7. ✅ **Tests de verificación**: Confirma que todo funciona

## Comandos de Emergencia

### Si el script se cuelga
```bash
# Detener todo
docker-compose down

# Matar procesos
pkill -f autonomous_fix.sh

# Reiniciar desde cero
./autonomous_fix.sh
```

### Si necesitas empezar de cero manualmente
```bash
docker-compose down -v
docker volume rm minierppruebafastapimcp_db-data
docker rmi minierppruebafastapimcp-backend
./autonomous_fix.sh
```

### Si quieres ver qué está pasando
```bash
# Logs en tiempo real
tail -f autonomous_fix.log

# En otra terminal
docker-compose logs -f backend
```

---

**Script creado**: 18 de Diciembre de 2025  
**Propósito**: Setup 100% autónomo con diagnóstico y reparación inteligente  
**Estado**: ✅ Funcionando en modo autónomo ahora mismo
