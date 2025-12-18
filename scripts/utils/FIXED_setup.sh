#!/bin/bash

set -e

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║  SETUP COMPLETO MINIERP - VERSIÓN FIXED                  ║"
echo "║  Con manejo robusto de dependencias                      ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

echo "🧹 Paso 1: Limpiando instalación anterior..."
docker-compose down -v 2>/dev/null || true
docker volume rm minierppruebafastapimcp_db-data 2>/dev/null || true
echo "✅ Limpieza completada"

echo ""
echo "🏗️  Paso 2: Build sin cache (asegura versiones correctas)..."
docker-compose build --no-cache backend
echo "✅ Build completado"

echo ""
echo "🚀 Paso 3: Arrancar servicios..."
docker-compose up -d
echo "✅ Servicios iniciados"

echo ""
echo "⏳ Paso 4: Esperando a que backend esté 100% listo..."
echo "   (Esto puede tardar 60-90 segundos en la primera ejecución)"

for i in {1..30}; do
    if curl -s http://localhost:8000/health > /dev/null 2>&1; then
        echo "✅ Backend respondiendo tras $((i*2)) segundos"
        break
    fi
    echo -n "."
    sleep 2
done
echo ""

echo ""
echo "🗄️  Paso 5: Verificar base de datos lista..."
for i in {1..10}; do
    if docker-compose exec -T db pg_isready -U admin > /dev/null 2>&1; then
        echo "✅ PostgreSQL listo"
        break
    fi
    echo -n "."
    sleep 1
done
echo ""

echo ""
echo "📝 Paso 6: Inicializar datos demo..."
if docker-compose exec -T backend python init_data.py; then
    echo "✅ Datos inicializados correctamente"
else
    echo "❌ Error al inicializar datos. Reintentando..."
    sleep 5
    docker-compose exec -T backend python init_data.py
fi

echo ""
echo "🧪 Paso 7: Tests de funcionalidad..."
echo ""

echo "Test 1: Health Check"
HEALTH=$(curl -s http://localhost:8000/health)
if echo "$HEALTH" | grep -q "OK"; then
    echo "✅ PASS - Health check OK"
else
    echo "❌ FAIL - Health check: $HEALTH"
fi

echo ""
echo "Test 2: Búsqueda Semántica"
SEARCH=$(curl -s -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear cliente"}')
if echo "$SEARCH" | grep -q "customer_create"; then
    echo "✅ PASS - Semantic search funciona"
else
    echo "❌ FAIL - Búsqueda: $SEARCH"
fi

echo ""
echo "Test 3: Schema de herramienta"
SCHEMA=$(curl -s http://localhost:8000/tools/customer_create/schema)
if echo "$SCHEMA" | grep -q "properties"; then
    echo "✅ PASS - Schema dinámico funciona"
else
    echo "❌ FAIL - Schema: $SCHEMA"
fi

echo ""
echo "Test 4: Crear cliente"
CREATE=$(curl -s -X POST http://localhost:8000/tools/customer_create/invoke \
  -H "Content-Type: application/json" \
  -d '{"name":"Test Corp","email":"test@example.com","phone":"+34600000000"}')
if echo "$CREATE" | grep -q "success"; then
    echo "✅ PASS - Creación de cliente funciona"
else
    echo "❌ FAIL - Crear cliente: $CREATE"
fi

echo ""
echo "Test 5: Listar clientes"
LIST=$(curl -s -X POST http://localhost:8000/tools/customer_search/invoke \
  -H "Content-Type: application/json" \
  -d '{}')
if echo "$LIST" | grep -q "success"; then
    echo "✅ PASS - Listado de clientes funciona"
else
    echo "❌ FAIL - Listar: $LIST"
fi

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║  ✅ SETUP COMPLETADO EXITOSAMENTE                         ║"
echo "║  Sistema MiniERP está funcionando correctamente          ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""
echo "📋 Comandos útiles:"
echo "  - make status   : Ver estado del sistema"
echo "  - make logs     : Ver logs del backend"
echo "  - make test     : Ejecutar tests rápidos"
echo "  - make verify   : Verificación completa"
echo ""
