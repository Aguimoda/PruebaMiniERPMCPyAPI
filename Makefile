.PHONY: help build up down restart logs clean test init status fix verify setup

help:
	@echo "MiniERP - Comandos disponibles:"
	@echo ""
	@echo "  make build     - Construir imágenes Docker"
	@echo "  make up        - Arrancar servicios"
	@echo "  make down      - Detener servicios"
	@echo "  make restart   - Reiniciar servicios"
	@echo "  make logs      - Ver logs del backend"
	@echo "  make clean     - Limpiar todo (CUIDADO: elimina volúmenes)"
	@echo "  make init      - Inicializar datos demo"
	@echo "  make test      - Ejecutar tests rápidos"
	@echo "  make status    - Ver estado del sistema"
	@echo "  make verify    - Verificación completa (reproducibilidad)"
	@echo "  make fix       - Reparar problemas automáticamente"
	@echo "  make setup     - Setup completo (build + up + init + test + verify)"
	@echo ""

echo 'Makefile actualizado exitosamente' && pwd && ls -la Makefile
