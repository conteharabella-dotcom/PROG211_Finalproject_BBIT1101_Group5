"""
security.py
-----------
class PasswordHasher - turns passwords into SAFE hashes, so the database
never stores a real password.

How it works (PBKDF2, a standard used by banks and web frameworks):
    1. a random "salt" is created for each password
    2. password + salt are mixed 120,000 times with SHA-256
    3. we store:   pbkdf2_sha256$120000$<salt>$<hash>

To check a login we repeat the same steps with the typed password and
compare the results. Nobody - not even the admin - can read a password back.

Only Python's built-in libraries are used (hashlib, hmac, secrets).
"""

import hashlib
import hmac
import secrets
import string


class PasswordHasher:

    ALGORITHM = "pbkdf2_sha256"
    ITERATIONS = 120_000
    MIN_LENGTH = 8

    @classmethod
    def hash(cls, password):
        """Return a storable hash for a new password."""
        salt = secrets.token_hex(16)                    # 32 random characters
        digest = cls._digest(password, salt, cls.ITERATIONS)
        return f"{cls.ALGORITHM}${cls.ITERATIONS}${salt}${digest}"

    @classmethod
    def verify(cls, password, stored_hash):
        """True if the typed password matches the stored hash."""
        try:
            algorithm, iterations, salt, digest = (stored_hash or "").split("$")
        except ValueError:
            return False                                # missing or damaged hash
        if algorithm != cls.ALGORITHM:
            return False
        check = cls._digest(password or "", salt, int(iterations))
        return hmac.compare_digest(check, digest)       # safe comparison

    @staticmethod
    def _digest(password, salt, iterations):
        return hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"),
                                   salt.encode("utf-8"), iterations).hex()

    @classmethod
    def check_strength(cls, password):
        """Raise ValueError if a new password is too weak."""
        if len(password) < cls.MIN_LENGTH:
            raise ValueError(f"Password must be at least {cls.MIN_LENGTH} characters.")
        if not any(ch.isalpha() for ch in password) or not any(ch.isdigit() for ch in password):
            raise ValueError("Password must contain both letters and numbers.")

    @staticmethod
    def temporary_password():
        """A random 10-character password for a new officer, e.g. 'k7Rm2Qx9Ta'."""
        alphabet = string.ascii_letters + string.digits
        while True:
            password = "".join(secrets.choice(alphabet) for _ in range(10))
            if any(c.isalpha() for c in password) and any(c.isdigit() for c in password):
                return password
