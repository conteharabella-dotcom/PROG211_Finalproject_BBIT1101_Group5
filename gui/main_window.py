"""
main_window.py
--------------
The main window: a green menu on the left and the pages on the right.

    QListWidget (menu)   ->   QStackedWidget (shows one page at a time)

The MENU DEPENDS ON THE ROLE. Each page has the permission it needs
(None = everyone). A reviewer never even sees the admin pages.

    Page                   Needs
    ---------------------  -----------------
    Dashboard ... Verify   (everyone)
    Permit Types & Fees    MANAGE_FEES       (admin)
    Officers & Roles       MANAGE_OFFICERS   (admin)
    Audit Log              VIEW_AUDIT_LOG    (admin)

When the user clicks a menu item, we show that page and call its
refresh() method. Every page has refresh() because they all inherit from
BasePage - so this code does not need to know which page it is
(polymorphism again).
"""

from PyQt6.QtWidgets import (QHBoxLayout, QLabel, QListWidget, QMainWindow,
                             QStackedWidget, QWidget)

from gui.applicants_page import ApplicantsPage
from gui.applications_page import ApplicationsPage
from gui.audit_page import AuditPage
from gui.dashboard_page import DashboardPage
from gui.fees_page import FeesPage
from gui.login_dialog import ChangePasswordDialog
from gui.officers_page import OfficersPage
from gui.payments_page import PaymentsPage
from gui.permits_page import PermitsPage
from gui.verify_page import VerifyPage
from gui.widgets import make_button, show_error, show_info


class MainWindow(QMainWindow):

    # (menu name, page class, permission needed)  - a TUPLE of TUPLES
    PAGES = (
        ("Dashboard",           DashboardPage,    None),
        ("Applicants",          ApplicantsPage,   None),
        ("Applications",        ApplicationsPage, None),
        ("Payments",            PaymentsPage,     None),
        ("Permits",             PermitsPage,      None),
        ("Verify Permit",       VerifyPage,       None),
        ("Permit Types & Fees", FeesPage,         "MANAGE_FEES"),
        ("Officers & Roles",    OfficersPage,     "MANAGE_OFFICERS"),
        ("Audit Log",           AuditPage,        "VIEW_AUDIT_LOG"),
    )

    ROLE_COLOURS = {"REVIEWER": "#0B5CA8", "SUPERVISOR": "#B26A00", "ADMIN": "#B3261E"}

    def __init__(self, context):
        super().__init__()
        self.context = context
        self.logged_out = False                   # main.py checks this to show the login again
        officer = context.current_officer
        self.setWindowTitle("Digital Permit & License Management System - Sierra Leone")
        self.resize(1360, 800)

        # only the pages this role may open 
        self.pages = [(name, page_class(context)) for name, page_class, permission in self.PAGES
                      if permission is None or context.can(permission)]

        self.navigation = QListWidget()
        self.navigation.setObjectName("navigation")
        self.navigation.setFixedWidth(200)
        self.stack = QStackedWidget()
        for name, page in self.pages:
            self.navigation.addItem(name)
            self.stack.addWidget(page)
        self.navigation.currentRowChanged.connect(self.open_page)

        central = QWidget()
        layout = QHBoxLayout(central)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.setSpacing(0)
        layout.addWidget(self.navigation)
        layout.addWidget(self.stack)
        self.setCentralWidget(central)

        # status bar: role badge + buttons 
        badge = QLabel(f" {officer.role} ")
        badge.setStyleSheet(f"background: {self.ROLE_COLOURS[officer.role]}; color: white; "
                            "font-weight: bold; border-radius: 4px; padding: 2px 6px;")
        self.statusBar().addWidget(badge)
        self.statusBar().addWidget(QLabel(
            f"{officer.full_name} ({officer.staff_number}) - {context.scope_label()}"))

        password_button = make_button("Change password", "Choose a new password", style="secondary")
        refresh_button = make_button("Refresh data", "Reload everything from the database (F5)",
                                     style="secondary", shortcut="F5")
        logout_button = make_button("Log out", "Log out and return to the login screen", style="danger")
        password_button.clicked.connect(self.change_password)
        refresh_button.clicked.connect(self.reload)
        logout_button.clicked.connect(self.log_out)
        for button in (password_button, refresh_button, logout_button):
            self.statusBar().addPermanentWidget(button)

        self.navigation.setCurrentRow(0)          # start on the Dashboard

    def open_page(self, index):
        if index < 0:
            return
        self.stack.setCurrentIndex(index)
        name, page = self.pages[index]
        try:
            page.refresh()                         # every page has refresh()
        except Exception as error:                 # never let the app crash
            show_error(self, f"Could not load {name}: {error}")

    def reload(self):
        try:
            self.context.reload_all()
        except Exception as error:
            show_error(self, error)
            return
        self.open_page(self.stack.currentIndex())
        self.statusBar().showMessage("Data reloaded from the database.", 3000)

    def change_password(self):
        if ChangePasswordDialog(self.context, self.context.current_officer).exec():
            show_info(self, "Your password has been changed.")

    def log_out(self):
        self.context.db.set_session_officer(None)     # the database forgets who was logged in
        self.context.current_officer = None
        self.logged_out = True
        self.close()
