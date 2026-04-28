from fastapi import APIRouter
from app.routes import health, produtos

router = APIRouter()

router.include_router(health.router,   prefix="/health",   tags=["Health"])
router.include_router(produtos.router, prefix="/produtos", tags=["Produtos"])
