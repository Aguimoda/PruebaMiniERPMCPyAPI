from sqlalchemy.orm import Session
from models import User, Group, Permission
from fastapi import HTTPException

def get_user_permissions(user_id: int, db: Session) -> dict:
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(404, "User not found")
    
    perms = {}
    for group in user.groups:
        for perm in group.permissions:
            model = perm.model_name
            if model not in perms:
                perms[model] = {'read': False, 'create': False, 'update': False, 'delete': False}
            perms[model]['read'] = perms[model]['read'] or perm.can_read
            perms[model]['create'] = perms[model]['create'] or perm.can_create
            perms[model]['update'] = perms[model]['update'] or perm.can_update
            perms[model]['delete'] = perms[model]['delete'] or perm.can_delete
    return perms

def check_permission(user_id: int, model: str, operation: str, db: Session):
    perms = get_user_permissions(user_id, db)
    if model not in perms:
        raise HTTPException(403, f"No access to model {model}")
    if not perms[model].get(operation, False):
        raise HTTPException(403, f"No permission to {operation} on {model}")
    return True
