# 🔄 Ejemplo de Descubrimiento Dinámico de Endpoints

## Cómo Funciona la Introspección Automática

Este documento muestra exactamente cómo el sistema descubre los endpoints de forma automática (sin catálogos manuales).

---

## 1️⃣ STARTUP - Lo que pasa automáticamente

### Momento 1: FastAPI inicia

```python
app = FastAPI(title="MiniERP API", version="1.0.0")

# Todos estos endpoints se registran automáticamente en app.routes:
@app.get("/")
@app.get("/health")
@app.post("/tools/find")
@app.get("/tools/{tool_name}/schema")
@app.post("/tools/{tool_name}/invoke")
# ... (más endpoints)
```

### Momento 2: EndpointIntrospector se ejecuta

```python
introspector = EndpointIntrospector(app)
# Lee app.routes y descubre todos los endpoints
```

**Qué descubre**:
```
Route 1: GET / 
  → tool_name: "root"
  → description: "MiniERP API - Semantic Tools Demo"
  → model_name: None
  → operation: None

Route 2: GET /health
  → tool_name: "health"
  → description: "Health check"
  → model_name: None
  → operation: None

Route 3: POST /tools/find
  → tool_name: "find"
  → description: "Buscar herramientas usando búsqueda semántica"
  → model_name: "tools"
  → operation: "read"

Route 4: POST /tools/customer_create/invoke
  → tool_name: "customer_create"
  → description: "Crear un nuevo cliente"
  → model_name: "customer"
  → operation: "create"

... (más endpoints)
```

### Momento 3: DynamicEmbeddingGenerator se ejecuta

```python
embeddings = DynamicEmbeddingGenerator(introspector)
embeddings.generate()
```

**Qué genera**:

Para cada endpoint, crea un "texto para embeddings":

```
ROOT:
  Texto: "GET / - MiniERP API - Semantic Tools Demo"
  Embedding: [0.12, -0.45, 0.78, ...] (512 dimensiones)

HEALTH:
  Texto: "GET /health - Health check"
  Embedding: [0.34, 0.12, -0.56, ...]

FIND_TOOLS:
  Texto: "POST /tools/find - Buscar herramientas usando búsqueda semántica"
  Embedding: [0.89, -0.23, 0.11, ...]

CUSTOMER_CREATE:
  Texto: "POST /tools/customer_create/invoke - Crear un nuevo cliente"
  Embedding: [0.76, 0.54, -0.12, ...]

CUSTOMER_SEARCH:
  Texto: "POST /tools/customer_search/invoke - Buscar clientes existentes"
  Embedding: [0.82, 0.21, -0.45, ...]

ORDER_CREATE:
  Texto: "POST /tools/order_create/invoke - Crear un nuevo pedido de venta"
  Embedding: [0.71, -0.34, 0.68, ...]

ORDER_CONFIRM:
  Texto: "POST /tools/order_confirm/invoke - Confirmar un pedido"
  Embedding: [0.88, 0.12, -0.23, ...]

... (más embeddings)
```

Todo esto se cachea en Redis:
```json
{
  "version": 1,
  "timestamp": "2025-12-18T17:00:00Z",
  "count": 10,
  "hash": "a1b2c3d4...",
  "tools": [...],
  "embeddings": [...]
}
```

---

## 2️⃣ EN RUNTIME - Búsqueda Semántica

### Usuario hace query:

```bash
POST /tools/find
{
  "query": "crear un nuevo cliente",
  "top_k": 3
}
```

### Sistema:

1. **Extrae embeddings del cache Redis**
   ```python
   cached = redis.get("tool_embeddings:dynamic")
   # Obtiene los 10 tools + embeddings
   ```

2. **Calcula embedding de la query**
   ```python
   query_embedding = model.encode(["crear un nuevo cliente"])
   # Resultado: [0.78, 0.23, -0.45, ...] (512 dimensiones)
   ```

