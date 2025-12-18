#!/bin/bash

echo "=== ESTADO DEL SISTEMA MINIERP ==="
echo ""

echo "1. Contenedores Docker:"
docker-compose ps

echo ""
echo "2. Últimos logs del backend:"
docker-compose logs --tail=10 backend 2>&1 | grep -E '(ERROR|INFO|Started|Database|embeddings|Uvicorn)'

echo ""
echo "3. Verificando conectividad:"
echo -n "  - PostgreSQL: "
if docker-compose exec -T db pg_isready -U admin > /dev/null 2>&1; then
    echo "✅ OK"
else
    echo "❌ FALLO"
fi

echo -n "  - Redis: "
if docker-compose exec -T redis redis-cli ping > /dev/null 2>&1; then
    echo "✅ OK"
else
    echo "❌ FALLO"
fi

echo -n "  - Backend API: "
if curl -s http://localhost:8000/health > /dev/null 2>&1; then
    echo "✅ OK"
else
    echo "❌ FALLO (puede estar arrancando todavía)"
fi

echo ""
echo "4. Tablas en la base de datos:"
docker-compose exec -T db psql -U admin -d minierp -c "\\dt" 2>/dev/null | grep -E '(users|groups|customers|products|orders)' || echo "  ⚠️  Tablas no encontradas"

echo ""
echo "=== FIN DEL REPORTE ==="
