from uuid import UUID
from decimal import Decimal
from typing import Optional
from pydantic import BaseModel, Field, model_validator
from datetime import datetime


class ProdutoCreate(BaseModel):
    sku: str = Field(..., min_length=1, max_length=100)
    nome: str = Field(..., min_length=1, max_length=255)
    descricao: Optional[str] = None
    unidade_medida: str = Field(default="UN", max_length=10)
    preco_custo: Optional[Decimal] = Field(default=None, ge=0)
    preco_venda: Optional[Decimal] = Field(default=None, ge=0)
    estoque_minimo: Decimal = Field(default=Decimal("0"), ge=0)
    estoque_maximo: Optional[Decimal] = Field(default=None, ge=0)
    fornecedor_id: Optional[UUID] = None
    categoria: Optional[str] = Field(default=None, max_length=100)
    ativo: bool = True

    @model_validator(mode="after")
    def validar_estoque_maximo(self) -> "ProdutoCreate":
        if (
            self.estoque_maximo is not None
            and self.estoque_maximo < self.estoque_minimo
        ):
            raise ValueError("estoque_maximo deve ser >= estoque_minimo")
        return self


class ProdutoUpdate(BaseModel):
    nome: Optional[str] = Field(default=None, min_length=1, max_length=255)
    descricao: Optional[str] = None
    unidade_medida: Optional[str] = Field(default=None, max_length=10)
    preco_custo: Optional[Decimal] = Field(default=None, ge=0)
    preco_venda: Optional[Decimal] = Field(default=None, ge=0)
    estoque_minimo: Optional[Decimal] = Field(default=None, ge=0)
    estoque_maximo: Optional[Decimal] = Field(default=None, ge=0)
    fornecedor_id: Optional[UUID] = None
    categoria: Optional[str] = Field(default=None, max_length=100)
    ativo: Optional[bool] = None


class ProdutoResponse(BaseModel):
    id: UUID
    sku: str
    nome: str
    descricao: Optional[str]
    unidade_medida: str
    preco_custo: Optional[Decimal]
    preco_venda: Optional[Decimal]
    estoque_minimo: Decimal
    estoque_maximo: Optional[Decimal]
    fornecedor_id: Optional[UUID]
    categoria: Optional[str]
    ativo: bool
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
