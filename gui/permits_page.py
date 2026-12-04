"""
permits_page.py
---------------
The permit register: view, renew, suspend, revoke, re-activate and print.

Who can do what (from role_permissions):
    Reviewer   : view, print certificates
    Supervisor : + renew, suspend, re-activate
    Admin      : + revoke, update expired permits, see every office

Renewing calls the stored procedure sp_renew_permit (payment + new expiry
date in one transaction). The fee comes from fn_renewal_fee, which adds a
LATE PENALTY when a permit is renewed after it has expired.
"""

from PyQt6.QtCore import QUrl
from PyQt6.QtGui import QDesktopServices
from PyQt6.QtWidgets import (QComboBox, QDialog, QDialogButtonBox, QFormLayout,
                             QHBoxLayout, QLabel, QLineEdit)

from models.constants import CURRENCY, PAYMENT_METHODS
from gui.certificate import PermitCertificate
from gui.widgets import (BasePage, RecordTable, ask_yes_no, make_button,
                         show_error, show_info)


class PermitsPage(BasePage):

    # (text shown, value) pairs for the filter - a TUPLE of tuples
    FILTERS = (("All permits", None), ("Active", "ACTIVE"),
               ("Expiring in 30 days", "SOON"), ("Expired", "EXPIRED"),
               ("Suspended", "SUSPENDED"), ("Revoked", "REVOKED"))

    def __init__(self, context):
        super().__init__(context, "Permits",
                         "Issued permits for your office. Select one to print, renew, suspend or revoke it.")

        filters = QHBoxLayout()
        filters.addWidget(QLabel("Show:"))
        self.filter_combo = QComboBox()
        for text, value in self.FILTERS:
            self.filter_combo.addItem(text, value)
        self.filter_combo.currentIndexChanged.connect(lambda _: self.refresh())
        filters.addWidget(self.filter_combo)
        search_bar, self.search_box = self.make_search_bar(
            "Permit number or holder...", lambda _: self.refresh())
        filters.addLayout(search_bar)
        self.page_layout.addLayout(filters)

        self.table = RecordTable(("ID", "Permit No.", "Holder", "Permit type", "Issued",
                                  "Expires", "Days left", "Status"))
        self.page_layout.addWidget(self.table)

        buttons = QHBoxLayout()
        self.print_button = make_button("Print certificate", "Open a printable certificate (ACTIVE permits)",
                                        style="secondary", shortcut="Ctrl+P")
        self.renew_button = make_button("Renew...", "SUPERVISOR: take payment and extend the expiry date")
        self.suspend_button = make_button("Suspend", "SUPERVISOR: stop the permit for now", style="danger")
        self.reactivate_button = make_button("Re-activate", "SUPERVISOR: lift a suspension", style="secondary")
        self.revoke_button = make_button("Revoke", "ADMIN: cancel the permit permanently", style="danger")
        self.expire_button = make_button("Update expired permits",
                                         "ADMIN: mark all out-of-date permits as EXPIRED", style="secondary")
        self.print_button.clicked.connect(self.print_certificate)
        self.renew_button.clicked.connect(self.renew_permit)
        self.suspend_button.clicked.connect(lambda: self.change_status("SUSPENDED"))
        self.reactivate_button.clicked.connect(lambda: self.change_status("ACTIVE"))
        self.revoke_button.clicked.connect(lambda: self.change_status("REVOKED"))
        self.expire_button.clicked.connect(self.mark_expired)
        for button in (self.print_button, self.renew_button, self.suspend_button,
                       self.reactivate_button, self.revoke_button):
            buttons.addWidget(button)
        buttons.addStretch()
        buttons.addWidget(self.expire_button)
        self.page_layout.addLayout(buttons)

    def refresh(self):
        ctx = self.context
        choice = self.filter_combo.currentData()
        text = self.search_box.text()
        permits = ctx.permits.search(text) if text else ctx.permits.all()
        permits = [p for p in permits if ctx.in_scope(self._office_id(p))]   # own office only
        if choice == "SOON":
            permits = [p for p in permits if p.is_expiring_soon()]
        elif choice:
            permits = [p for p in permits if p.status == choice]
        permits.sort(key=lambda p: p.expiry_date)
        self.table.show_rows([p.summary_row() for p in permits], permits)

        # show only the buttons this role may use
        rules = ((self.print_button, "PRINT_CERTIFICATE"), (self.renew_button, "RENEW_PERMIT"),
                 (self.suspend_button, "SUSPEND_PERMIT"), (self.reactivate_button, "SUSPEND_PERMIT"),
                 (self.revoke_button, "REVOKE_PERMIT"), (self.expire_button, "RUN_MAINTENANCE"))
        for button, permission in rules:
            button.setVisible(ctx.can(permission))

    def _office_id(self, permit):
        application = self.context.applications.get(permit.application_id)
        return application.office_id if application else None

    def _selected(self):
        permit = self.table.selected_object()
        if permit is None:
            show_error(self, "Select a permit in the table first.")
        return permit

    # ---------------------------------------------------------------
    def print_certificate(self):
        permit = self._selected()
        if permit is None:
            return
        if not permit.is_valid():
            show_error(self, f"{permit.permit_number} is {permit.status} (or past its expiry date). "
                             "Only valid permits can be printed.")
            return
        ctx = self.context
        application = ctx.applications.get(permit.application_id)
        issuer = ctx.officers.get(permit.issued_by)
        certificate = PermitCertificate(permit, application.permit_type,
                                        ctx.lookups.offices.get(application.office_id),
                                        issuer.full_name if issuer else "-")
        path = certificate.save()
        QDesktopServices.openUrl(QUrl.fromLocalFile(path))      # opens in the web browser
        show_info(self, f"Certificate saved as:\n{path}\n\nUse the browser's Print button (Ctrl+P).")

    def renew_permit(self):
        permit = self._selected()
        if permit is None:
            return
        if permit.status in ("SUSPENDED", "REVOKED"):
            show_error(self, f"{permit.permit_number} is {permit.status} and cannot be renewed.")
            return

        application = self.context.applications.get(permit.application_id)
        normal_fee = application.permit_type.base_fee
        fee = self.context.permits.renewal_fee(permit)          # includes any late penalty
        penalty = fee - normal_fee
        penalty_text = (f"<br><span style='color:#B3261E'>Late penalty: {CURRENCY} {penalty:,.2f}</span>"
                        if penalty > 0 else "")

        dialog = QDialog(self)
        dialog.setWindowTitle(f"Renew {permit.permit_number}")
        form = QFormLayout(dialog)
        form.addRow(QLabel(f"Holder: <b>{permit.holder}</b><br>"
                           f"Current expiry: {permit.expiry_date}<br>"
                           f"Normal fee: {CURRENCY} {normal_fee:,.2f}{penalty_text}<br>"
                           f"<b>Amount to pay: {CURRENCY} {fee:,.2f}</b>"))
        method_combo = QComboBox()
        for method in PAYMENT_METHODS:
            method_combo.addItem(method.replace("_", " ").title(), method)
        reference_box = QLineEdit()
        reference_box.setPlaceholderText("Receipt / transaction ID")
        form.addRow("Payment method:", method_combo)
        form.addRow("Reference:", reference_box)
        buttons = QDialogButtonBox(QDialogButtonBox.StandardButton.Ok |
                                   QDialogButtonBox.StandardButton.Cancel)
        buttons.accepted.connect(dialog.accept)
        buttons.rejected.connect(dialog.reject)
        form.addRow(buttons)

        if not dialog.exec():                     # 0 = Cancel was pressed
            return
        reference = reference_box.text().strip()
        if not reference:
            show_error(self, "A payment reference is required.")
            return

        officer = self.context.current_officer
        result = {}

        def action():
            self.context.require("RENEW_PERMIT")
            result["permit"] = self.context.permits.renew(permit, officer,
                                                          method_combo.currentData(), reference)
            self.context.payments.load_all()        # the procedure added a payment
        if self.run_action(action):
            show_info(self, f"{permit.permit_number} renewed until {result['permit'].expiry_date}.\n"
                            f"Amount paid: {CURRENCY} {fee:,.2f}")

    def change_status(self, new_status):
        permit = self._selected()
        if permit is None:
            return
        if permit.status == "REVOKED":
            show_error(self, "A revoked permit cannot be changed.")
            return
        if new_status == "ACTIVE" and permit.status != "SUSPENDED":
            show_error(self, "Only a SUSPENDED permit can be re-activated.")
            return
        if not ask_yes_no(self, f"Change {permit.permit_number} to {new_status}?"):
            return
        permission = "REVOKE_PERMIT" if new_status == "REVOKED" else "SUSPEND_PERMIT"

        def action():
            self.context.require(permission)
            self.context.permits.set_status(permit, new_status)
        self.run_action(action, f"{permit.permit_number} is now {new_status}.")

    def mark_expired(self):
        result = {}

        def action():
            self.context.require("RUN_MAINTENANCE")
            result["count"] = self.context.permits.mark_expired()
        if self.run_action(action):
            show_info(self, f"{result['count']} permit(s) marked as EXPIRED.")
