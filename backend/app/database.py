from pymongo import AsyncMongoClient, ASCENDING
from .config import settings

client = None
db = None

async def connect_db():
    global client, db
    client = AsyncMongoClient(settings.mongodb_uri, serverSelectionTimeoutMS=8000)
    await client.admin.command("ping")
    db = client[settings.mongodb_database]
    await db.users.create_index([("email", ASCENDING)], unique=True)
    await db.intentions.create_index([("student_id", ASCENDING), ("meal_date", ASCENDING), ("meal_slot", ASCENDING)], unique=True)
    await db.restaurants.create_index([("owner_id", ASCENDING)], unique=True)
    await db.offers.create_index([("restaurant_id", ASCENDING), ("status", ASCENDING)])
    await db.reservations.create_index([("student_id", ASCENDING), ("offer_id", ASCENDING)])
    return db

async def close_db():
    global client
    if client:
        await client.close()
        client = None

def get_db():
    if db is None:
        raise RuntimeError("Database is not connected")
    return db
