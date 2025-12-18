# 🎉 MiniERP - Sistema Demo FastAPI + MCP + Semantic Search

## 📖 Documentación

Ver la documentación completa en [`docs/`](docs/):
- **[Guía Rápida](docs/README.md)** - Comienza en 5 minutos
- **[Instalación](docs/INSTALL.md)** - Pasos detallados
- **[Comandos](docs/COMMANDS_GUIDE.md)** - Referencia de todos los comandos
- **[Arquitectura](docs/PROJECT_SUMMARY.md)** - Descripción técnica
- **[Índice Completo](docs/INDEX.md)** - Todos los documentos

## 🚀 Inicio Rápido

```bash
make setup
```

Esto:
1. Construye las imágenes Docker
2. Arranca los servicios
3. Inicializa la base de datos
4. Ejecuta tests de verificación

## 📁 Estructura del Proyecto

```
MiniERPPruebaFastAPIMCP/
├── backend/              # Backend FastAPI (CORE)
├── mcp/                  # MCP Server (CORE)
├── docs/                 # Documentación completa
├── scripts/              # Automatización (setup, test, utils)
├── logs/                 # Logs y outputs
├── docker-compose.yml    # Configuración de servicios
├── Makefile              # Comandos disponibles
└── .env.example          # Configuración de ejemplo
```

## ✨ Características

✅ Descubrimiento dinámico de endpoints (patrón Odoo)  
✅ Embeddings automáticos y sincronizados  
✅ Búsqueda semántica con filtrado de permisos  
✅ Reglas de negocio validadas  
✅ 100% reproducible en cualquier PC  
✅ Docker & compose incluido  

## 🧪 Verificar que funciona

```bash
make test              # Tests rápidos
make status            # Ver estado del sistema
make verify            # Verificación completa
make fix               # Reparar problemas
```

Ver [docs/COMMANDS_GUIDE.md](docs/COMMANDS_GUIDE.md) para más comandos.

## 🔗 Enlaces Útiles

- [docs/INDEX.md](docs/INDEX.md) - Índice de documentación
- [docs/INSTALL.md](docs/INSTALL.md) - Guía de instalación
- [scripts/README.md](scripts/README.md) - Guía de scripts

---

**Para documentación completa, ver [`docs/`](docs/)**