3. **Calcula similitud con todos los tools**
   ```
   root:           0.12 ❌ (baja similitud)
   health:         0.15 ❌
   find:           0.42 ✅ (mediana)
   customer_create: 0.89 🔴 (MUY ALTA - GANADOR)
   customer_search: 0.71 ✅ (buena)
   customer_update: 0.85 ✅ (muy buena)
   product_create: 0.34 ❌
   product_search: 0.28 ❌
   order_create:   0.45 ✅
   order_confirm:  0.52 ✅
   ```

4. **Filtra por permisos del usuario (alice/sales)**
   ```
   alice tiene permisos en: customer (CRUD), order (CRU)
   
   Permitidos:
   - customer_create: 0.89 ✅
   - customer_search: 0.71 ✅ (pero baja similitud)
   - customer_update: 0.85 ✅
   - order_create: 0.45 ✅ (pero baja similitud)
   - order_confirm: 0.52 ✅ (pero baja similitud)
   
   No permitidos (filtrados):
   - product_create: 0.34 ❌ (alice no tiene permisos)
   - product_search: 0.28 ❌
   ```

5. **Retorna top-3 ordenados por similitud**
   ```json
   [
     {
       "name": "customer_create",
       "description": "Crear un nuevo cliente",
       "score": 0.89,
       "path": "/tools/customer_create/invoke",
       "method": "POST"
     },
     {
       "name": "customer_update",
       "description": "Actualizar datos de un cliente",
       "score": 0.85,
       "path": "/tools/customer_update/invoke",
       "method": "POST"
     },
     {
       "name": "order_create",
       "description": "Crear un nuevo pedido de venta",
       "score": 0.45,
       "path": "/tools/order_create/invoke",
       "method": "POST"
     }
   ]
   ```

---

## 3️⃣ DINAMISMO - Qué pasa si se añade un endpoint nuevo

### Scenario: Añadir endpoint de facturación

```python
# En backend/main.py
@app.post("/tools/invoice_create/invoke")
def create_invoice(payload: dict, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Crear una nueva factura"""
    # ...
```

### Automáticamente:

1. **El introspector lo detecta en el siguiente refresh**
   ```python
   introspector.refresh()  # Lee app.routes nuevamente
   # Detecta: nuevos endpoints = 11 (antes eran 10)
   ```

2. **DynamicEmbeddingGenerator detecta cambios**
   ```python
   current_hash = compute_hash(introspector.get_tools())
   if current_hash != last_hash:  # ¡CAMBIÓ!
       embeddings.generate()  # REGENERA
   ```

3. **Genera embeddings para el nuevo endpoint**
   ```python
   new_tool = EndpointTool(
       name="invoice_create",
       path="/tools/invoice_create/invoke",
       method="POST",
       description="Crear una nueva factura",
       model_name="invoice",
       operation="create"
   )
   
   text = "POST /tools/invoice_create/invoke - Crear una nueva factura"
   new_embedding = model.encode([text])  # [0.72, 0.41, -0.18, ...]
   ```

4. **Cachea la nueva lista en Redis**
   ```json
   {
     "version": 2,  // Incrementado
     "count": 11,   // Nuevo count
     "tools": [..., new_invoice_tool],
     "embeddings": [..., new_embedding],
     "hash": "b2c3d4e5..."  // Nuevo hash
   }
   ```

5. **Las búsquedas lo encuentran automáticamente**
   ```
   POST /tools/find
   {"query": "crear factura"}
   
   Resultado:
   [
     {
       "name": "invoice_create",
       "description": "Crear una nueva factura",
       "score": 0.91  // Altamente relevante
     }
   ]
   ```

### ¡SIN CAMBIAR CÓDIGO MANUALMENTE!

No necesitas:
- ❌ Editar `semantic_search.py`
- ❌ Actualizar un catálogo manual
- ❌ Recalcular embeddings manualmente
- ❌ Reiniciar nada

Todo sucede **automáticamente**.

---

## 4️⃣ COMPARACIÓN: Manual vs Dinámico

### Enfoque Manual (ANTES)

```python
# semantic_search.py - HARDCODEADO
def build_tool_catalog() -> List[Dict]:
    return [
        {"name": "customer_create", "description": "Crear cliente"},
        {"name": "customer_search", "description": "Buscar clientes"},
        # ... MÁS LÍNEAS
    ]
```

