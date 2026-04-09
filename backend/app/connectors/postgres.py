"""
PostgreSQL / Redshift connector.

Implements the BaseConnector interface for PostgreSQL-compatible warehouses.
Redshift is PostgreSQL-based, so this connector works for both with minimal
differences (noted in comments where applicable).
"""

from typing import Any

from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine

from app.connectors.base import BaseConnector


class PostgresConnector(BaseConnector):
    """
    Connector for PostgreSQL and Redshift warehouses.

    All operations are read-only. The connector uses SQLAlchemy for
    connection management and query execution.
    """

    def __init__(self, connection_url: str) -> None:
        """
        Initialize the connector with a connection URL.

        Args:
            connection_url: SQLAlchemy-format connection string.
                Example: postgresql://user:pass@host:5432/dbname
        """
        self._connection_url = connection_url
        self._engine: Engine | None = None

    def connect(self) -> None:
        """Create the SQLAlchemy engine and connection pool."""
        self._engine = create_engine(
            self._connection_url,
            pool_size=5,
            max_overflow=2,
            pool_timeout=30,
            pool_recycle=1800,
            echo=False,
        )

    def disconnect(self) -> None:
        """Dispose of the engine and close all connections."""
        if self._engine is not None:
            self._engine.dispose()
            self._engine = None

    def test_connection(self) -> bool:
        """
        Test the connection by running a simple query.

        Returns:
            True if SELECT 1 succeeds, False otherwise.
        """
        try:
            if self._engine is None:
                self.connect()
            with self._engine.connect() as conn:
                conn.execute(text("SELECT 1"))
            return True
        except Exception:
            return False

    def execute_query(self, query: str, params: dict | None = None) -> list[dict[str, Any]]:
        """
        Execute a read-only SQL query.

        Args:
            query: SQL query string.
            params: Optional parameters for parameterized queries.

        Returns:
            List of dicts with column names as keys.

        Raises:
            RuntimeError: If the engine is not connected.
            ValueError: If the query is not a SELECT/WITH statement.
        """
        if self._engine is None:
            raise RuntimeError("Not connected. Call connect() first.")

        # Safety check: only allow read operations
        stripped = query.strip().upper()
        if not (stripped.startswith("SELECT") or stripped.startswith("WITH")):
            raise ValueError("Only SELECT and WITH (CTE) queries are allowed.")

        with self._engine.connect() as conn:
            result = conn.execute(text(query), params or {})
            columns = list(result.keys())
            rows = result.fetchall()
            return [dict(zip(columns, row)) for row in rows]

    def get_tables(self) -> list[dict[str, Any]]:
        """
        Retrieve all user tables from information_schema.

        Excludes system schemas (pg_catalog, information_schema).

        Returns:
            List of dicts: schema, name, type, estimated_row_count.
        """
        query = """
            SELECT
                t.table_schema,
                t.table_name,
                t.table_type,
                COALESCE(s.n_live_tup, 0) AS estimated_row_count
            FROM information_schema.tables t
            LEFT JOIN pg_stat_user_tables s
                ON s.schemaname = t.table_schema
                AND s.relname = t.table_name
            WHERE t.table_schema NOT IN ('pg_catalog', 'information_schema')
            ORDER BY t.table_schema, t.table_name
        """
        return self.execute_query(query)

    def get_columns(self, table_schema: str, table_name: str) -> list[dict[str, Any]]:
        """
        Retrieve column metadata for a specific table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            List of dicts: name, data_type, is_nullable, column_default, ordinal_position.
        """
        query = """
            SELECT
                column_name,
                data_type,
                is_nullable,
                column_default,
                ordinal_position,
                character_maximum_length,
                numeric_precision,
                numeric_scale
            FROM information_schema.columns
            WHERE table_schema = :schema
              AND table_name = :table
            ORDER BY ordinal_position
        """
        return self.execute_query(query, {"schema": table_schema, "table": table_name})

    def get_primary_keys(self, table_schema: str, table_name: str) -> list[str]:
        """
        Retrieve primary key column names for a table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            List of column names forming the primary key.
        """
        query = """
            SELECT kcu.column_name
            FROM information_schema.table_constraints tc
            JOIN information_schema.key_column_usage kcu
                ON tc.constraint_name = kcu.constraint_name
                AND tc.table_schema = kcu.table_schema
            WHERE tc.constraint_type = 'PRIMARY KEY'
              AND tc.table_schema = :schema
              AND tc.table_name = :table
            ORDER BY kcu.ordinal_position
        """
        rows = self.execute_query(query, {"schema": table_schema, "table": table_name})
        return [row["column_name"] for row in rows]

    def get_foreign_keys(self, table_schema: str, table_name: str) -> list[dict[str, Any]]:
        """
        Retrieve foreign key relationships for a table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            List of dicts: constraint_name, column_name, referenced_schema,
            referenced_table, referenced_column.
        """
        query = """
            SELECT
                tc.constraint_name,
                kcu.column_name,
                ccu.table_schema AS referenced_schema,
                ccu.table_name AS referenced_table,
                ccu.column_name AS referenced_column
            FROM information_schema.table_constraints tc
            JOIN information_schema.key_column_usage kcu
                ON tc.constraint_name = kcu.constraint_name
                AND tc.table_schema = kcu.table_schema
            JOIN information_schema.constraint_column_usage ccu
                ON tc.constraint_name = ccu.constraint_name
                AND tc.table_schema = ccu.table_schema
            WHERE tc.constraint_type = 'FOREIGN KEY'
              AND tc.table_schema = :schema
              AND tc.table_name = :table
        """
        return self.execute_query(query, {"schema": table_schema, "table": table_name})

    def get_row_count(self, table_schema: str, table_name: str) -> int:
        """
        Get exact row count for a table.

        Note: For very large tables, this can be slow. Consider using
        the estimated count from get_tables() for non-critical checks.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            Exact number of rows.
        """
        # Use format string for table name since parameterized queries
        # don't support identifiers. Input is validated against information_schema
        # before reaching this point, so injection risk is controlled.
        query = f'SELECT COUNT(*) AS row_count FROM "{table_schema}"."{table_name}"'
        result = self.execute_query(query)
        return result[0]["row_count"] if result else 0

    def get_table_size_bytes(self, table_schema: str, table_name: str) -> int | None:
        """
        Get approximate table size in bytes.

        Uses pg_total_relation_size which includes indexes and TOAST data.
        Not available on all Redshift configurations.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            Size in bytes, or None if not available.
        """
        try:
            query = """
                SELECT pg_total_relation_size(:full_name) AS size_bytes
            """
            result = self.execute_query(
                query,
                {"full_name": f"{table_schema}.{table_name}"}
            )
            return result[0]["size_bytes"] if result else None
        except Exception:
            # pg_total_relation_size may not be available on Redshift
            return None
