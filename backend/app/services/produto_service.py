from uuid import UUID
from typing import Optional

from fastapi import HTTPException, status

from app.models.produto import ProdutoCreate, ProdutoUpdate, ProdutoResponse
from app.repositories.produto_repository import ProdutoRepository


class ProdutoService:
    def __init__(self, repo: ProdutoRepository) -> None:
        self._repo = repo

    def listar(self, ativo: Optional[bool] = None) -> list[ProdutoResponse]:
        registros = self._repo.listar(ativo=ativo)
        return [ProdutoResponse(**r) for r in registros]

    def buscar_por_id(self, produto_id: UUID) -> ProdutoResponse:
        registro = self._repo.buscar_por_id(produto_id)
        if registro is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Produto '{produto_id}' não encontrado.",
            )
        return ProdutoResponse(**registro)

    def criar(self, dados: ProdutoCreate) -> ProdutoResponse:
        if self._repo.buscar_por_sku(dados.sku):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Já existe um produto com SKU '{dados.sku}'.",
            )
        registro = self._repo.criar(dados)
        return ProdutoResponse(**registro)

    def atualizar(self, produto_id: UUID, dados: ProdutoUpdate) -> ProdutoResponse:
        self.buscar_por_id(produto_id)  # garante 404 se não existir
        registro = self._repo.atualizar(produto_id, dados)
        if registro is None:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Falha ao atualizar o produto.",
            )
        return ProdutoResponse(**registro)

    def deletar(self, produto_id: UUID) -> None:
        self.buscar_por_id(produto_id)  # garante 404 se não existir
        removido = self._repo.deletar(produto_id)
        if not removido:
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Falha ao remover o produto.",
            )