**Problemas**:
- ❌ Si añades endpoint, hay que editar este archivo
- ❌ Fácil olvidarse y dejar "herramientas fantasma"
- ❌ Desincronización: puede haber endpoints no en el catálogo
- ❌ No escalable (¿100 endpoints? ¿1000?)

### Enfoque Dinámico (AHORA)

```python
# endpoint_introspector.py - AUTOMÁTICO
introspector = EndpointIntrospector(app)
tools = introspector.get_tools()  # Lee app.routes
```

**Ventajas**:
- ✅ Si añades endpoint, se descubre automáticamente
- ✅ Imposible tener endpoints no en el catálogo
- ✅ 100% sincronía: embeddings = endpoints reales
- ✅ Escalable a ∞ endpoints
- ✅ **Como Odoo**: Autodescubrimiento

---

## 5️⃣ IMPLEMENTACIÓN TÉCNICA

### Clases Clave

```python
# 1. EndpointIntrospector
class EndpointIntrospector:
    def __init__(self, app: FastAPI):
        self.app = app
        self._discover_endpoints()  # Lee app.routes
    
    def get_tools(self) -> List[EndpointTool]:
        return list(self.tools.values())  # Retorna lista actual
    
    def refresh(self):
        self.tools.clear()
        self._discover_endpoints()  # Redescubre si hay cambios

# 2. DynamicEmbeddingGenerator
class DynamicEmbeddingGenerator:
    def __init__(self, introspector: EndpointIntrospector):
        self.introspector = introspector
    
    def generate(self) -> int:
        tools = self.introspector.get_tools()
        texts = [tool.get_text_for_embeddings() for tool in tools]
        embeddings = model.encode(texts)  # SentenceTransformers
        redis.setex("tool_embeddings:dynamic", 3600, json.dumps(...))
        return len(tools)
    
    def should_regenerate(self) -> bool:
        current_hash = self._compute_tools_hash()
        return current_hash != self.last_hash
```

### Flujo de Startup

```python
@app.on_event("startup")
async def startup():
    # 1. Crear tablas
    Base.metadata.create_all(bind=engine)
    
    # 2. Descubrir endpoints
    introspector = get_introspector_instance(app)
    # app.routes → [GET /, GET /health, POST /tools/find, ...]
    
    # 3. Generar embeddings
    init_dynamic_embeddings(introspector)
    # Textos → Embeddings → Redis cache
```

---

## 6️⃣ CASOS DE USO

### Caso 1: Servicio con 9 endpoints

```
Endpoints descubiertos: 9
Embeddings generados: 9
Tamaño cache Redis: ~500KB
Tiempo generación: ~2 segundos
```

### Caso 2: Servicio crece a 50 endpoints

```
Endpoints descubiertos: 50
Embeddings generados: 50
Tamaño cache Redis: ~2.5MB
Tiempo generación: ~5 segundos
Nota: NO requiere cambios de código
```

### Caso 3: Servicio con 500 endpoints (ERPCompleto)

```
Endpoints descubiertos: 500
Embeddings generados: 500
Tamaño cache Redis: ~25MB
Tiempo generación: ~30 segundos (OK, se hace 1 vez al arrancar)
Nota: Sistema sigue siendo escalable
```

---

## 🎯 Conclusión

**El sistema es autodescriptivo**:
- ✅ Los endpoints generan automáticamente sus propios embeddings
- ✅ No hay catálogos manuales que mantener
- ✅ Escalable a cualquier número de endpoints
- ✅ **Patrón Odoo**: Autodescubrimiento como en ERPs profesionales
- ✅ Enfoque futuro: Extensible para microservicios

**Ejemplo**: Si añades 100 endpoints nuevos:
1. Solo editas `main.py` para definirlos
2. El introspector los descubre automáticamente
3. Los embeddings se generan automáticamente
4. Las búsquedas los encuentran automáticamente
5. Los permisos se aplican automáticamente

**Sin tocar una sola línea de código de semantic_search.py**
