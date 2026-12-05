"""
audit_page.py
-------------
ADMIN ONLY: the audit log - who did what, and when.

Rows are written AUTOMATICALLY by the database trigger trg_fn_audit
(permits, payments, officers, permit types) and by the app for logins.
Each row shows the officer, the action, the table, and the old/new values.
"""

from PyQt6.QtWidgets import QComboBox, QHBoxLayout, QLabel

from gui.widgets import BasePage, RecordTable, make_button


class AuditPage(BasePage):

    ACTIONS = (("All actions", None), ("Logins", "LOGIN"), ("Failed logins", "LOGIN_FAILED"),
               ("Created (INSERT)", "INSERT"), ("Changed (UPDATE)", "UPDATE"),
               ("Deleted (DELETE)", "DELETE"))
    TABLES = (("All tables", None), ("Permits", "permits"), ("Payments", "payments"),
              ("Officers", "officers"), ("Permit types / fees", "permit_types"))

    def __init__(self, context):
        super().__init__(context, "Audit Log",
                         "ADMIN: every important change, recorded by the database. Newest first.")
        filters = QHBoxLayout()
        self.action_combo = QComboBox()
        for text, value in self.ACTIONS:
            self.action_combo.addItem(text, value)
        self.table_combo = QComboBox()
        for text, value in self.TABLES:
            self.table_combo.addItem(text, value)
        self.action_combo.currentIndexChanged.connect(lambda _: self.refresh())
        self.table_combo.currentIndexChanged.connect(lambda _: self.refresh())
        reload_button = make_button("Reload", "Read the newest entries", style="secondary")
        reload_button.clicked.connect(self.refresh)
        filters.addWidget(QLabel("Action:"))
        filters.addWidget(self.action_combo)
        filters.addWidget(QLabel("Table:"))
        filters.addWidget(self.table_combo)
        filters.addStretch()
        filters.addWidget(reload_button)
        self.page_layout.addLayout(filters)

        self.table = RecordTable(("When", "Staff No.", "Officer", "Action", "Table", "Record", "Details"))
        self.page_layout.addWidget(self.table)

    def refresh(self):
        rows = self.context.audit.recent(limit=300,
                                         action=self.action_combo.currentData(),
                                         table_name=self.table_combo.currentData())
        self.table.show_rows([(r["logged_at"].strftime("%Y-%m-%d %H:%M:%S"), r["staff_number"],
                               r["officer"], r["action"], r["table_name"],
                               r["record_id"] if r["record_id"] is not None else "-",
                               r["details"][:160]) for r in rows])
