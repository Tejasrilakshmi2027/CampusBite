from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from .config import settings
from .database import connect_db, close_db
from .routers import auth, intentions, restaurants, offers, reservations, analytics, admin

@asynccontextmanager
async def lifespan(app: FastAPI):
    await connect_db()
    yield
    await close_db()

app = FastAPI(title=settings.app_name, version="1.0.0", lifespan=lifespan,
              description="Campus meal demand coordination and affordable offer platform.")


app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
for router in [auth.router, intentions.router, restaurants.router, offers.router,
               reservations.router, analytics.router, admin.router]:
    app.include_router(router, prefix=settings.api_v1_prefix)

@app.get("/")
async def root():
    return {"service": "CampusBite API", "docs": "/docs", "status": "ok"}

@app.get("/health")
async def health():
    from .database import get_db
    await get_db().command("ping")
    return {"status": "healthy", "database": "connected"}
