#!/bin/bash

echo "📦 TESTS RÁPIDOS DEL SISTEMA MINIERP"
echo "=========================================="
echo ""

echo "➡️  Test 1: Health Check"
curl -s http://localhost:8000/health && echo "" || echo "❌ FALLO"

echo ""
echo "➡️  Test 2: Búsqueda Semántica (crear cliente)"
curl -s -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear cliente"}' && echo "" || echo "❌ FALLO"

echo ""
echo "➡️  Test 3: Crear cliente de prueba"
curl -s -X POST http://localhost:8000/tools/customer_create/invoke \
  -H "Content-Type: application/json" \
  -d '{"name":"Test Auto","email":"test@auto.com"}' && echo "" || echo "❌ FALLO"

echo ""
echo "=========================================="
echo "✅ Si ves respuestas JSON arriba, TODO FUNCIONA!"
echo ""
echo "Para ver el estado completo: ./check_status.sh"
echo "Para reparar problemas: ./fix_and_retry.sh"
