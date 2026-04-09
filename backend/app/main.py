"""
BI Insight Layer — FastAPI application entry point.

This is the main application file that creates the FastAPI app,
registers routes, and manages the application lifecycle.
"""

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.connectors import PostgresConnector


# ---------------------------------------------------------------------------
# Application state: holds the warehouse connector instance
# ---------------------------------------------------------------------------
warehouse_connector: PostgresConnector | None = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    """
    Manage application startup and shutdown.

    On startup: connect to the warehouse.
    On shutdown: disconnect cleanly.
    """
    global warehouse_connector

    # Startup
    warehouse_connector = PostgresConnector(settings.warehouse_url)
    warehouse_connector.connect()

    if warehouse_connector.test_connection():
        print(f"Connected to warehouse: {settings.warehouse_host}:{settings.warehouse_port}/{settings.warehouse_db}")
    else:
        print("WARNING: Could not connect to warehouse. Check your configuration.")

    yield

    # Shutdown
    if warehouse_connector is not None:
        warehouse_connector.disconnect()
        print("Disconnected from warehouse.")


# ---------------------------------------------------------------------------
# Create the FastAPI application
# ---------------------------------------------------------------------------
app = FastAPI(
    title="BI Insight Layer",
    description="AI-powered data warehouse monitoring, quality checks, and narrative insights.",
    version="0.1.0",
    lifespan=lifespan,
)

# CORS middleware for frontend access
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],  # React dev server
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# Health check endpoint
# ---------------------------------------------------------------------------
@app.get("/health")
def health_check():
    """Basic health check endpoint."""
    warehouse_ok = False
    if warehouse_connector is not None:
        warehouse_ok = warehouse_connector.test_connection()

    return {
        "status": "ok",
        "warehouse_connected": warehouse_ok,
        "environment": settings.app_env,
    }


# ---------------------------------------------------------------------------
# Temporary: test endpoint to verify warehouse connection
# ---------------------------------------------------------------------------
@app.get("/debug/tables")
def list_tables():
    """
    List all tables in the connected warehouse.

    This is a debug endpoint for development. It will be replaced
    by the proper scanner API later.
    """
    if warehouse_connector is None:
        return {"error": "Warehouse not connected"}

    tables = warehouse_connector.get_tables()
    return {
        "table_count": len(tables),
        "tables": tables,
    }


@app.get("/debug/columns/{table_name}")
def list_columns(table_name: str, schema: str = "public"):
    """
    List columns for a specific table.

    Debug endpoint for development.
    """
    if warehouse_connector is None:
        return {"error": "Warehouse not connected"}

    columns = warehouse_connector.get_columns(schema, table_name)
    primary_keys = warehouse_connector.get_primary_keys(schema, table_name)
    foreign_keys = warehouse_connector.get_foreign_keys(schema, table_name)

    return {
        "schema": schema,
        "table": table_name,
        "column_count": len(columns),
        "columns": columns,
        "primary_keys": primary_keys,
        "foreign_keys": foreign_keys,
    }
