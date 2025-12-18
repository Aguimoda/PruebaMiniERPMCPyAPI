from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from models import Base, User, Group, Permission, Customer, Product
import os
import hashlib

DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://admin:admin@db:5432/minierp")
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)

def hash_password(password: str) -> str:
    """Hash password con SHA256 para simplicidad en demo"""
    return hashlib.sha256(password.encode()).hexdigest()

def init_data():
    db = SessionLocal()
    sales_group = Group(name="sales")
    warehouse_group = Group(name="warehouse")
    admin_group = Group(name="admin")
    db.add_all([sales_group, warehouse_group, admin_group])
    db.flush()
    
    perms = [
        Permission(group_id=sales_group.id, model_name="customer", can_read=True, can_create=True, can_update=True),
        Permission(group_id=sales_group.id, model_name="product", can_read=True),
        Permission(group_id=sales_group.id, model_name="order", can_read=True, can_create=True, can_update=True),
        Permission(group_id=warehouse_group.id, model_name="product", can_read=True, can_create=True, can_update=True),
        Permission(group_id=warehouse_group.id, model_name="order", can_read=True),
        Permission(group_id=admin_group.id, model_name="customer", can_read=True, can_create=True, can_update=True, can_delete=True),
        Permission(group_id=admin_group.id, model_name="product", can_read=True, can_create=True, can_update=True, can_delete=True),
        Permission(group_id=admin_group.id, model_name="order", can_read=True, can_create=True, can_update=True, can_delete=True),
    ]
    db.add_all(perms)
    db.flush()
    
    alice = User(username="alice", email="alice@sales.com", hashed_password=hash_password("pass123"))
    alice.groups.append(sales_group)
    bob = User(username="bob", email="bob@warehouse.com", hashed_password=hash_password("pass123"))
    bob.groups.append(warehouse_group)
    admin = User(username="admin", email="admin@minierp.com", hashed_password=hash_password("admin123"))
    admin.groups.append(admin_group)
    db.add_all([alice, bob, admin])
    db.flush()
    
    customer1 = Customer(name="Acme Corp", email="contact@acme.com", phone="+34123456789", created_by=alice.id)
    db.add(customer1)
    product1 = Product(name="Laptop", sku="LAP-001", price=999.99, stock=10)
    product2 = Product(name="Mouse", sku="MOU-001", price=19.99, stock=50)
    db.add_all([product1, product2])
    db.commit()
    print("✅ Demo data initialized")
    db.close()

if __name__ == "__main__":
    init_data()
