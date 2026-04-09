# BI Insight Layer

An AI-powered tool that connects to your data warehouse, monitors data health, detects anomalies, and generates narrative insights — without moving or storing your data.

## Status

Phase 1 — MVP development (warehouse-only).

## Quick Start

### Prerequisites

- Python 3.12
- Docker & Docker Compose
- Git

### Setup

```bash
# Clone the repo
git clone git@github.com:YOUR_USERNAME/bi-insight-layer.git
cd bi-insight-layer

# Create virtual environment
python3.12 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r backend/requirements.txt

# Copy environment config
cp .env.example .env
# Edit .env with your values (Anthropic API key, etc.)

# Start the mock warehouse
docker-compose up -d

# Run the backend
cd backend
uvicorn app.main:app --reload --port 8000
```

### Mock Warehouse

The Docker Compose file starts a PostgreSQL instance pre-loaded with a mock e-commerce warehouse containing:

- **Dimension tables:** categories, regions, customers, products
- **Fact tables:** orders, order_items, page_views
- **Intentional data quality issues** (for testing detection)
- **Intentional anomalies** (for testing anomaly detection)

## Architecture

See `bi_insight_layer_spec.docx` for the full product specification and architecture diagram.

## Project Structure

```
bi-insight-layer/
├── backend/
│   ├── app/
│   │   ├── main.py              # FastAPI entry point
│   │   ├── config.py            # Settings, env vars
│   │   ├── models/              # SQLAlchemy models (app DB)
│   │   ├── connectors/          # Warehouse connection layer
│   │   ├── scanner/             # Schema scanning, metadata
│   │   ├── analyzer/            # Quality checks, anomaly, forecast
│   │   ├── narrative/           # LLM integration, report generation
│   │   ├── scheduler/           # Scheduled scans, checks
│   │   ├── api/                 # API route definitions
│   │   └── services/            # Business logic layer
│   ├── tests/
│   ├── alembic/                 # DB migrations
│   └── requirements.txt
├── frontend/                    # React app (later)
├── mock_data/                   # SQL scripts for test database
├── .env.example
├── .gitignore
├── docker-compose.yml
└── README.md
```
