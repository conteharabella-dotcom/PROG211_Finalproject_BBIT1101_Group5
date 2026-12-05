"""
fees_page.py
------------
ADMIN ONLY: change the fee and validity period of each permit type.

Every change is recorded automatically in the audit log by the database
trigger trg_audit_permit_types (old fee -> new fee, and who changed it).
Old payments keep the amount that was actually paid.
"""

from PyQt6.QtWidgets import (QDoubleSpinBox, QFormLayout, QGroupBox,
                             QHBoxLayout, QLabel, QSpinBox, QVBoxLayout)

from models.constants import CURRENCY
from gui.widgets import BasePage, RecordTable, make_button, show_error


class FeesPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Permit Types & Fees",
                         "ADMIN: select a permit type, change its fee or validity, and save. "
                         "Every change is written to the audit log.")
        self.selected = None
        main = QHBoxLayout()

        self.table = RecordTable(("Code", "Permit type", "Category", "Fee", "Valid for"))
        self.table.itemSelectionChanged.connect(self.load_selected)
        main.addWidget(self.table, 3)

        box = QGroupBox("Edit permit type")
        layout = QVBoxLayout(box)
        self.name_label = QLabel("Select a permit type.")
        self.name_label.setWordWrap(True)
        layout.addWidget(self.name_label)
        form = QFormLayout()
        self.fee_box = QDoubleSpinBox()
        self.fee_box.setPrefix(f"{CURRENCY} ")
        self.fee_box.setMaximum(1_000_000)
        self.fee_box.setDecimals(2)
        self.months_box = QSpinBox()
        self.months_box.setRange(1, 120)
        self.months_box.setSuffix(" months")
        form.addRow("Fee:", self.fee_box)
        form.addRow("Validity:", self.months_box)
        layout.addLayout(form)
        self.save_button = make_button("Save changes", "Save the new fee and validity", shortcut="Ctrl+S")
        self.save_button.clicked.connect(self.save)
        layout.addWidget(self.save_button)
        layout.addStretch()
        main.addWidget(box, 2)
        self.page_layout.addLayout(main)

    def refresh(self):
        types = self.context.permit_types.all()
        self.table.show_rows([t.summary_row() for t in types], types)
        self.selected = None
        self.save_button.setEnabled(False)

    def load_selected(self):
        permit_type = self.table.selected_object()
        if permit_type is None:
            return
        self.selected = permit_type
        self.name_label.setText(f"<b>{permit_type.type_name}</b> ({permit_type.type_code})")
        self.fee_box.setValue(float(permit_type.base_fee))
        self.months_box.setValue(permit_type.validity_months)
        self.save_button.setEnabled(True)

    def save(self):
        permit_type = self.selected
        if permit_type is None:
            show_error(self, "Select a permit type first.")
            return

        def action():
            self.context.require("MANAGE_FEES")
            self.context.permit_types.update(permit_type, self.fee_box.value(), self.months_box.value())
        self.run_action(action, f"{permit_type.type_name} updated.")
