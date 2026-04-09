"""
Application configuration.

Loads settings from environment variables and .env file.
"""

from pathlib import Path

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    # App
    app_env: str = "development"
    app_debug: bool = True
    app_port: int = 8000

    # Warehouse connection (client's database — read-only)
    warehouse_host: str = "localhost"
    warehouse_port: int = 5432
    warehouse_db: str = "mock_warehouse"
    warehouse_user: str = "bi_user"
    warehouse_password: str = "bi_local_dev"

    # App database (internal metadata storage)
    app_db_path: str = "./app.db"

    # Anthropic API
    anthropic_api_key: str = ""

    # Scheduler
    scan_interval_minutes: int = 60

    @property
    def warehouse_url(self) -> str:
        """SQLAlchemy connection string for the client warehouse."""
        return (
            f"postgresql://{self.warehouse_user}:{self.warehouse_password}"
            f"@{self.warehouse_host}:{self.warehouse_port}/{self.warehouse_db}"
        )

    @property
    def app_db_url(self) -> str:
        """SQLAlchemy connection string for the internal app database."""
        return f"sqlite:///{self.app_db_path}"

    model_config = {
        "env_file": Path(__file__).resolve().parent.parent.parent / ".env",
        "env_file_encoding": "utf-8",
        "extra": "ignore",
    }


settings = Settings()
