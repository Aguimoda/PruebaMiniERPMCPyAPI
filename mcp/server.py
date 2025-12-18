import asyncio
import json
import os
from typing import Any, Dict, List, Optional

import httpx
from mcp.server import Server
from mcp.server.stdio import stdio_server
from mcp.types import Tool, TextContent

FASTAPI_URL = os.getenv("FASTAPI_URL", "http://localhost:8000")
USER_ID = int(os.getenv("USER_ID", "1"))

app = Server("minierp-tools")
http_client = httpx.AsyncClient(timeout=30.0)

def create_tool_schema(name: str, description: str, properties: Dict, required: List[str]) -> Tool:
    return Tool(
        name=name,
        description=description,
        inputSchema={
            "type": "object",
            "properties": properties,
            "required": required
        }
    )

@app.list_tools()
async def list_tools() -> List[Tool]:
    return [
        create_tool_schema(
            name="find_tools",
            description="Busca herramientas disponibles usando búsqueda semántica natural. "
                       "Ejemplo: 'crear un cliente', 'confirmar pedido', 'buscar productos'. "
                       "Devuelve las herramientas más relevantes según tus permisos.",
            properties={
                "query": {
                    "type": "string",
                    "description": "Descripción en lenguaje natural de lo que quieres hacer"
                },
                "top_k": {
                    "type": "integer",
                    "description": "Número máximo de herramientas a devolver",
                    "default": 3
                }
            },
            required=["query"]
        ),
        create_tool_schema(
            name="get_tool_schema",
            description="Obtiene el schema detallado de una herramienta específica. "
                       "Úsalo después de find_tools para saber qué parámetros necesitas.",
            properties={
                "tool_name": {
                    "type": "string",
                    "description": "Nombre exacto de la herramienta (obtenido de find_tools)"
                }
            },
            required=["tool_name"]
        ),
        create_tool_schema(
            name="invoke_tool",
            description="Ejecuta una herramienta con los parámetros dados. "
                       "Primero usa find_tools para encontrarla y get_tool_schema para saber qué parámetros necesita.",
            properties={
                "tool_name": {
                    "type": "string",
                    "description": "Nombre de la herramienta a ejecutar"
                },
                "arguments": {
                    "type": "object",
                    "description": "Parámetros para la herramienta (según su schema)"
                }
            },
            required=["tool_name", "arguments"]
        )
    ]

@app.call_tool()
async def call_tool(name: str, arguments: Any) -> List[TextContent]:
    try:
        if name == "find_tools":
            query = arguments.get("query")
            top_k = arguments.get("top_k", 3)
            
            response = await http_client.post(
                f"{FASTAPI_URL}/tools/find",
                json={"query": query, "top_k": top_k},
                params={"user_id": USER_ID}
            )
            response.raise_for_status()
            tools = response.json()
            
            if not tools:
                return [TextContent(
                    type="text",
                    text=f"No se encontraron herramientas para: '{query}'. Intenta con otra descripción."
                )]
            
            result = f"🔍 Herramientas encontradas para '{query}':\n\n"
            for i, tool in enumerate(tools, 1):
                result += f"{i}. **{tool['name']}** (relevancia: {tool['score']:.0%})\n"
                result += f"   {tool['description']}\n\n"
            result += "\n💡 Usa `get_tool_schema` para ver los parámetros de una herramienta."
            return [TextContent(type="text", text=result)]
        
        elif name == "get_tool_schema":
            tool_name = arguments.get("tool_name")
            response = await http_client.get(f"{FASTAPI_URL}/tools/{tool_name}/schema")
            
            if response.status_code == 404:
                return [TextContent(type="text", text=f"❌ Herramienta '{tool_name}' no encontrada. Verifica el nombre.")]
            
            response.raise_for_status()
            schema = response.json()
            result = f"📋 Schema de `{tool_name}`:\n\n"
            result += f"```json\n{json.dumps(schema, indent=2)}\n```\n\n"
            if "required" in schema:
                result += f"✅ Campos requeridos: {', '.join(schema['required'])}\n\n"
            result += "💡 Usa `invoke_tool` con estos parámetros para ejecutar."
            return [TextContent(type="text", text=result)]
        
        elif name == "invoke_tool":
            tool_name = arguments.get("tool_name")
            tool_args = arguments.get("arguments", {})
            
            response = await http_client.post(
                f"{FASTAPI_URL}/tools/{tool_name}/invoke",
                json=tool_args,
                params={"user_id": USER_ID}
            )
            
            if response.status_code == 403:
                return [TextContent(type="text", text="🔒 Permiso denegado: No tienes acceso a esta operación.")]
            if response.status_code == 404:
                return [TextContent(type="text", text=f"❌ Herramienta '{tool_name}' no implementada.")]
            if response.status_code >= 400:
                error_detail = response.json().get("detail", response.text)
                return [TextContent(type="text", text=f"❌ Error al ejecutar '{tool_name}':\n{error_detail}")]
            
            response.raise_for_status()
            result = response.json()
            result_text = f"✅ Herramienta `{tool_name}` ejecutada correctamente:\n\n"
            result_text += f"```json\n{json.dumps(result, indent=2)}\n```"
            return [TextContent(type="text", text=result_text)]
        
        else:
            return [TextContent(
                type="text",
                text=f"❌ Herramienta '{name}' no reconocida. Herramientas disponibles: find_tools, get_tool_schema, invoke_tool"
            )]
    
    except httpx.HTTPStatusError as e:
        return [TextContent(type="text", text=f"❌ Error HTTP {e.response.status_code}: {e.response.text}")]
    except Exception as e:
        return [TextContent(type="text", text=f"❌ Error inesperado: {str(e)}")]

async def main():
    async with stdio_server() as (read_stream, write_stream):
        await app.run(read_stream, write_stream, app.create_initialization_options())

if __name__ == "__main__":
    asyncio.run(main())
