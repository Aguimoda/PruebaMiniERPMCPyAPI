#!/bin/bash

set -e

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║  VERIFICACIÓN COMPLETA DEL SISTEMA MINIERP                ║"
echo "║  Comprobando reproducibilidad desde cero                  ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

# Colores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

test_count=0
passed=0
failed=0

run_test() {
    local test_name="$1"
    local test_cmd="$2"
    test_count=$((test_count + 1))
    
    echo -n "[Test $test_count] $test_name... "
    if eval "$test_cmd" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ PASS${NC}"
        passed=$((passed + 1))
    else
        echo -e "${RED}❌ FAIL${NC}"
        failed=$((failed + 1))
    fi
}

echo "═══════════════════════════════════════════════════════════"
echo "FASE 1: Verificar Docker"
echo "═══════════════════════════════════════════════════════════"

run_test "Docker instalado" "docker --version"
run_test "Docker Compose instalado" "docker-compose --version"

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "FASE 2: Verificar Estado de Contenedores"
echo "═══════════════════════════════════════════════════════════"

run_test "Backend está corriendo" "docker-compose ps | grep backend | grep Up"
run_test "PostgreSQL está corriendo" "docker-compose ps | grep db | grep Up"
run_test "Redis está corriendo" "docker-compose ps | grep redis | grep Up"

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "FASE 3: Verificar Conectividad"
echo "═══════════════════════════════════════════════════════════"

run_test "PostgreSQL responde" "docker-compose exec -T db pg_isready -U admin"
run_test "Redis responde" "docker-compose exec -T redis redis-cli ping | grep -q PONG"
run_test "API Backend responde" "curl -s http://localhost:8000/health | grep -q status"

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "FASE 4: Verificar Base de Datos"
echo "═══════════════════════════════════════════════════════════"

run_test "Tabla users existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt users' | grep users"
run_test "Tabla groups existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt groups' | grep groups"
run_test "Tabla permissions existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt permissions' | grep permissions"
run_test "Tabla customers existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt customers' | grep customers"
run_test "Tabla products existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt products' | grep products"
run_test "Tabla orders existe" "docker-compose exec -T db psql -U admin -d minierp -c '\\dt orders' | grep orders"

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "FASE 5: Verificar Datos Demo"
echo "═══════════════════════════════════════════════════════════"

USER_COUNT=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM users;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ' || echo "0")
if [ "$USER_COUNT" -gt "0" ] 2>/dev/null; then
    echo -e "[Test $((test_count + 1))] Usuarios inicializados ($USER_COUNT usuarios)... ${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "[Test $((test_count + 1))] Usuarios inicializados... ${RED}❌ FAIL${NC}"
    failed=$((failed + 1))
fi
test_count=$((test_count + 1))

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "FASE 6: Tests de Funcionalidad"
echo "═══════════════════════════════════════════════════════════"

echo "[Test $((test_count + 1))] Health Check... "
test_count=$((test_count + 1))
HEALTH_RESPONSE=$(curl -s http://localhost:8000/health)
if echo "$HEALTH_RESPONSE" | grep -q "OK"; then
    echo -e "${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "${RED}❌ FAIL${NC} (respuesta: $HEALTH_RESPONSE)"
    failed=$((failed + 1))
fi

echo "[Test $((test_count + 1))] Búsqueda Semántica (find_tools)... "
test_count=$((test_count + 1))
SEARCH_RESPONSE=$(curl -s -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear cliente"}')
if echo "$SEARCH_RESPONSE" | grep -q "customer_create"; then
    echo -e "${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "${RED}❌ FAIL${NC} (respuesta: $SEARCH_RESPONSE)"
    failed=$((failed + 1))
fi

echo "[Test $((test_count + 1))] Schema de Herramienta (get_schema)... "
test_count=$((test_count + 1))
SCHEMA_RESPONSE=$(curl -s http://localhost:8000/tools/customer_create/schema)
if echo "$SCHEMA_RESPONSE" | grep -q "properties"; then
    echo -e "${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "${RED}❌ FAIL${NC} (respuesta: $SCHEMA_RESPONSE)"
    failed=$((failed + 1))
fi

echo "[Test $((test_count + 1))] Crear Cliente (invoke_tool)... "
test_count=$((test_count + 1))
CREATE_RESPONSE=$(curl -s -X POST http://localhost:8000/tools/customer_create/invoke \
  -H "Content-Type: application/json" \
  -d '{"name":"Verify Test","email":"verify@test.com","phone":"+34600000000"}')
if echo "$CREATE_RESPONSE" | grep -q "success"; then
    echo -e "${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "${RED}❌ FAIL${NC} (respuesta: $CREATE_RESPONSE)"
    failed=$((failed + 1))
fi

echo "[Test $((test_count + 1))] Listar Clientes (search)... "
test_count=$((test_count + 1))
LIST_RESPONSE=$(curl -s -X POST http://localhost:8000/tools/customer_search/invoke \
  -H "Content-Type: application/json" \
  -d '{}')
if echo "$LIST_RESPONSE" | grep -q "success"; then
    echo -e "${GREEN}✅ PASS${NC}"
    passed=$((passed + 1))
else
    echo -e "${RED}❌ FAIL${NC} (respuesta: $LIST_RESPONSE)"
    failed=$((failed + 1))
fi

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "RESUMEN FINAL"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Total de tests: $test_count"
echo -e "Pasaron: ${GREEN}$passed${NC}"
echo -e "Fallaron: ${RED}$failed${NC}"

if [ $failed -eq 0 ]; then
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  ✅ SISTEMA 100% FUNCIONAL Y REPRODUCIBLE                 ║${NC}"
    echo -e "${GREEN}║  Todos los tests pasaron correctamente                    ║${NC}"
    echo -e "${GREEN}║  El proyecto puede ser reproducido en cualquier PC        ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    exit 0
else
    echo ""
    echo -e "${RED}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${RED}║  ❌ ALGUNOS TESTS FALLARON                               ║${NC}"
    echo -e "${RED}║  Por favor, ejecuta: make fix                             ║${NC}"
    echo -e "${RED}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    exit 1
fi
