#!/bin/bash

# Monitor de progreso del setup autónomo
# Verifica el log y muestra el estado actual

LOGFILE="autonomous_fix.log"

if [ ! -f "$LOGFILE" ]; then
    echo "❌ No se encuentra el log del setup autónomo"
    echo "Ejecuta primero: ./autonomous_fix.sh"
    exit 1
fi

echo "🔍 Monitoreando progreso del setup autónomo..."
echo ""

# Verificar en qué fase está
if grep -q "FASE 1" "$LOGFILE"; then
    echo "✅ FASE 1: Diagnóstico completado"
fi

if grep -q "FASE 2" "$LOGFILE"; then
    echo "✅ FASE 2: Limpieza completada"
fi

if grep -q "FASE 3" "$LOGFILE"; then
    if grep -q "Build completado exitosamente" "$LOGFILE"; then
        echo "✅ FASE 3: Build completado"
    else
        echo "⏳ FASE 3: Build en progreso..."
    fi
fi

if grep -q "FASE 4" "$LOGFILE"; then
    if grep -q "PostgreSQL listo" "$LOGFILE"; then
        echo "✅ FASE 4: Servicios arrancados"
    else
        echo "⏳ FASE 4: Arrancando servicios..."
    fi
fi

if grep -q "FASE 5" "$LOGFILE"; then
    if grep -q "Backend respondiendo" "$LOGFILE"; then
        echo "✅ FASE 5: Backend listo"
    else
        echo "⏳ FASE 5: Esperando backend..."
    fi
fi

if grep -q "FASE 6" "$LOGFILE"; then
    if grep -q "Datos inicializados correctamente" "$LOGFILE"; then
        echo "✅ FASE 6: Datos inicializados"
    else
        echo "⏳ FASE 6: Inicializando datos..."
    fi
fi

if grep -q "FASE 7" "$LOGFILE"; then
    echo "✅ FASE 7: Tests en ejecución"
fi

if grep -q "SETUP COMPLETADO EXITOSAMENTE" "$LOGFILE"; then
    echo ""
    echo "✅✅✅ SETUP COMPLETADO EXITOSAMENTE ✅✅✅"
    echo ""
    exit 0
fi

if grep -q "SETUP COMPLETADO CON ERRORES" "$LOGFILE"; then
    echo ""
    echo "❌ Setup completó con errores"
    echo ""
    echo "Últimas líneas del log:"
    tail -20 "$LOGFILE"
    exit 1
fi

if grep -q "ERROR" "$LOGFILE"; then
    echo ""
    echo "⚠️  Se detectaron errores:"
    grep "ERROR" "$LOGFILE" | tail -5
fi

echo ""
echo "Setup aún en progreso. Últimas 10 líneas:"
tail -10 "$LOGFILE"
