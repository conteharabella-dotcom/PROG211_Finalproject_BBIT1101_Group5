from config import DB_CONFIG
from db import Database
from security import PasswordHasher

STAFF_NUMBER = "OFF-002"          # OFF-010 admin, OFF-001 supervisor, OFF-002 reviewer ...
NEW_PASSWORD = "Permit2026"    # at least 8 characters, letters AND numbers

try:
    PasswordHasher.check_strength(NEW_PASSWORD)
    ok = True
except ValueError as error:
    print("Password not strong enough:", error)
    ok = False

if ok:
    db = Database(DB_CONFIG).connect()
    found = db.fetch_value("SELECT COUNT(*) FROM officers WHERE staff_number = %s", (STAFF_NUMBER,))
    if not found:
        print("No officer with staff number", STAFF_NUMBER)
    else:
        db.execute("UPDATE officers SET password_hash = %s, must_change_password = FALSE "
                   "WHERE staff_number = %s",
                   (PasswordHasher.hash(NEW_PASSWORD), STAFF_NUMBER))
        db.commit()
        print(f"Password updated for {STAFF_NUMBER}. You can now log in with it.")
    db.close()