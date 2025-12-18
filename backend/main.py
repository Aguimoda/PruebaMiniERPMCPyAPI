from fastapi import FastAPI, Depends, HTTPException
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, Session
from pydantic import BaseModel
from typing import List, Optional
import os

from models import Base, User, Customer, Product, Order, OrderLine
from security import get_user_permissions, check_permission
from business_logic import confirm_order
from endpoint_introspector import get_introspector_instance
from dynamic_embeddings import init_dynamic_embeddings, find_tools as semantic_find_tools

DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://admin:admin@db:5432/minierp")
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)

app = FastAPI(title="MiniERP API", version="1.0.0")

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

@app.on_event("startup")
async def startup():
    import time
    max_retries = 5
    for i in range(max_retries):
        try:
            # Crear tablas
            Base.metadata.create_all(bind=engine)
            print("✅ Database initialized")
            
            # Descubrir endpoints y generar embeddings dinámicamente
            introspector = get_introspector_instance(app)
            print(f"✅ Endpoints discovered: {len(introspector)} tools")
            
            init_dynamic_embeddings(introspector)
            print("✅ Dynamic embeddings generated")
            
            break
        except Exception as e:
            if i < max_retries - 1:
                print(f"⚠️  Retry {i+1}/{max_retries}: {e}")
                time.sleep(2)
            else:
                print(f"❌ Failed to initialize: {e}")
                raise

class ToolQuery(BaseModel):
    query: str
    top_k: int = 3

class ToolResponse(BaseModel):
    name: str
    description: str
    score: float

def get_current_user(user_id: int = 1, db: Session = Depends(get_db)) -> User:
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(404, "User not found")
    return user

@app.get("/")
def root():
    return {"message": "MiniERP API - Semantic Tools Demo", "status": "running"}

@app.post("/tools/find", response_model=List[ToolResponse])
def api_find_tools(payload: ToolQuery, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Buscar herramientas usando búsqueda semántica dinámica.
    
    Los embeddings se generan automáticamente a partir de los endpoints descubiertos.
    Esto asegura 100% sincronía entre herramientas disponibles y endpoints implementados.
    """
    perms = get_user_permissions(user.id, db)
    tools = semantic_find_tools(payload.query, perms, payload.top_k)
    return tools

@app.get("/tools/{tool_name}/schema")
def get_tool_schema(tool_name: str):
    schemas = {
        "customer_create": {
            "type": "object",
            "properties": {
                "name": {"type": "string"},
                "email": {"type": "string"},
                "phone": {"type": "string"}
            },
            "required": ["name", "email"]
        },
        "order_create": {
            "type": "object",
            "properties": {
                "customer_id": {"type": "integer"},
                "lines": {"type": "array", "items": {"type": "object"}}
            },
            "required": ["customer_id", "lines"]
        },
        "order_confirm": {
            "type": "object",
            "properties": {"order_id": {"type": "integer"}},
            "required": ["order_id"]
        }
    }
    if tool_name not in schemas:
        raise HTTPException(404, f"Schema for {tool_name} not found")
    return schemas[tool_name]

@app.post("/tools/{tool_name}/invoke")
def invoke_tool(tool_name: str, payload: dict, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    if tool_name == "customer_create":
        check_permission(user.id, "customer", "create", db)
        customer = Customer(**payload, created_by=user.id)
        db.add(customer)
        db.commit()
        db.refresh(customer)
        return {"success": True, "id": customer.id}
    elif tool_name == "customer_search":
        check_permission(user.id, "customer", "read", db)
        customers = db.query(Customer).all()
        return {"success": True, "results": [{"id": c.id, "name": c.name, "email": c.email} for c in customers]}
    elif tool_name == "order_create":
        check_permission(user.id, "order", "create", db)
        order = Order(customer_id=payload["customer_id"], created_by=user.id)
        db.add(order)
        db.flush()
        for line_data in payload["lines"]:
            line = OrderLine(order_id=order.id, **line_data)
            db.add(line)
        db.commit()
        db.refresh(order)
        return {"success": True, "order_id": order.id}
    elif tool_name == "order_confirm":
        check_permission(user.id, "order", "update", db)
        order = confirm_order(payload["order_id"], db)
        return {"success": True, "order_id": order.id, "status": order.status, "total": order.total}
    else:
        raise HTTPException(404, f"Tool {tool_name} not implemented")

@app.get("/health")
def health():
    return {"status": "OK"}
