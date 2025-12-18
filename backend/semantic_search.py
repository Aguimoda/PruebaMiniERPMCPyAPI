from sentence_transformers import SentenceTransformer
import numpy as np
import redis
import json
from typing import List, Dict

model = SentenceTransformer('paraphrase-multilingual-mpnet-base-v2')
redis_client = redis.Redis(host='redis', port=6379, decode_responses=True)

def build_tool_catalog() -> List[Dict]:
    return [
        {"name": "customer_create", "description": "Crear un nuevo cliente", "model": "customer", "operation": "create"},
        {"name": "customer_search", "description": "Buscar clientes existentes", "model": "customer", "operation": "read"},
        {"name": "customer_update", "description": "Actualizar datos de un cliente", "model": "customer", "operation": "update"},
        {"name": "product_create", "description": "Crear un nuevo producto", "model": "product", "operation": "create"},
        {"name": "product_search", "description": "Buscar productos en catálogo", "model": "product", "operation": "read"},
        {"name": "product_update", "description": "Actualizar producto", "model": "product", "operation": "update"},
        {"name": "order_create", "description": "Crear un nuevo pedido de venta", "model": "order", "operation": "create"},
        {"name": "order_search", "description": "Buscar pedidos por cliente o estado", "model": "order", "operation": "read"},
        {"name": "order_confirm", "description": "Confirmar un pedido", "model": "order", "operation": "update"},
    ]

def generate_embeddings():
    tools = build_tool_catalog()
    descriptions = [t["description"] for t in tools]
    embeddings = model.encode(descriptions).tolist()
    cache_data = {"tools": tools, "embeddings": embeddings}
    redis_client.setex("tool_embeddings", 3600, json.dumps(cache_data))
    return len(tools)

def find_tools(query: str, user_permissions: dict, top_k: int = 3) -> List[Dict]:
    cached = redis_client.get("tool_embeddings")
    if not cached:
        generate_embeddings()
        cached = redis_client.get("tool_embeddings")
    data = json.loads(cached)
    tools = data["tools"]
    embeddings = np.array(data["embeddings"])
    query_emb = model.encode([query])
    similarities = np.dot(embeddings, query_emb.T).flatten()
    allowed_tools = []
    for idx, tool in enumerate(tools):
        model_name = tool["model"]
        operation = tool["operation"]
        if model_name in user_permissions and user_permissions[model_name].get(operation):
            allowed_tools.append({"tool": tool, "score": float(similarities[idx]), "index": idx})
    allowed_tools.sort(key=lambda x: x["score"], reverse=True)
    return [{"name": t["tool"]["name"], "description": t["tool"]["description"], "score": t["score"]} 
            for t in allowed_tools[:top_k] if t["score"] > 0.3]
