"""
db.py
-----
class Database - the ONLY place in the program that talks to PostgreSQL.

Everything else (managers, GUI) calls these simple methods:
    fetch_all(sql, params)   -> list of rows (each row is a dictionary)
    fetch_one(sql, params)   -> one row (dictionary) or None
    execute(sql, params)     -> number of rows changed
    transaction()            -> group several statements: all succeed or none

SAFETY: we NEVER build SQL by joining strings with user input.
We always use %s placeholders and pass the values separately, e.g.
    db.fetch_one("SELECT * FROM permits WHERE permit_number = %s", (number,))
psycopg2 then sends the values safely, which prevents SQL injection.
"""

from contextlib import contextmanager

import psycopg2
import psycopg2.extras


class DatabaseError(Exception):
    """A short, readable error message to show the user."""


class Database:

    def __init__(self, config, auto_commit=True):
        """
        config      : dictionary from config.py
        auto_commit : True  = save every change immediately (normal use)
                      False = keep changes until commit()/rollback() (demo/tests)
        """
        self.__config = config               # private: holds the password
        self.__auto_commit = auto_commit
        self.__in_transaction = False
        self.__connection = None

    # ---------- open / close ----------
    def connect(self):
        try:
            self.__connection = psycopg2.connect(**self.__config)
        except psycopg2.OperationalError as error:
            raise DatabaseError(
                "Could not connect to PostgreSQL. Check that the server is running "
                "and your password is in local_settings.py (see config.py).\n" + str(error).strip())
        return self

    def close(self):
        if self.__connection is not None:
            self.__connection.close()
            self.__connection = None

    @property
    def is_connected(self):
        return self.__connection is not None

    # "with Database(...) as db:" opens and closes the connection for us
    def __enter__(self):
        return self.connect()

    def __exit__(self, exc_type, exc_value, traceback):
        self.close()

    # ---------- the core method ----------
    def __run(self, sql, params=None):
        """
        Runs ONE statement and returns (rows, rowcount).

        Each statement is wrapped in a SAVEPOINT. If it fails, only that
        statement is undone and the connection stays usable - otherwise
        PostgreSQL would refuse every later statement in the transaction.
        """
        if self.__connection is None:
            raise DatabaseError("Not connected to the database. Call connect() first.")

        cursor = self.__connection.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
        try:
            cursor.execute("SAVEPOINT before_statement")
            try:
                cursor.execute(sql, params)
                rows = cursor.fetchall() if cursor.description else []
                row_count = cursor.rowcount
                cursor.execute("RELEASE SAVEPOINT before_statement")
            except psycopg2.Error as error:
                cursor.execute("ROLLBACK TO SAVEPOINT before_statement")
                raise DatabaseError(Database.friendly_message(error)) from error

            if self.__auto_commit and not self.__in_transaction:
                self.__connection.commit()
            return rows, row_count
        finally:
            cursor.close()

    # ---------- simple methods used by the rest of the program ----------
    def fetch_all(self, sql, params=None):
        rows, _ = self.__run(sql, params)
        return rows

    def fetch_one(self, sql, params=None):
        rows, _ = self.__run(sql, params)
        return rows[0] if rows else None

    def fetch_value(self, sql, params=None):
        """Returns the first column of the first row, e.g. a COUNT(*)."""
        row = self.fetch_one(sql, params)
        return next(iter(row.values())) if row else None

    def set_session_officer(self, officer_id):
        """
        Tells PostgreSQL which officer is logged in (for this connection).
        Triggers read it with fn_current_officer() to check roles and to
        write the audit log.
        """
        self.fetch_one("SELECT set_config('app.officer_id', %s, false)",
                       ("" if officer_id is None else str(officer_id),))

    def execute(self, sql, params=None):
        _, row_count = self.__run(sql, params)
        return row_count

    # ---------- transactions ----------
    @contextmanager
    def transaction(self):
        """
        Use like this:
            with db.transaction():
                db.execute(...)
                db.execute(...)
        If ANY statement fails, ALL of them are rolled back (BEGIN/ROLLBACK).
        If all succeed, they are saved together (COMMIT).
        """
        self.__in_transaction = True
        cursor = self.__connection.cursor()
        cursor.execute("SAVEPOINT before_transaction")       # the "BEGIN" point
        try:
            yield self
            cursor.execute("RELEASE SAVEPOINT before_transaction")
            if self.__auto_commit:
                self.__connection.commit()                    # COMMIT
        except Exception:
            cursor.execute("ROLLBACK TO SAVEPOINT before_transaction")   # ROLLBACK
            if self.__auto_commit:
                self.__connection.rollback()
            raise
        finally:
            self.__in_transaction = False
            cursor.close()

    def commit(self):
        self.__connection.commit()

    def rollback(self):
        self.__connection.rollback()

    # ---------- helper ----------
    @staticmethod
    def friendly_message(error):
        """Turns a long PostgreSQL error into one readable line."""
        diag = getattr(error, "diag", None)
        message = getattr(diag, "message_primary", None) or str(error)
        return message.strip().splitlines()[0]
