"""
main.py
-------
START THE APP HERE:      py main.py

Steps:
  1. connect to PostgreSQL (settings in config.py / local_settings.py)
  2. load all data into the managers
  3. show the login window (staff number + password)
  4. open the main window - its menu and buttons depend on the ROLE
  5. if the officer clicks "Log out", go back to step 3
"""

import sys

from PyQt6.QtWidgets import QApplication, QMessageBox

from config import DB_CONFIG
from db import Database, DatabaseError
from gui.context import AppContext
from gui.login_dialog import LoginDialog
from gui.main_window import MainWindow
from gui.style import STYLE_SHEET


def main():
    app = QApplication(sys.argv)
    app.setStyleSheet(STYLE_SHEET)

    # 1. connect
    db = Database(DB_CONFIG)
    try:
        db.connect()
    except DatabaseError as error:
        QMessageBox.critical(None, "Database connection failed", str(error))
        return 1

    # 2. load data
    context = AppContext(db)
    try:
        context.reload_all()
    except DatabaseError as error:
        QMessageBox.critical(None, "Could not load data",
                             f"{error}\n\nDid you run 01, 02 and 03 in pgAdmin?")
        db.close()
        return 1

    exit_code = 0
    while True:
        # 3. log in
        login = LoginDialog(context)
        if not login.exec():                    # the user closed the login window
            break
        context.reload_all()                    # pick up any changes since start-up
        context.current_officer = context.officers.get(login.officer.officer_id)

        # 4. main window (menu depends on the role)
        window = MainWindow(context)
        window.show()
        exit_code = app.exec()                  # runs until the window is closed

        # 5. "Log out" -> show the login again; closing the window -> quit
        if not window.logged_out:
            break

    db.close()
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
