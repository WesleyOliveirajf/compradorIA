from uuid import UUID
from typing import Optional

from fastapi import APIRouter, Depends, status
from supabase import Client

from app.core.database import get_supabase
from app.models.produto import ProdutoCreate, ProdutoUpdate, ProdutoResponse
from app.repositories.produto_repository import ProdutoRepository
from app.services.produto_service import ProdutoService

router = APIRouter()


def get_service(db: Client = Depends(get_supabase)) -> ProdutoService:
    return ProdutoService(ProdutoRepository(db))


@router.get(
    "",
    response_model=list[ProdutoResponse],
    summary="Listar produtos",
)
def listar_produtos(
    ativo: Optional[bool] = None,
    service: ProdutoService = Depends(get_service),
):
    return service.listar(ativo=ativo)


@router.get(
    "/{produto_id}",
    response_model=ProdutoResponse,
    summary="Buscar produto por ID",
)
def buscar_produto(
    produto_id: UUID,
    service: ProdutoService = Depends(get_service),
):
    return service.buscar_por_id(produto_id)


@router.post(
    "",
    response_model=ProdutoResponse,
    status_code=status.HTTP_201_CREATED,
    summary="Criar produto",
)
def criar_produto(
    body: ProdutoCreate,
    service: ProdutoService = Depends(get_service),
):
    return service.criar(body)


@router.put(
    "/{produto_id}",
    response_model=ProdutoResponse,
    summary="Atualizar produto",
)
def atualizar_produto(
    produto_id: UUID,
    body: ProdutoUpdate,
    service: ProdutoService = Depends(get_service),
):
    return service.atualizar(produto_id, body)


@router.delete(
    "/{produto_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    summary="Remover produto",
)
def deletar_produto(
    produto_id: UUID,
    service: ProdutoService = Depends(get_service),
):
    service.deletar(produto_id)
