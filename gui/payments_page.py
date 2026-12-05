"""
payments_page.py
----------------
Record payments (cash, Orange Money, Afrimoney, bank transfer) and confirm
PENDING ones. The amount is filled in automatically from the permit fee.
"""

from PyQt6.QtWidgets import (QComboBox, QDoubleSpinBox, QFormLayout,
                             QGroupBox, QHBoxLayout, QLabel, QLineEdit,
                             QVBoxLayout)

from models import Payment
from models.constants import CURRENCY, PAYMENT_METHODS
from gui.widgets import BasePage, RecordTable, ask_yes_no, fill_combo, make_button, show_error


class PaymentsPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Payments",
                         "Record a payment for an application, or confirm a pending payment.")
        main = QHBoxLayout()
        main.addWidget(self._build_form(), 2)
        main.addLayout(self._build_table(), 3)
        self.page_layout.addLayout(main)

    def _build_form(self):
        box = QGroupBox("New payment")
        layout = QVBoxLayout(box)
        form = QFormLayout()

        self.application_combo = QComboBox()
        self.application_combo.currentIndexChanged.connect(self.fill_amount)
        self.amount_box = QDoubleSpinBox()
        self.amount_box.setPrefix(f"{CURRENCY} ")
        self.amount_box.setMaximum(1_000_000)
        self.amount_box.setDecimals(2)
        self.method_combo = QComboBox()
        for method in PAYMENT_METHODS:                       # from the tuple
            self.method_combo.addItem(method.replace("_", " ").title(), method)
        self.reference_box = QLineEdit()
        self.reference_box.setPlaceholderText("Receipt / transaction ID, e.g. OM-261121-0001")
        self.status_combo = QComboBox()
        for status in ("COMPLETED", "PENDING", "FAILED"):
            self.status_combo.addItem(status.title(), status)

        form.addRow("Application:", self.application_combo)
        form.addRow("Amount:", self.amount_box)
        form.addRow("Method:", self.method_combo)
        form.addRow("Reference:", self.reference_box)
        form.addRow("Status:", self.status_combo)
        layout.addLayout(form)

        self.paid_label = QLabel("")
        self.paid_label.setWordWrap(True)
        layout.addWidget(self.paid_label)

        record = make_button("Record payment", "Save this payment", shortcut="Ctrl+N")
        record.clicked.connect(self.record_payment)
        layout.addWidget(record)
        layout.addStretch()
        return box

    def _build_table(self):
        layout = QVBoxLayout()
        search_bar, self.search_box = self.make_search_bar(
            "Reference, application number or status...", lambda _: self.refresh_table())
        layout.addLayout(search_bar)
        self.table = RecordTable(("ID", "Application", "Amount", "Method", "Reference", "Status", "Paid at"))
        layout.addWidget(self.table)

        buttons = QHBoxLayout()
        self.confirm_button = make_button("Mark as completed", "SUPERVISOR: confirm a PENDING payment",
                                          style="secondary")
        self.failed_button = make_button("Mark as failed", "SUPERVISOR: the money did not arrive",
                                         style="danger")
        self.confirm_button.clicked.connect(lambda: self.change_status("COMPLETED"))
        self.failed_button.clicked.connect(lambda: self.change_status("FAILED"))
        buttons.addWidget(self.confirm_button)
        buttons.addWidget(self.failed_button)
        buttons.addStretch()
        layout.addLayout(buttons)
        layout.addWidget(QLabel("Total collected is shown on the Dashboard."))
        return layout

    # ---------------------------------------------------------------
    def refresh(self):
        # only applications that can still be paid for
        open_applications = [a for a in self.context.applications.by_status("SUBMITTED", "UNDER_REVIEW", "APPROVED")
                             if self.context.in_scope(a.office_id)]          # own office only
        open_applications.sort(key=lambda a: a.application_id, reverse=True)     # newest first
        fill_combo(self.application_combo, [(str(a), a.application_id) for a in open_applications])
        self.refresh_table()
        for button in (self.confirm_button, self.failed_button):
            button.setEnabled(self.context.can("CONFIRM_PAYMENT"))

    def refresh_table(self):
        applications = self.context.applications
        rows, payments = [], []
        text = self.search_box.text().lower().strip()
        for payment in sorted(self.context.payments.all(), key=lambda p: p.payment_id, reverse=True):
            application = applications.get(payment.application_id)
            if application is None or not self.context.in_scope(application.office_id):
                continue                                # another office's payment
            number = application.application_number
            row = payment.summary_row()
            row = (row[0], number) + row[1:]           # add the application number (tuples join with +)
            if text and text not in " ".join(str(v) for v in row).lower():
                continue
            rows.append(row)
            payments.append(payment)
        self.table.show_rows(rows, payments)

    def fill_amount(self):
        application = self.context.applications.get(self.application_combo.currentData())
        if application is None:
            self.paid_label.setText("")
            return
        self.amount_box.setValue(float(application.fee))
        paid = self.context.payments.is_paid(application.application_id)
        self.paid_label.setText("This application is <b>already paid</b>." if paid
                                else f"Fee due: <b>{application.permit_type.fee_text()}</b>")

    def record_payment(self):
        application_id = self.application_combo.currentData()
        if application_id is None:
            show_error(self, "There are no open applications to pay for.")
            return
        if not self.reference_box.text().strip():
            show_error(self, "Please enter the receipt or transaction reference.")
            return
        if self.context.payments.is_paid(application_id) and not ask_yes_no(
                self, "This application is already paid. Record another payment?"):
            return

        def action():
            payment = Payment(application_id=application_id,
                              amount=self.amount_box.value(),
                              payment_method=self.method_combo.currentData(),
                              transaction_ref=self.reference_box.text().strip(),
                              status=self.status_combo.currentData())
            self.context.payments.record(payment)
            self.reference_box.clear()
        self.run_action(action, "Payment recorded.")

    def change_status(self, new_status):
        payment = self.table.selected_object()
        if payment is None:
            show_error(self, "Select a payment in the table first.")
            return
        if payment.status != "PENDING":
            show_error(self, f"Only PENDING payments can be changed. This one is {payment.status}.")
            return
        def action():
            self.context.require("CONFIRM_PAYMENT")
            self.context.payments.update_status(payment, new_status)
        self.run_action(action, f"Payment {payment.transaction_ref} marked as {new_status}.")
