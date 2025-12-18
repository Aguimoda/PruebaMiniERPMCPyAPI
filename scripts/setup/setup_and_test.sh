#!/bin/bash

echo "🔍 Esperando a que los servicios arranquen..."
sleep 45

echo "📋 Verificando estado de contenedores..."
docker-compose ps

echo ""
echo "🔍 Verificando logs del backend..."
docker-compose logs --tail=20 backend

echo ""
echo "🗄️ Creando tablas en la base de datos..."
docker-compose exec -T backend python -c "
from models import Base
from sqlalchemy import create_engine
import os

DATABASE_URL = os.getenv('DATABASE_URL', 'postgresql://admin:admin@db:5432/minierp')
engine = create_engine(DATABASE_URL)
Base.metadata.create_all(bind=engine)
print('✅ Tablas creadas correctamente')
"

echo ""
echo "📝 Inicializando datos demo..."
docker-compose exec -T backend python init_data.py

echo ""
echo "✅ Sistema listo. Ejecutando pruebas..."
echo ""

echo "Test 1: Health Check"
curl -s http://localhost:8000/health | python3 -m json.tool

echo ""
echo ""
echo "Test 2: Búsqueda Semántica"
curl -s -X POST http://localhost:8000/tools/find \
  -H "Content-Type: application/json" \
  -d '{"query":"crear un nuevo cliente"}' | python3 -m json.tool

echo ""
echo ""
echo "Test 3: Schema de herramienta"
curl -s http://localhost:8000/tools/customer_create/schema | python3 -m json.tool

echo ""
echo ""
echo "Test 4: Crear cliente"
curl -s -X POST http://localhost:8000/tools/customer_create/invoke \
  -H "Content-Type: application/json" \
  -d '{"name":"Tech Solutions Inc","email":"contact@techsolutions.com","phone":"+34912345678"}' | python3 -m json.tool

echo ""
echo ""
echo "Test 5: Listar clientes"
curl -s -X POST http://localhost:8000/tools/customer_search/invoke \
  -H "Content-Type: application/json" \
  -d '{}' | python3 -m json.tool

echo ""
echo ""
echo "🎉 ¡Todos los tests completados!"
