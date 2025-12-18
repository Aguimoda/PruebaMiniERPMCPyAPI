# 🔧 Scripts de Automatización

Todos los scripts de setup, test y utilidades organizados por categoría.

## 📁 Estructura

### setup/
Scripts para inicializar y configurar el sistema.

- **autonomous_fix.sh** - Setup automático completo con reparación inteligente
  ```bash
  ./scripts/setup/autonomous_fix.sh
  ```

- **setup_and_test.sh** - Setup + inicialización + tests
  ```bash
  ./scripts/setup/setup_and_test.sh
  ```

### test/
Scripts para verificar y testear el sistema.

- **QUICK_TEST.sh** - 3 tests rápidos (1-2 min)
  ```bash
  ./scripts/test/QUICK_TEST.sh
  ```

- **comprehensive_audit.sh** - Auditoría exhaustiva (25+ tests)
  ```bash
  ./scripts/test/comprehensive_audit.sh
  ```

- **verify_system.sh** - Verificación de reproducibilidad
  ```bash
  ./scripts/test/verify_system.sh
  ```

- **test_reproducibility.sh** - Tests de reproducibilidad completos
  ```bash
  ./scripts/test/test_reproducibility.sh
  ```

### utils/
Utilitarios para diagnosticar y reparar problemas.

- **check_status.sh** - Ver estado actual del sistema
  ```bash
  ./scripts/utils/check_status.sh
  ```

- **fix_and_retry.sh** - Reparación automática de errores
  ```bash
  ./scripts/utils/fix_and_retry.sh
  ```

- **monitor_progress.sh** - Monitorear el progreso del setup
  ```bash
  ./scripts/utils/monitor_progress.sh
  ```

## 🚀 Uso Recomendado

### Primera vez (setup completo)
```bash
make setup
# O directamente:
./scripts/setup/autonomous_fix.sh
```

### Verificar que funciona
```bash
make test
# O directamente:
./scripts/test/QUICK_TEST.sh
```

### Auditoría exhaustiva
```bash
./scripts/test/comprehensive_audit.sh
```

### Reparar problemas
```bash
make fix
# O directamente:
./scripts/utils/fix_and_retry.sh
```

## 📋 Flujos Completos

Ver [COMMANDS_GUIDE.md](../docs/COMMANDS_GUIDE.md) para flujos y ejemplos.
