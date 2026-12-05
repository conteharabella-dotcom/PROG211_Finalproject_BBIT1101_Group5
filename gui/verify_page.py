"""
verify_page.py
--------------
PUBLIC PERMIT VERIFICATION - any officer can check whether a permit number
is genuine and still valid (for example when a police officer, a bank or a
landlord phones to check a licence).

Uses the database function fn_verify_permit(), which returns a verdict:
VALID, EXPIRED, SUSPENDED or REVOKED - or no row at all for a fake number.
"""

from PyQt6.QtWidgets import QFrame, QHBoxLayout, QLabel, QLineEdit, QVBoxLayout

from gui.widgets import BasePage, make_button


class VerifyPage(BasePage):

    # verdict -> (colour, message)   a DICTIONARY of TUPLES
    VERDICTS = {
        "VALID":     ("#1E7B34", "This permit is GENUINE and VALID."),
        "EXPIRED":   ("#B26A00", "This permit is genuine but has EXPIRED. It must be renewed."),
        "SUSPENDED": ("#B3261E", "This permit is SUSPENDED and must not be accepted."),
        "REVOKED":   ("#B3261E", "This permit has been REVOKED and must not be accepted."),
        None:        ("#B3261E", "NO PERMIT with this number exists. It may be FAKE."),
    }

    def __init__(self, context):
        super().__init__(context, "Verify a Permit",
                         "Type a permit number (e.g. DL-2025-00001) to check that it is genuine and valid.")
        row = QHBoxLayout()
        self.number_box = QLineEdit()
        self.number_box.setPlaceholderText("Permit number")
        self.number_box.returnPressed.connect(self.verify)
        check = make_button("Verify", "Check this permit number", shortcut="Return")
        check.clicked.connect(self.verify)
        row.addWidget(QLabel("Permit number:"))
        row.addWidget(self.number_box)
        row.addWidget(check)
        self.page_layout.addLayout(row)

        self.result_card = QFrame()
        self.result_card.setObjectName("card")
        card_layout = QVBoxLayout(self.result_card)
        self.verdict_label = QLabel("")
        self.verdict_label.setWordWrap(True)
        self.details_label = QLabel("")
        self.details_label.setWordWrap(True)
        card_layout.addWidget(self.verdict_label)
        card_layout.addWidget(self.details_label)
        self.result_card.setVisible(False)
        self.page_layout.addWidget(self.result_card)
        self.page_layout.addStretch()

    def refresh(self):
        self.number_box.setFocus()

    def verify(self):
        number = self.number_box.text().strip()
        if not number:
            return
        result = self.context.permits.verify(number)          # dict, or None if fake
        verdict = result["verdict"] if result else None
        colour, message = self.VERDICTS[verdict]
        self.verdict_label.setText(
            f"<span style='font-size:16pt; font-weight:bold; color:{colour}'>{message}</span>")
        if result:
            self.details_label.setText(
                f"<b>Permit:</b> {result['permit_number']}<br>"
                f"<b>Holder:</b> {result['holder']}<br>"
                f"<b>Type:</b> {result['permit_type']}<br>"
                f"<b>Office:</b> {result['office_name']}<br>"
                f"<b>Issued:</b> {result['issue_date']} &nbsp; <b>Valid until:</b> {result['expiry_date']}")
        else:
            self.details_label.setText(f"Number checked: <b>{number.upper()}</b>")
        self.result_card.setVisible(True)
