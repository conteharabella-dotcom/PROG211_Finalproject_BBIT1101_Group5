"""
applicants_page.py
------------------
CRUD screen for applicants (people AND businesses).

Layout:  [ form on the left ]   [ search + table on the right ]

The form changes depending on the applicant type. A QStackedWidget holds
two sets of fields (individual / business) and shows only one at a time,
just like the two child classes IndividualApplicant / BusinessApplicant.
"""

from PyQt6.QtCore import QDate
from PyQt6.QtWidgets import (QButtonGroup, QComboBox, QDateEdit, QFormLayout,
                             QGroupBox, QHBoxLayout, QLineEdit, QRadioButton,
                             QStackedWidget, QVBoxLayout, QWidget)

from models import BusinessApplicant, IndividualApplicant
from gui.widgets import BasePage, RecordTable, ask_yes_no, fill_combo, make_button, show_error


class ApplicantsPage(BasePage):

    def __init__(self, context):
        super().__init__(context, "Applicants",
                         "Register people and businesses. Click a row in the table to edit it.")
        self.selected = None                      # the applicant being edited

        main = QHBoxLayout()
        main.addWidget(self._build_form(), 2)
        main.addLayout(self._build_table(), 3)
        self.page_layout.addLayout(main)

    # =================================================================
    # building the screen
    # =================================================================
    def _build_form(self):
        box = QGroupBox("Applicant details")
        layout = QVBoxLayout(box)

        # type: individual or business 
        type_row = QHBoxLayout()
        self.individual_radio = QRadioButton("&Individual")
        self.business_radio = QRadioButton("&Business")
        self.individual_radio.setChecked(True)
        self.type_group = QButtonGroup(self)
        self.type_group.addButton(self.individual_radio)
        self.type_group.addButton(self.business_radio)
        self.individual_radio.toggled.connect(self._switch_type)
        type_row.addWidget(self.individual_radio)
        type_row.addWidget(self.business_radio)
        layout.addLayout(type_row)

        # fields only for one type (stacked: page 0 / page 1) 
        self.type_fields = QStackedWidget()
        self.type_fields.addWidget(self._individual_fields())
        self.type_fields.addWidget(self._business_fields())
        layout.addWidget(self.type_fields)

        # fields every applicant has 
        common = QFormLayout()
        self.phone_box = QLineEdit()
        self.phone_box.setPlaceholderText("+232 76 123 456")
        self.email_box = QLineEdit()
        self.email_box.setPlaceholderText("optional")
        self.address_box = QLineEdit()
        self.district_combo = QComboBox()
        common.addRow("Phone:", self.phone_box)
        common.addRow("Email:", self.email_box)
        common.addRow("Address:", self.address_box)
        common.addRow("District:", self.district_combo)
        layout.addLayout(common)

        # buttons 
        buttons = QHBoxLayout()
        self.add_button = make_button("Add new", "Save a new applicant", shortcut="Ctrl+N")
        self.update_button = make_button("Update", "Save changes to the selected applicant",
                                         style="secondary", shortcut="Ctrl+S")
        self.delete_button = make_button("Delete", "Delete the selected applicant", style="danger")
        clear_button = make_button("Clear", "Empty the form", style="secondary")
        self.add_button.clicked.connect(self.add_applicant)
        self.update_button.clicked.connect(self.update_applicant)
        self.delete_button.clicked.connect(self.delete_applicant)
        clear_button.clicked.connect(self.clear_form)
        for button in (self.add_button, self.update_button, self.delete_button, clear_button):
            buttons.addWidget(button)
        layout.addLayout(buttons)
        layout.addStretch()
        return box

    def _individual_fields(self):
        page = QWidget()
        form = QFormLayout(page)
        form.setContentsMargins(0, 0, 0, 0)
        self.nin_box = QLineEdit()
        self.nin_box.setPlaceholderText("National ID Number")
        self.first_name_box = QLineEdit()
        self.last_name_box = QLineEdit()
        self.dob_edit = QDateEdit()
        self.dob_edit.setCalendarPopup(True)
        self.dob_edit.setDisplayFormat("yyyy-MM-dd")
        self.dob_edit.setDate(QDate(2000, 1, 1))
        self.gender_combo = QComboBox()
        self.gender_combo.addItem("Male", "M")       # shown text, stored value
        self.gender_combo.addItem("Female", "F")
        form.addRow("NIN:", self.nin_box)
        form.addRow("First name:", self.first_name_box)
        form.addRow("Last name:", self.last_name_box)
        form.addRow("Date of birth:", self.dob_edit)
        form.addRow("Gender:", self.gender_combo)
        return page

    def _business_fields(self):
        page = QWidget()
        form = QFormLayout(page)
        form.setContentsMargins(0, 0, 0, 0)
        self.business_name_box = QLineEdit()
        self.reg_number_box = QLineEdit()
        self.reg_number_box.setPlaceholderText("e.g. BRN-2024-01234")
        self.sector_box = QLineEdit()
        self.contact_box = QLineEdit()
        form.addRow("Business name:", self.business_name_box)
        form.addRow("Registration no.:", self.reg_number_box)
        form.addRow("Sector:", self.sector_box)
        form.addRow("Contact person:", self.contact_box)
        return page

    def _build_table(self):
        layout = QVBoxLayout()
        search_bar, self.search_box = self.make_search_bar(
            "Type a name or type...", lambda text: self.refresh())
        layout.addLayout(search_bar)
        self.table = RecordTable(("ID", "Name", "Type", "Phone", "Email", "ID document"))
        self.table.itemSelectionChanged.connect(self.load_selected_into_form)
        layout.addWidget(self.table)
        return layout

    # =================================================================
    # showing data
    # =================================================================
    def refresh(self):
        # fill the district drop-down (keeps the current choice)
        fill_combo(self.district_combo,
                   [(name, district_id) for district_id, name in self.context.lookups.districts.items()])

        text = self.search_box.text()
        applicants = self.context.applicants.search(text) if text else self.context.applicants.all()
        self.table.show_rows([a.summary_row() for a in applicants], applicants)
        self._update_buttons()

    def _switch_type(self):
        self.type_fields.setCurrentIndex(0 if self.individual_radio.isChecked() else 1)

    def _update_buttons(self):
        editing = self.selected is not None
        self.update_button.setEnabled(editing and self.context.can("EDIT_APPLICANT"))
        self.delete_button.setVisible(self.context.can("DELETE_RECORDS"))      # admin only
        self.delete_button.setEnabled(editing)
        # the TYPE of an existing applicant cannot change
        self.individual_radio.setEnabled(not editing)
        self.business_radio.setEnabled(not editing)

    def load_selected_into_form(self):
        applicant = self.table.selected_object()
        if applicant is None:
            return
        self.selected = applicant
        self.phone_box.setText(applicant.phone)
        self.email_box.setText(applicant.email or "")
        self.address_box.setText(applicant.address)
        self.district_combo.setCurrentIndex(self.district_combo.findData(applicant.district_id))

        # isinstance() tells us WHICH child class this object is
        if isinstance(applicant, IndividualApplicant):
            self.individual_radio.setChecked(True)
            self.nin_box.setText(applicant.nin)
            self.first_name_box.setText(applicant.first_name)
            self.last_name_box.setText(applicant.last_name)
            dob = applicant.date_of_birth
            self.dob_edit.setDate(QDate(dob.year, dob.month, dob.day))
            self.gender_combo.setCurrentIndex(self.gender_combo.findData(applicant.gender))
        else:
            self.business_radio.setChecked(True)
            self.business_name_box.setText(applicant.business_name)
            self.reg_number_box.setText(applicant.registration_number)
            self.sector_box.setText(applicant.business_sector)
            self.contact_box.setText(applicant.contact_person)
        self._update_buttons()

    def clear_form(self):
        self.selected = None
        self.table.clearSelection()
        for box in (self.nin_box, self.first_name_box, self.last_name_box, self.phone_box,
                    self.email_box, self.address_box, self.business_name_box,
                    self.reg_number_box, self.sector_box, self.contact_box):
            box.clear()
        self.dob_edit.setDate(QDate(2000, 1, 1))
        self._update_buttons()

    # =================================================================
    # CRUD actions
    # =================================================================
    def _dob(self):
        return self.dob_edit.date().toPyDate()       # QDate -> Python date

    def _build_new_applicant(self):
        """Create the right OBJECT from the form. Setters validate the values."""
        if self.individual_radio.isChecked():
            return IndividualApplicant(
                applicant_id=None, nin=self.nin_box.text(),
                first_name=self.first_name_box.text(), last_name=self.last_name_box.text(),
                date_of_birth=self._dob(), gender=self.gender_combo.currentData(),
                phone=self.phone_box.text(), address=self.address_box.text().strip(),
                district_id=self.district_combo.currentData(), email=self.email_box.text())
        return BusinessApplicant(
            applicant_id=None, business_name=self.business_name_box.text(),
            registration_number=self.reg_number_box.text(),
            business_sector=self.sector_box.text().strip(),
            contact_person=self.contact_box.text().strip(),
            phone=self.phone_box.text(), address=self.address_box.text().strip(),
            district_id=self.district_combo.currentData(), email=self.email_box.text())

    def add_applicant(self):
        if not self.address_box.text().strip():
            show_error(self, "Please enter an address.")
            return

        def action():
            applicant = self._build_new_applicant()
            self.context.applicants.add(applicant)
            self.clear_form()
        self.run_action(action, "Applicant saved.")

    def update_applicant(self):
        applicant = self.selected

        def action():
            # setting a property calls its SETTER, which checks the value
            applicant.phone = self.phone_box.text()
            applicant.email = self.email_box.text()
            applicant.address = self.address_box.text().strip()
            applicant.district_id = self.district_combo.currentData()
            if isinstance(applicant, IndividualApplicant):
                applicant.nin = self.nin_box.text()
                applicant.first_name = self.first_name_box.text()
                applicant.last_name = self.last_name_box.text()
                applicant.date_of_birth = self._dob()
                applicant.gender = self.gender_combo.currentData()
            else:
                applicant.business_name = self.business_name_box.text()
                applicant.registration_number = self.reg_number_box.text()
                applicant.business_sector = self.sector_box.text().strip()
                applicant.contact_person = self.contact_box.text().strip()
            self.context.applicants.update(applicant)
        self.run_action(action, "Changes saved.")

    def delete_applicant(self):
        applicant = self.selected
        if not ask_yes_no(self, f"Delete {applicant.display_name()}? This cannot be undone."):
            return

        def action():
            self.context.require("DELETE_RECORDS")
            self.context.applicants.delete(applicant.applicant_id)
            self.clear_form()
        self.run_action(action, "Applicant deleted.")
