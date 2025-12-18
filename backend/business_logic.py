from sqlalchemy.orm import Session
from models import Order, Product
from fastapi import HTTPException

def validate_order_confirmation(order_id: int, db: Session):
    order = db.query(Order).filter(Order.id == order_id).first()
    if not order:
        raise HTTPException(404, "Order not found")
    if order.status != 'draft':
        raise HTTPException(400, f"Cannot confirm order in status '{order.status}'")
    if not order.lines:
        raise HTTPException(400, "Cannot confirm empty order")
    return order

def confirm_order(order_id: int, db: Session):
    order = validate_order_confirmation(order_id, db)
    for line in order.lines:
        product = db.query(Product).filter(Product.id == line.product_id).first()
        if product.stock < line.quantity:
            raise HTTPException(400, f"Insufficient stock for {product.name}")
    for line in order.lines:
        product = db.query(Product).filter(Product.id == line.product_id).first()
        product.stock -= line.quantity
    order.total = sum(line.price * line.quantity for line in order.lines)
    order.status = 'confirmed'
    db.commit()
    db.refresh(order)
    return order
