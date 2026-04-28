from typing import Any, Optional, TypeVar, Generic
from supabase import create_client, Client
from postgrest.exceptions import APIError
import logging

from app.core.config import get_settings

logger = logging.getLogger(__name__)

_supabase_client: Optional[Client] = None

T = TypeVar("T")


class SupabaseException(Exception):
    """Exceção base para erros do Supabase"""
    pass


class SupabaseConnectionError(SupabaseException):
    """Erro na conexão com Supabase"""
    pass


class SupabaseQueryError(SupabaseException):
    """Erro na execução de query"""
    pass


class SupabaseClient:
    """Cliente reutilizável para Supabase com tratamento de falhas"""

    def __init__(self, client: Client):
        self._client = client

    @staticmethod
    def initialize() -> "SupabaseClient":
        """Inicializa e retorna instância singleton do cliente"""
        global _supabase_client
        try:
            if _supabase_client is None:
                settings = get_settings()
                _supabase_client = create_client(
                    settings.SUPABASE_URL,
                    settings.SUPABASE_KEY,
                )
                logger.info("Cliente Supabase inicializado com sucesso")
            return SupabaseClient(_supabase_client)
        except Exception as e:
            logger.error(f"Erro ao inicializar cliente Supabase: {str(e)}")
            raise SupabaseConnectionError(f"Falha ao conectar ao Supabase: {str(e)}")

    def insert(self, table: str, data: dict) -> dict:
        """
        Insere dados em uma tabela

        Args:
            table: Nome da tabela
            data: Dicionário com os dados a inserir

        Returns:
            Dicionário com os dados inseridos

        Raises:
            SupabaseQueryError: Erro na inserção
        """
        try:
            result = self._client.table(table).insert(data).execute()
            if result.data:
                logger.debug(f"Dados inseridos em {table}")
                return result.data[0] if isinstance(result.data, list) else result.data
            raise SupabaseQueryError(f"Nenhum dado foi inserido em {table}")
        except APIError as e:
            logger.error(f"Erro ao inserir em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao inserir em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao inserir em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao inserir: {str(e)}")

    def insert_batch(self, table: str, data_list: list[dict]) -> list[dict]:
        """
        Insere múltiplos registros em uma tabela

        Args:
            table: Nome da tabela
            data_list: Lista de dicionários com dados

        Returns:
            Lista com os dados inseridos

        Raises:
            SupabaseQueryError: Erro na inserção
        """
        try:
            result = self._client.table(table).insert(data_list).execute()
            if result.data:
                logger.debug(f"{len(result.data)} registros inseridos em {table}")
                return result.data
            raise SupabaseQueryError(f"Nenhum dado foi inserido em {table}")
        except APIError as e:
            logger.error(f"Erro ao inserir em lote em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao inserir em lote em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao inserir em lote: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao inserir em lote: {str(e)}")

    def select(
        self,
        table: str,
        columns: str = "*",
        filters: Optional[dict[str, Any]] = None,
        order_by: Optional[str] = None,
        limit: Optional[int] = None,
        offset: int = 0,
    ) -> list[dict]:
        """
        Consulta dados de uma tabela

        Args:
            table: Nome da tabela
            columns: Colunas a selecionar (padrão: "*")
            filters: Dicionário com filtros {coluna: valor}
            order_by: Campo para ordenar
            limit: Número máximo de registros
            offset: Deslocamento para paginação

        Returns:
            Lista com os registros encontrados

        Raises:
            SupabaseQueryError: Erro na consulta
        """
        try:
            query = self._client.table(table).select(columns)

            if filters:
                for col, val in filters.items():
                    query = query.eq(col, val)

            if order_by:
                query = query.order(order_by)

            if limit:
                query = query.limit(limit)

            if offset > 0:
                query = query.offset(offset)

            result = query.execute()
            logger.debug(f"Consulta realizada em {table}: {len(result.data)} registros")
            return result.data
        except APIError as e:
            logger.error(f"Erro ao consultar {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao consultar {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao consultar {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao consultar: {str(e)}")

    def select_one(
        self,
        table: str,
        filters: dict[str, Any],
        columns: str = "*",
    ) -> Optional[dict]:
        """
        Consulta um único registro

        Args:
            table: Nome da tabela
            filters: Dicionário com filtros {coluna: valor}
            columns: Colunas a selecionar (padrão: "*")

        Returns:
            Dicionário com o registro ou None se não encontrado

        Raises:
            SupabaseQueryError: Erro na consulta
        """
        try:
            query = self._client.table(table).select(columns)

            for col, val in filters.items():
                query = query.eq(col, val)

            result = query.maybe_single().execute()
            logger.debug(f"Consulta unitária em {table}: registro encontrado={result.data is not None}")
            return result.data
        except APIError as e:
            logger.error(f"Erro ao consultar registro em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao consultar em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao consultar em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao consultar: {str(e)}")

    def update(self, table: str, data: dict, filters: dict[str, Any]) -> dict:
        """
        Atualiza dados em uma tabela

        Args:
            table: Nome da tabela
            data: Dicionário com dados a atualizar
            filters: Dicionário com filtros {coluna: valor}

        Returns:
            Dicionário com o registro atualizado

        Raises:
            SupabaseQueryError: Erro na atualização
        """
        try:
            query = self._client.table(table).update(data)

            for col, val in filters.items():
                query = query.eq(col, val)

            result = query.execute()
            if result.data:
                logger.debug(f"Registro atualizado em {table}")
                return result.data[0] if isinstance(result.data, list) else result.data
            raise SupabaseQueryError(f"Nenhum registro foi atualizado em {table}")
        except APIError as e:
            logger.error(f"Erro ao atualizar em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao atualizar em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao atualizar: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao atualizar: {str(e)}")

    def delete(self, table: str, filters: dict[str, Any]) -> int:
        """
        Deleta registros de uma tabela

        Args:
            table: Nome da tabela
            filters: Dicionário com filtros {coluna: valor}

        Returns:
            Número de registros deletados

        Raises:
            SupabaseQueryError: Erro na deleção
        """
        try:
            query = self._client.table(table).delete()

            for col, val in filters.items():
                query = query.eq(col, val)

            result = query.execute()
            count = len(result.data) if result.data else 0
            logger.debug(f"{count} registro(s) deletado(s) em {table}")
            return count
        except APIError as e:
            logger.error(f"Erro ao deletar em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao deletar em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao deletar: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao deletar: {str(e)}")

    def count(self, table: str, filters: Optional[dict[str, Any]] = None) -> int:
        """
        Conta registros em uma tabela

        Args:
            table: Nome da tabela
            filters: Dicionário com filtros {coluna: valor}

        Returns:
            Número de registros

        Raises:
            SupabaseQueryError: Erro na contagem
        """
        try:
            query = self._client.table(table).select("*", count="exact")

            if filters:
                for col, val in filters.items():
                    query = query.eq(col, val)

            result = query.execute()
            count = result.count or 0
            logger.debug(f"Contagem em {table}: {count} registros")
            return count
        except APIError as e:
            logger.error(f"Erro ao contar em {table}: {str(e)}")
            raise SupabaseQueryError(f"Erro ao contar em {table}: {str(e)}")
        except Exception as e:
            logger.error(f"Erro inesperado ao contar: {str(e)}")
            raise SupabaseQueryError(f"Erro inesperado ao contar: {str(e)}")


def get_supabase() -> SupabaseClient:
    """Factory function para obter o cliente Supabase"""
    return SupabaseClient.initialize()
