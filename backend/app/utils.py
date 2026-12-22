from bson import ObjectId
from datetime import datetime, date
from fastapi import HTTPException

def oid(value: str):
    if not ObjectId.is_valid(value):
        raise HTTPException(status_code=404, detail="Resource not found")
    return ObjectId(value)

def public_doc(doc):
    if not doc: return None
    result = dict(doc)
    result["id"] = str(result.pop("_id"))
    for key, value in list(result.items()):
        if isinstance(value, ObjectId): result[key] = str(value)
        elif isinstance(value, (datetime, date)): result[key] = value.isoformat()
    return result

def audit(db, actor, action, target_type, target_id, details=None):
    return db.audit_logs.insert_one({
        "actor_id": actor["id"], "action": action, "target_type": target_type,
        "target_id": str(target_id), "details": details or {},
        "created_at": datetime.utcnow()
    })
