#!/bin/bash

# Script de diagnóstico y reparación autónoma
# Detecta problemas y los soluciona sin intervención manual

set +e  # No salir en errores, los manejamos

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log() {
    echo -e "${BLUE}[$(date +'%H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  🤖 MODO AUTÓNOMO - DIAGNÓSTICO Y REPARACIÓN AUTOMÁTICA"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# FASE 1: DIAGNÓSTICO INICIAL
log "FASE 1: Diagnóstico del estado actual..."

log "Verificando Docker..."
if ! docker --version > /dev/null 2>&1; then
    error "Docker no está instalado o no está en PATH"
    exit 1
fi
success "Docker instalado: $(docker --version | cut -d' ' -f3)"

log "Verificando docker-compose..."
if ! docker-compose --version > /dev/null 2>&1; then
    error "docker-compose no está instalado"
    exit 1
fi
success "docker-compose instalado"

log "Verificando estado de contenedores..."
RUNNING=$(docker-compose ps --services --filter "status=running" 2>/dev/null | wc -l | tr -d ' ')
log "Contenedores corriendo: $RUNNING/3"

if [ "$RUNNING" -eq 3 ]; then
    log "Verificando salud del backend..."
    if curl -s http://localhost:8000/health | grep -q "OK"; then
        success "Backend está respondiendo correctamente"
        
        log "Verificando datos inicializados..."
        USER_CHECK=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM users;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ' || echo "0")
        
        if [ "$USER_CHECK" -gt 0 ] 2>/dev/null; then
            success "Sistema completamente funcional con $USER_CHECK usuarios"
            
            echo ""
            echo "═══════════════════════════════════════════════════════════════"
            echo "  ✅ SISTEMA YA ESTÁ FUNCIONANDO - NO SE REQUIERE REPARACIÓN"
            echo "═══════════════════════════════════════════════════════════════"
            echo ""
            
            log "Ejecutando tests de verificación..."
            chmod +x QUICK_TEST.sh 2>/dev/null
            ./QUICK_TEST.sh
            
            exit 0
        else
            warning "Backend funciona pero faltan datos. Procederemos a inicializar."
        fi
    else
        warning "Backend no responde correctamente. Procederemos a reparar."
    fi
else
    warning "Solo $RUNNING/3 contenedores corriendo. Procederemos a setup completo."
fi

echo ""
log "DIAGNÓSTICO: Se requiere setup/reparación completa"
echo ""

# FASE 2: LIMPIEZA INTELIGENTE
log "FASE 2: Limpieza de instalación anterior..."

log "Deteniendo contenedores..."
docker-compose down -v 2>&1 | grep -v "Warning" || true
success "Contenedores detenidos"

log "Limpiando volúmenes..."
docker volume rm minierppruebafastapimcp_db-data 2>/dev/null || true
success "Volúmenes limpiados"

log "Limpiando imágenes antiguas del backend..."
docker rmi minierppruebafastapimcp-backend 2>/dev/null || true
success "Imágenes limpiadas"

echo ""

# FASE 3: BUILD CON DIAGNÓSTICO
log "FASE 3: Construyendo imagen del backend (esto puede tardar 1-2 min)..."

BUILD_OUTPUT=$(mktemp)
if docker-compose build --no-cache backend > "$BUILD_OUTPUT" 2>&1; then
    success "Build completado exitosamente"
else
    error "Build falló. Últimas líneas del error:"
    tail -20 "$BUILD_OUTPUT"
    rm "$BUILD_OUTPUT"
    exit 1
fi
rm "$BUILD_OUTPUT"

echo ""

# FASE 4: ARRANQUE CON MONITOREO
log "FASE 4: Arrancando servicios..."

log "Iniciando PostgreSQL y Redis..."
if docker-compose up -d db redis 2>&1; then
    success "DB y Redis iniciados"
else
    error "Fallo al iniciar DB/Redis"
    docker-compose logs db redis
    exit 1
fi

log "Esperando a que PostgreSQL esté listo..."
for i in {1..30}; do
    if docker-compose exec -T db pg_isready -U admin > /dev/null 2>&1; then
        success "PostgreSQL listo después de $i segundos"
        break
    fi
    [ $i -eq 30 ] && error "PostgreSQL no respondió en 30 segundos" && exit 1
    sleep 1
    echo -n "."
done
echo ""

log "Esperando a que Redis esté listo..."
for i in {1..10}; do
    if docker-compose exec -T redis redis-cli ping 2>&1 | grep -q PONG; then
        success "Redis listo después de $i segundos"
        break
    fi
    [ $i -eq 10 ] && error "Redis no respondió en 10 segundos" && exit 1
    sleep 1
done

log "Iniciando backend..."
if docker-compose up -d backend 2>&1; then
    success "Backend iniciado"
else
    error "Fallo al iniciar backend"
    docker-compose logs backend
    exit 1
fi

echo ""

# FASE 5: ESPERA INTELIGENTE DEL BACKEND
log "FASE 5: Esperando a que backend esté completamente listo..."
log "(El backend debe crear tablas y generar embeddings)"

BACKEND_READY=false
for i in {1..60}; do
    # Verificar si el health endpoint responde
    if curl -s http://localhost:8000/health 2>/dev/null | grep -q "OK"; then
        success "Backend respondiendo después de $i segundos"
        BACKEND_READY=true
        break
    fi
    
    # Mostrar progreso cada 5 segundos
    if [ $((i % 5)) -eq 0 ]; then
        log "Esperando... ($i/60s) - Verificando logs..."
        
        # Buscar mensajes de error en logs
        LAST_ERROR=$(docker-compose logs --tail=5 backend 2>&1 | grep -i "error\|exception\|failed" | tail -1)
        if [ -n "$LAST_ERROR" ]; then
            warning "Detectado en logs: $LAST_ERROR"
        fi
        
        # Buscar mensaje de éxito
        if docker-compose logs backend 2>&1 | grep -q "Database initialized"; then
            log "Backend está inicializando correctamente..."
        fi
    fi
    
    sleep 1
done

if [ "$BACKEND_READY" = false ]; then
    error "Backend no respondió en 60 segundos"
    log "Últimos 30 logs del backend:"
    docker-compose logs --tail=30 backend
    exit 1
fi

echo ""

# FASE 6: INICIALIZACIÓN DE DATOS CON RETRY
log "FASE 6: Inicializando datos demo..."

INIT_SUCCESS=false
for attempt in {1..3}; do
    log "Intento $attempt de inicialización..."
    
    INIT_OUTPUT=$(mktemp)
    if docker-compose exec -T backend python init_data.py > "$INIT_OUTPUT" 2>&1; then
        success "Datos inicializados correctamente"
        cat "$INIT_OUTPUT"
        rm "$INIT_OUTPUT"
        INIT_SUCCESS=true
        break
    else
        warning "Intento $attempt falló"
        
        # Diagnosticar el error
        ERROR_MSG=$(cat "$INIT_OUTPUT")
        echo "$ERROR_MSG"
        
        if echo "$ERROR_MSG" | grep -q "already exists"; then
            warning "Las tablas ya existen. Intentando limpiar..."
            docker-compose exec -T db psql -U admin -d minierp -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;" 2>/dev/null || true
        elif echo "$ERROR_MSG" | grep -q "could not connect"; then
            warning "Problema de conexión. Esperando 5 segundos..."
            sleep 5
        elif echo "$ERROR_MSG" | grep -q "bcrypt\|passlib"; then
            error "Problema con bcrypt/passlib. Verificando requirements.txt..."
            docker-compose exec -T backend pip list | grep -E "bcrypt|passlib"
        fi
        
        rm "$INIT_OUTPUT"
        
        if [ $attempt -lt 3 ]; then
            log "Reintentando en 3 segundos..."
            sleep 3
        fi
    fi
done

if [ "$INIT_SUCCESS" = false ]; then
    error "No se pudieron inicializar los datos después de 3 intentos"
    log "Verificando estado de la base de datos..."
    docker-compose exec -T db psql -U admin -d minierp -c "\\dt" 2>&1
    exit 1
fi

echo ""

# FASE 7: TESTS DE VERIFICACIÓN
log "FASE 7: Ejecutando tests de verificación..."

TESTS_PASSED=0
TESTS_FAILED=0

run_test() {
    local test_name="$1"
    local test_cmd="$2"
    
    log "Test: $test_name"
    if eval "$test_cmd" > /dev/null 2>&1; then
        success "✅ $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        error "❌ $test_name"
        TESTS_FAILED=$((TESTS_FAILED + 1))
    fi
}

echo ""
run_test "Health check" "curl -s http://localhost:8000/health | grep -q OK"
run_test "Búsqueda semántica" "curl -s -X POST http://localhost:8000/tools/find -H 'Content-Type: application/json' -d '{\"query\":\"crear cliente\"}' | grep -q customer_create"
run_test "Schema dinámico" "curl -s http://localhost:8000/tools/customer_create/schema | grep -q properties"
run_test "Crear cliente" "curl -s -X POST http://localhost:8000/tools/customer_create/invoke -H 'Content-Type: application/json' -d '{\"name\":\"AutoTest\",\"email\":\"auto@test.com\",\"phone\":\"+34600000000\"}' | grep -q success"
run_test "Listar clientes" "curl -s -X POST http://localhost:8000/tools/customer_search/invoke -H 'Content-Type: application/json' -d '{}' | grep -q success"

echo ""

# FASE 8: REPORTE FINAL
if [ $TESTS_FAILED -eq 0 ]; then
    echo "═══════════════════════════════════════════════════════════════"
    echo "  ✅ SETUP COMPLETADO EXITOSAMENTE"
    echo "  $TESTS_PASSED/$((TESTS_PASSED + TESTS_FAILED)) tests pasaron"
    echo "  Sistema 100% funcional y reproducible"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    
    log "Información del sistema:"
    USER_COUNT=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM users;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ')
    CUSTOMER_COUNT=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM customers;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ')
    PRODUCT_COUNT=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM products;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ')
    
    echo "  📊 Usuarios: $USER_COUNT"
    echo "  📊 Clientes: $CUSTOMER_COUNT"
    echo "  📊 Productos: $PRODUCT_COUNT"
    echo ""
    echo "  🌐 API disponible en: http://localhost:8000"
    echo "  📖 Docs interactivas: http://localhost:8000/docs"
    echo ""
    echo "  📋 Comandos útiles:"
    echo "    make status  - Ver estado del sistema"
    echo "    make logs    - Ver logs en tiempo real"
    echo "    make test    - Ejecutar tests rápidos"
    echo ""
    
    exit 0
else
    echo "═══════════════════════════════════════════════════════════════"
    echo "  ⚠️  SETUP COMPLETADO CON ERRORES"
    echo "  $TESTS_PASSED/$((TESTS_PASSED + TESTS_FAILED)) tests pasaron"
    echo "  $TESTS_FAILED tests fallaron"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    
    log "Diagnóstico de problemas:"
    log "Ver logs completos con: docker-compose logs backend"
    log "Ver estado con: docker-compose ps"
    
    exit 1
fi
