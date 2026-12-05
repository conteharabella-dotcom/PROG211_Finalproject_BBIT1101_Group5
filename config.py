import os

try:
    from local_settings import DB_PASSWORD as LOCAL_PASSWORD   # private file, not on GitHub
except ImportError:
    LOCAL_PASSWORD = None

DB_CONFIG = {
    "host":     os.getenv("DB_HOST", "localhost"),
    "port":     int(os.getenv("DB_PORT", "5432")),
    "dbname":   os.getenv("DB_NAME", "permit_system_db"),
    "user":     os.getenv("DB_USER", "postgres"),
    "password": os.getenv("DB_PASSWORD") or LOCAL_PASSWORD or "",
}
