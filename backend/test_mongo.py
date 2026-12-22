import asyncio
import certifi
from pymongo import AsyncMongoClient
from app.config import settings

async def main():
    client = AsyncMongoClient(
        settings.MONGODB_URL,
        tlsCAFile=certifi.where(),
        serverSelectionTimeoutMS=15000,
    )

    try:
        result = await client.admin.command("ping")
        print("MONGODB PING SUCCESS:", result)
    except Exception as error:
        print("MONGODB PING FAILED")
        print(type(error).__name__)
        print(str(error))
    finally:
        await client.close()

asyncio.run(main())
