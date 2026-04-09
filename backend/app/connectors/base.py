"""
Abstract base connector.

Defines the interface that all warehouse connectors must implement.
Each connector handles a specific warehouse type (Postgres, BigQuery, etc.)
but exposes the same set of methods to the rest of the application.
"""

from abc import ABC, abstractmethod
from typing import Any


class BaseConnector(ABC):
    """
    Abstract interface for warehouse connections.

    All methods are read-only. The tool never writes to client warehouses.
    """

    @abstractmethod
    def connect(self) -> None:
        """Establish a connection to the warehouse."""
        pass

    @abstractmethod
    def disconnect(self) -> None:
        """Close the connection to the warehouse."""
        pass

    @abstractmethod
    def test_connection(self) -> bool:
        """
        Test whether the connection is valid and accessible.

        Returns:
            True if the connection is successful, False otherwise.
        """
        pass

    @abstractmethod
    def execute_query(self, query: str, params: dict | None = None) -> list[dict[str, Any]]:
        """
        Execute a read-only SQL query and return results as a list of dicts.

        Args:
            query: SQL query string. Must be a SELECT statement.
            params: Optional query parameters for parameterized queries.

        Returns:
            List of dictionaries, one per row, with column names as keys.
        """
        pass

    @abstractmethod
    def get_tables(self) -> list[dict[str, Any]]:
        """
        Retrieve all tables in the warehouse.

        Returns:
            List of dicts with table metadata (schema, name, type, row count estimate).
        """
        pass

    @abstractmethod
    def get_columns(self, table_schema: str, table_name: str) -> list[dict[str, Any]]:
        """
        Retrieve all columns for a specific table.

        Args:
            table_schema: Schema name (e.g., 'public').
            table_name: Table name.

        Returns:
            List of dicts with column metadata (name, type, nullable, default, position).
        """
        pass

    @abstractmethod
    def get_primary_keys(self, table_schema: str, table_name: str) -> list[str]:
        """
        Retrieve primary key columns for a specific table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            List of column names that form the primary key.
        """
        pass

    @abstractmethod
    def get_foreign_keys(self, table_schema: str, table_name: str) -> list[dict[str, Any]]:
        """
        Retrieve foreign key relationships for a specific table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            List of dicts describing foreign key relationships
            (constraint_name, column, referenced_schema, referenced_table, referenced_column).
        """
        pass

    @abstractmethod
    def get_row_count(self, table_schema: str, table_name: str) -> int:
        """
        Get the exact row count for a table.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            Number of rows.
        """
        pass

    @abstractmethod
    def get_table_size_bytes(self, table_schema: str, table_name: str) -> int | None:
        """
        Get the approximate size of a table in bytes.

        Args:
            table_schema: Schema name.
            table_name: Table name.

        Returns:
            Size in bytes, or None if not available.
        """
        pass
