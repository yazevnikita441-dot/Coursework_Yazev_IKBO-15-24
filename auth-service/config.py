"""
Configuration utilities for reading environment variables and Docker secrets
"""
import os
from typing import Optional


def read_secret(env_var: str, file_var: Optional[str] = None) -> str:
    """
    Read secret from environment variable or Docker secret file.
    
    Args:
        env_var: Environment variable name
        file_var: Optional file path (usually /run/secrets/<secret_name>)
    
    Returns:
        Secret value as string
    """
    # First try to read from file if file_var is provided
    if file_var and os.path.exists(file_var):
        with open(file_var, 'r') as f:
            return f.read().strip()
    
    # Fallback to environment variable
    return os.getenv(env_var, '')


def get_db_config() -> dict:
    """Get database configuration from environment or secrets"""
    return {
        'host': os.getenv('AUTH_DB_HOST', 'postgres'),
        'port': int(os.getenv('AUTH_DB_PORT', '5432')),
        'user': read_secret('AUTH_DB_USER', os.getenv('AUTH_DB_USER_FILE')),
        'password': read_secret('AUTH_DB_PASSWORD', os.getenv('AUTH_DB_PASSWORD_FILE')),
        'database': os.getenv('AUTH_DB_NAME', 'ticket_db'),
    }


def get_redis_url() -> str:
    """Get Redis URL from environment or secrets"""
    redis_password = read_secret('REDIS_PASSWORD', os.getenv('REDIS_PASSWORD_FILE'))
    if redis_password:
        redis_host = os.getenv('REDIS_HOST', 'redis')
        redis_port = os.getenv('REDIS_PORT', '6379')
        return f"redis://:{redis_password}@{redis_host}:{redis_port}/0"
    return os.getenv('REDIS_URL', 'redis://redis:6379/0')


def get_jwt_secret() -> str:
    """Get JWT secret from environment or secrets"""
    return read_secret('JWT_SECRET', os.getenv('JWT_SECRET_FILE'))

