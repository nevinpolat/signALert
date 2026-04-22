FROM python:3.11-slim

# Install uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

WORKDIR /app

# Copy dependency files first for layer caching
COPY pyproject.toml uv.lock ./

# Install dependencies into the container
RUN uv sync --frozen

# Copy the rest of the dashboard code
COPY . .

# Expose Streamlit's default port
EXPOSE 8501

# Run Streamlit using the uv virtual environment
CMD ["uv", "run", "streamlit", "run", "app.py", "--server.port=8501", "--server.address=0.0.0.0"]