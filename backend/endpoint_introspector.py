"""Introspector de endpoints dinámico para descubrimiento automático de herramientas.

Este módulo inspecciona los endpoints de FastAPI en runtime y los convierte en
"herramientas" que pueden ser descubiertas mediante búsqueda semántica.

Aproach: Similar a cómo Odoo descubre modelos automáticamente.
"""

from typing import List, Dict, Any, Callable
from fastapi import FastAPI
from fastapi.routing import APIRoute
import re


class EndpointTool:
    """Representación de un endpoint como herramienta descriptible."""
    
    def __init__(
        self,
        name: str,
        path: str,
        method: str,
        description: str,
        summary: str = None,
        tags: List[str] = None,
        endpoint_func: Callable = None,
        required_params: List[str] = None,
        model_name: str = None,
        operation: str = None,
    ):
        self.name = name
        self.path = path
        self.method = method.upper()
        self.description = description or summary or "Sin descripción"
        self.summary = summary or self.description[:50]
        self.tags = tags or []
        self.endpoint_func = endpoint_func
        self.required_params = required_params or []
        self.model_name = model_name
        self.operation = operation
    
    def to_dict(self) -> Dict[str, Any]:
        """Convertir a diccionario."""
        return {
            "name": self.name,
            "path": self.path,
            "method": self.method,
            "description": self.description,
            "summary": self.summary,
            "tags": self.tags,
            "required_params": self.required_params,
            "model_name": self.model_name,
            "operation": self.operation,
        }
    
    def get_text_for_embeddings(self) -> str:
        """Generar texto para embeddings.
        
        Formato: 'METHOD /path - summary description'
        Ejemplo: 'POST /tools/customer_create - Crear un nuevo cliente'
        """
        return f"{self.method} {self.path} - {self.summary}. {self.description}"


class EndpointIntrospector:
    """Introspecciona endpoints FastAPI y los convierte en herramientas."""
    
    def __init__(self, app: FastAPI):
        self.app = app
        self.tools: Dict[str, EndpointTool] = {}
        self._discover_endpoints()
    
    def _discover_endpoints(self):
        """Descubrir todos los endpoints del app."""
        for route in self.app.routes:
            if isinstance(route, APIRoute):
                self._process_route(route)
    
    def _process_route(self, route: APIRoute):
        """Procesar un route individual y convertirlo en herramienta."""
        # Excluir endpoints de infraestructura
        excluded_patterns = [
            r"^/openapi",
            r"^/docs",
            r"^/redoc",
            r"^/swagger",
            r"^/$",  # root
        ]
        
        for pattern in excluded_patterns:
            if re.match(pattern, route.path):
                return
        
        # Para cada método HTTP del route
        for method in route.methods or ["GET"]:
            tool_name = self._generate_tool_name(route.path, method)
            
            # Extraer metadatos
            description = route.description or route.summary or "Herramienta del sistema"
            summary = route.summary or tool_name
            tags = route.tags or []
            
            # Inferir modelo y operación del path y método
            model_name, operation = self._infer_model_and_operation(route.path, method)
            
            # Crear herramienta
            tool = EndpointTool(
                name=tool_name,
                path=route.path,
                method=method,
                description=description,
                summary=summary,
                tags=tags,
                endpoint_func=route.endpoint,
                model_name=model_name,
                operation=operation,
            )
            
            self.tools[tool_name] = tool
    
    def _generate_tool_name(self, path: str, method: str) -> str:
        """Generar nombre único para la herramienta.
        
        Ejemplo: POST /tools/customer_create → customer_create
        Ejemplo: GET /tools/customer_search/schema → customer_search_schema
        """
        # Limpiar path
        cleaned = path.strip("/")
        
        # Si empieza con 'tools/', quitarlo
        if cleaned.startswith("tools/"):
            cleaned = cleaned[6:]  # Quitar 'tools/'
        
        # Reemplazar caracteres especiales
        cleaned = re.sub(r"[/{}\.]", "_", cleaned)
        cleaned = re.sub(r"_+", "_", cleaned)  # Múltiples _ → uno solo
        cleaned = cleaned.strip("_")
        
        return cleaned or f"{method.lower()}_endpoint"
    
    def _infer_model_and_operation(self, path: str, method: str) -> tuple:
        """Inferir modelo y operación CRUD del path y método HTTP.
        
        Returns: (model_name, operation) ejemplo: ("customer", "create")
        """
        # Patrones para extraer modelo
        model_match = re.search(r"/([a-z_]+)(?:/|$)", path)
        model_name = model_match.group(1) if model_match else None
        
        # Mapear método HTTP → operación CRUD
        operation_map = {
            "GET": "read",
            "POST": "create",
            "PUT": "update",
            "DELETE": "delete",
            "PATCH": "update",
        }
        
        # Refinar según el path
        operation = operation_map.get(method, "read")
        
        if "search" in path or "list" in path or "find" in path:
            operation = "read"
        elif "create" in path or "new" in path:
            operation = "create"
        elif "update" in path or "edit" in path:
            operation = "update"
        elif "delete" in path or "remove" in path:
            operation = "delete"
        elif "confirm" in path or "approve" in path:
            operation = "update"
        
        return model_name, operation
    
    def get_tools(self) -> List[EndpointTool]:
        """Obtener lista de todas las herramientas descubiertas."""
        return list(self.tools.values())
    
    def get_tool_by_name(self, name: str) -> EndpointTool:
        """Obtener herramienta por nombre."""
        return self.tools.get(name)
    
    def get_tools_dict(self) -> Dict[str, Dict]:
        """Obtener todas las herramientas como diccionarios."""
        return {name: tool.to_dict() for name, tool in self.tools.items()}
    
    def refresh(self):
        """Refrescar introspección (por si se añadieron endpoints dinámicamente)."""
        self.tools.clear()
        self._discover_endpoints()
    
    def __len__(self) -> int:
        return len(self.tools)
    
    def __repr__(self) -> str:
        return f"EndpointIntrospector({len(self.tools)} herramientas descubiertas)"


def get_introspector_instance(app: FastAPI) -> EndpointIntrospector:
    """Factory para obtener instancia singleton del introspector.
    
    Se crea una vez en startup y se reutiliza.
    """
    if not hasattr(app, "_endpoint_introspector"):
        app._endpoint_introspector = EndpointIntrospector(app)
    return app._endpoint_introspector
