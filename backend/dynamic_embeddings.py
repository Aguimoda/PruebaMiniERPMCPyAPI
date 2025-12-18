"""Generación dinámica de embeddings a partir de endpoints descubiertos.

A diferencia de semantic_search.py que usaba un catálogo manual,
este módulo genera embeddings automáticamente a partir de los endpoints reales.

Ventaja: 100% sincronía entre endpoints implementados y herramientas disponibles.
"""

from sentence_transformers import SentenceTransformer
import numpy as np
import redis
import json
from typing import List, Dict, Optional
from datetime import datetime
import hashlib

from endpoint_introspector import EndpointIntrospector

model = SentenceTransformer('paraphrase-multilingual-mpnet-base-v2')
redis_client = redis.Redis(host='redis', port=6379, decode_responses=True)

# Claves de cache
TOOL_EMBEDDINGS_KEY = "tool_embeddings:dynamic"
TOOL_EMBEDDINGS_VERSION_KEY = "tool_embeddings:version"
TOOL_EMBEDDINGS_HASH_KEY = "tool_embeddings:hash"


class DynamicEmbeddingGenerator:
    """Genera y cachea embeddings dinámicamente a partir de endpoints."""
    
    def __init__(self, introspector: EndpointIntrospector):
        self.introspector = introspector
        self.last_hash = None
        self.tools = []
        self.embeddings = None
        self.version = 0
    
    def _compute_tools_hash(self) -> str:
        """Computar hash de la lista de herramientas.
        
        Se usa para detectar cambios en los endpoints (ej: se añadió uno nuevo).
        """
        tools_data = json.dumps(
            [tool.to_dict() for tool in self.introspector.get_tools()],
            sort_keys=True
        )
        return hashlib.md5(tools_data.encode()).hexdigest()
    
    def generate(self) -> int:
        """Generar embeddings para todas las herramientas descubiertas.
        
        Retorna el número de herramientas procesadas.
        """
        # Obtener herramientas del introspector
        self.tools = self.introspector.get_tools()
        
        if not self.tools:
            print("[WARNING] No tools discovered, skipping embeddings generation")
            return 0
        
        # Generar textos para embeddings
        texts = [tool.get_text_for_embeddings() for tool in self.tools]
        
        # Calcular embeddings
        self.embeddings = model.encode(texts).tolist()
        
        # Incrementar versión
        self.version += 1
        
        # Computar hash para detectar cambios
        current_hash = self._compute_tools_hash()
        
        # Guardar en Redis con metadata
        cache_data = {
            "version": self.version,
            "timestamp": datetime.utcnow().isoformat(),
            "tools": [tool.to_dict() for tool in self.tools],
            "embeddings": self.embeddings,
            "hash": current_hash,
            "count": len(self.tools),
        }
        
        redis_client.setex(TOOL_EMBEDDINGS_KEY, 3600, json.dumps(cache_data))
        self.last_hash = current_hash
        
        return len(self.tools)
    
    def should_regenerate(self) -> bool:
        """Verificar si hay que regenerar embeddings (porque cambiaron los endpoints)."""
        current_hash = self._compute_tools_hash()
        
        # Si no hay hash anterior, generar
        if self.last_hash is None:
            return True
        
        # Si cambió el hash, generar
        if current_hash != self.last_hash:
            print("[INFO] Endpoints changed, regenerating embeddings...")
            return True
        
        return False
    
    def get_cached(self) -> Optional[Dict]:
        """Obtener embeddings del cache."""
        cached = redis_client.get(TOOL_EMBEDDINGS_KEY)
        if cached:
            return json.loads(cached)
        return None
    
    def find_tools(
        self,
        query: str,
        user_permissions: Dict,
        top_k: int = 3,
        similarity_threshold: float = 0.3
    ) -> List[Dict]:
        """Buscar herramientas por similitud semántica.
        
        Filtra por permisos del usuario y retorna las más relevantes.
        """
        # Obtener embeddings del cache (o generar si es necesario)
        cached_data = self.get_cached()
        
        if not cached_
            if self.should_regenerate():
                self.generate()
                cached_data = self.get_cached()
            else:
                print("[ERROR] No embeddings available")
                return []
        
        # Extraer datos del cache
        tools = cached_data["tools"]
        embeddings = np.array(cached_data["embeddings"])
        
        # Calcular embedding de la query
        query_embedding = model.encode([query])
        
        # Calcular similitudes
        similarities = np.dot(embeddings, query_embedding.T).flatten()
        
        # Filtrar por permisos y similitud
        allowed_tools = []
        for idx, tool in enumerate(tools):
            score = float(similarities[idx])
            
            # Filtrar por similitud mínima
            if score < similarity_threshold:
                continue
            
            # Filtrar por permisos
            model_name = tool.get("model_name")
            operation = tool.get("operation")
            
            if model_name and operation:
                if model_name in user_permissions:
                    if user_permissions[model_name].get(operation):
                        allowed_tools.append({"tool": tool, "score": score})
            else:
                # Si no hay model_name/operation, permitir (herramientas de sistema)
                allowed_tools.append({"tool": tool, "score": score})
        
        # Ordenar por score descendente
        allowed_tools.sort(key=lambda x: x["score"], reverse=True)
        
        # Retornar top-k
        return [
            {
                "name": t["tool"]["name"],
                "description": t["tool"]["description"],
                "score": t["score"],
                "path": t["tool"].get("path"),
                "method": t["tool"].get("method"),
            }
            for t in allowed_tools[:top_k]
        ]


# Instancia global
_generator: Optional[DynamicEmbeddingGenerator] = None


def init_dynamic_embeddings(introspector: EndpointIntrospector) -> DynamicEmbeddingGenerator:
    """Inicializar el generador de embeddings dinámicos.
    
    Llamar una sola vez durante el startup de la app.
    """
    global _generator
    _generator = DynamicEmbeddingGenerator(introspector)
    count = _generator.generate()
    print(f"✅ Dynamic embeddings generated for {count} tools")
    return _generator


def get_generator() -> DynamicEmbeddingGenerator:
    """Obtener la instancia del generador."""
    if _generator is None:
        raise RuntimeError("Dynamic embeddings not initialized. Call init_dynamic_embeddings() first.")
    return _generator


def find_tools(
    query: str,
    user_permissions: Dict,
    top_k: int = 3,
    similarity_threshold: float = 0.3
) -> List[Dict]:
    """Interfaz pública para buscar herramientas."""
    return get_generator().find_tools(query, user_permissions, top_k, similarity_threshold)


def regenerate_if_needed():
    """Regenerar embeddings si cambió la lista de endpoints."""
    gen = get_generator()
    if gen.should_regenerate():
        count = gen.generate()
        print(f"🔄 Embeddings regenerated for {count} tools")


def get_tools_info() -> Dict:
    """Obtener información sobre las herramientas descubiertas."""
    gen = get_generator()
    cached_data = gen.get_cached()
    
    if cached_
        return {
            "count": cached_data.get("count", 0),
            "version": cached_data.get("version", 0),
            "timestamp": cached_data.get("timestamp"),
            "tools": [
                {
                    "name": t["name"],
                    "path": t.get("path"),
                    "method": t.get("method"),
                    "description": t["description"][:100],  # Truncar
                }
                for t in cached_data.get("tools", [])
            ]
        }
    
    return {"count": 0, "tools": []}
