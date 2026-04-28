from uuid import UUID
from typing import Optional

from app.core.supabase_client import SupabaseClient, SupabaseQueryError
from app.models.produto import ProdutoCreate, ProdutoUpdate, ProdutoResponse

TABLE = "produtos"


class ProdutoRepository:
    def __init__(self, db: SupabaseClient) -> None:
        self._db = db

    def listar(self, ativo: Optional[bool] = None) -> list[ProdutoResponse]:
        filters = {"ativo": ativo} if ativo is not None else None
        data = self._db.select(TABLE, filters=filters, order_by="nome")
        return [ProdutoResponse(**item) for item in data]

    def buscar_por_id(self, produto_id: UUID) -> Optional[ProdutoResponse]:
        data = self._db.select_one(TABLE, filters={"id": str(produto_id)})
        return ProdutoResponse(**data) if data else None

    def buscar_por_sku(self, sku: str) -> Optional[UUID]:
        data = self._db.select_one(TABLE, columns="id", filters={"sku": sku})
        return UUID(data["id"]) if data else None

    def criar(self, dados: ProdutoCreate) -> ProdutoResponse:
        payload = dados.model_dump(mode="json", exclude_none=False)
        if payload.get("fornecedor_id") is not None:
            payload["fornecedor_id"] = str(payload["fornecedor_id"])
        result = self._db.insert(TABLE, payload)
        return ProdutoResponse(**result)

    def atualizar(self, produto_id: UUID, dados: ProdutoUpdate) -> Optional[ProdutoResponse]:
        payload = dados.model_dump(mode="json", exclude_unset=True)
        if not payload:
            return self.buscar_por_id(produto_id)
        if payload.get("fornecedor_id") is not None:
            payload["fornecedor_id"] = str(payload["fornecedor_id"])
        result = self._db.update(TABLE, payload, filters={"id": str(produto_id)})
        return ProdutoResponse(**result) if result else None

    def deletar(self, produto_id: UUID) -> bool:
        count = self._db.delete(TABLE, filters={"id": str(produto_id)})
        return count > 0
