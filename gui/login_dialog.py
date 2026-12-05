"""
login_dialog.py
---------------
LoginDialog          - staff number + password (checked against the PBKDF2 hash)
ChangePasswordDialog - used at first login, and from the status bar

If a new officer logs in with a temporary password, they MUST choose a
new one before the main window opens.
"""

from PyQt6.QtWidgets import (QDialog, QFormLayout, QLabel, QLineEdit,
                             QPushButton, QVBoxLayout)

from db import DatabaseError
from managers import AccessDenied


def _password_box(placeholder=""):
    box = QLineEdit()
    box.setEchoMode(QLineEdit.EchoMode.Password)          # shows dots, not letters
    box.setPlaceholderText(placeholder)
    return box


class LoginDialog(QDialog):

    MAX_ATTEMPTS = 5

    def __init__(self, context):
        super().__init__()
        self.context = context
        self.officer = None                       # filled in after a good login
        self.attempts = 0

        self.setWindowTitle("Digital Permit & License Management System - Login")
        self.setMinimumWidth(440)

        layout = QVBoxLayout(self)
        title = QLabel("Officer Login")
        title.setObjectName("pageTitle")
        layout.addWidget(title)

        hint = QLabel("Enter your staff number and your own password.")
        hint.setObjectName("hint")
        hint.setWordWrap(True)
        layout.addWidget(hint)

        form = QFormLayout()
        self.staff_number_box = QLineEdit()
        self.staff_number_box.setPlaceholderText("e.g. OFF-010")
        self.password_box = _password_box("Password")
        form.addRow("&Staff number:", self.staff_number_box)   # Alt+S jumps here
        form.addRow("&Password:", self.password_box)
        layout.addLayout(form)

        self.message = QLabel("")
        self.message.setStyleSheet("color: #B3261E;")
        self.message.setWordWrap(True)
        layout.addWidget(self.message)

        login_button = QPushButton("Log in")
        login_button.setDefault(True)            # pressing Enter clicks it
        login_button.clicked.connect(self.try_login)
        layout.addWidget(login_button)

        self.staff_number_box.returnPressed.connect(self.password_box.setFocus)
        self.password_box.returnPressed.connect(self.try_login)

    def try_login(self):
        if self.attempts >= self.MAX_ATTEMPTS:
            self.message.setText("Too many failed attempts. Close the app and try again later.")
            return
        try:
            officer = self.context.officers.authenticate(self.staff_number_box.text(),
                                                         self.password_box.text())
        except (AccessDenied, DatabaseError) as error:
            self.attempts += 1
            self.password_box.clear()
            left = self.MAX_ATTEMPTS - self.attempts
            self.message.setText(f"{error}  ({left} attempt(s) left)")
            return

        # a new officer must replace the temporary password first
        if officer.must_change_password:
            dialog = ChangePasswordDialog(self.context, officer, first_login=True,
                                          current_password=self.password_box.text())
            if not dialog.exec():
                self.message.setText("You must choose a new password before continuing.")
                return
        self.officer = officer
        self.accept()                            # closes the dialog with "OK"


class ChangePasswordDialog(QDialog):

    def __init__(self, context, officer, first_login=False, current_password=None):
        super().__init__()
        self.context = context
        self.officer = officer
        self.setWindowTitle("Change password")
        self.setMinimumWidth(420)

        layout = QVBoxLayout(self)
        text = ("Welcome! Please replace your temporary password." if first_login
                else "Choose a new password.")
        layout.addWidget(QLabel(f"<b>{text}</b><br>At least 8 characters, with letters and numbers."))

        form = QFormLayout()
        self.old_box = _password_box()
        if current_password:                      # first login: we already know it
            self.old_box.setText(current_password)
            self.old_box.setEnabled(False)
        self.new_box = _password_box()
        self.repeat_box = _password_box()
        form.addRow("Current password:", self.old_box)
        form.addRow("New password:", self.new_box)
        form.addRow("Repeat new password:", self.repeat_box)
        layout.addLayout(form)

        self.message = QLabel("")
        self.message.setStyleSheet("color: #B3261E;")
        self.message.setWordWrap(True)
        layout.addWidget(self.message)

        save = QPushButton("Save new password")
        save.clicked.connect(self.save)
        layout.addWidget(save)

    def save(self):
        if self.new_box.text() != self.repeat_box.text():
            self.message.setText("The two new passwords do not match.")
            return
        try:
            self.context.officers.change_password(self.officer, self.old_box.text(),
                                                  self.new_box.text())
        except (AccessDenied, ValueError, DatabaseError) as error:
            self.message.setText(str(error))
            return
        self.accept()
