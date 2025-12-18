#!/bin/bash

set -e

echo ""
echo "🪧 TEST DE REPRODUCIBILIDAD - Simulando instalación en otro ordenador"
echo ""
echo "Este script:"
echo "1. Elimina todo (simula nuevo ordenador)"
echo "2. Arranca el sistema desde cero"
echo "3. Verifica que funciona idéntico"
echo ""
read -p "Continuar? [s/N]: " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Ss]$ ]]; then
    exit 1
fi

echo ""
echo "🐳 PASO 1: Limpiar todo (simular nuevo ordenador)"
echo "================================================="

docker-compose down -v 2>/dev/null || true
docker volume rm minierppruebafastapimcp_db-data 2>/dev/null || true

echo "✅ Limpieza completada"

echo ""
echo "📦 PASO 2: Build desde cero"
echo "================================================="

make build

echo "✅ Build completado"

echo ""
echo "🚀 PASO 3: Arrancar servicios"
echo "================================================="

make up

echo "⏳ Esperando 45 segundos a que arranque..."
sleep 45

echo "✅ Servicios arrancados"

echo ""
echo "📝 PASO 4: Inicializar datos"
echo "================================================="

make init

echo "✅ Datos inicializados"

echo ""
echo "🧪 PASO 5: Ejecutar tests rápidos"
echo "================================================="

make test

echo "✅ Tests rápidos completados"

echo ""
echo "🔍 PASO 6: Verificación completa"
echo "================================================="

make verify

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║  ✅ TEST DE REPRODUCIBILIDAD EXITOSO                   ║"
echo "║  El sistema es 100% reproducible en otro ordenador    ║"
echo "║  Tiempo total: ~3-5 minutos                            ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""
