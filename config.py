"""
config.py
---------
Database connection settings.

YOUR PASSWORD DOES NOT GO IN THIS FILE (this file is uploaded to GitHub).
Instead, create a file called  local_settings.py  next to this one,
containing one line:

    DB_PASSWORD = "your_real_password"

local_settings.py is listed in .gitignore, so it is never uploaded.
Each group member creates their own copy on their own computer.
(Setting an environment variable called DB_PASSWORD also works.)
"""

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
