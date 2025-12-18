#!/bin/bash

set -e

echo "🔧 Script de reparación automática"
echo ""

# Función para verificar si el backend responde
check_backend() {
    curl -s http://localhost:8000/health > /dev/null 2>&1
    return $?
}

# Función para verificar si las tablas existen
check_tables() {
    docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='public' AND table_name='users';" 2>/dev/null | grep -q "1"
    return $?
}

echo "Paso 1: Verificando backend..."
if check_backend; then
    echo "✅ Backend responde"
else
    echo "⚠️  Backend no responde, reiniciando..."
    docker-compose restart backend
    echo "Esperando 30 segundos..."
    sleep 30
fi

echo ""
echo "Paso 2: Verificando tablas..."
if check_tables; then
    echo "✅ Tablas existen"
else
    echo "⚠️  Tablas no encontradas, creándolas..."
    docker-compose exec -T backend python -c "
from models import Base
from sqlalchemy import create_engine
import os
DATABASE_URL = os.getenv('DATABASE_URL')
engine = create_engine(DATABASE_URL)
Base.metadata.create_all(bind=engine)
print('Tablas creadas')
" || {
        echo "❌ Error al crear tablas"
        echo "Intentando desde dentro del contenedor backend..."
        docker-compose exec backend bash -c "cd /app && python -c 'from models import Base; from sqlalchemy import create_engine; import os; engine = create_engine(os.getenv(\"DATABASE_URL\")); Base.metadata.create_all(bind=engine); print(\"OK\")'"
    }
fi

echo ""
echo "Paso 3: Verificando datos demo..."
USER_COUNT=$(docker-compose exec -T db psql -U admin -d minierp -c "SELECT COUNT(*) FROM users;" 2>/dev/null | grep -E "^[[:space:]]*[0-9]+" | tr -d ' ' || echo "0")
if [ "$USER_COUNT" -gt "0" ] 2>/dev/null; then
    echo "✅ Datos demo ya inicializados ($USER_COUNT usuarios)"
else
    echo "⚠️  Inicializando datos demo..."
    docker-compose exec -T backend python init_data.py
fi

echo ""
echo "Paso 4: Prueba final..."
if check_backend; then
    echo "✅ Sistema operativo"
    echo ""
    echo "Prueba rápida:"
    curl -s http://localhost:8000/health
    echo ""
else
    echo "❌ Sistema no responde, ver logs:"
    docker-compose logs --tail=20 backend
fi

echo ""
echo "🎉 Reparación completada"
