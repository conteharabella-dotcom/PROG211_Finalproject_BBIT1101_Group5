"""
widgets.py
----------
Reusable pieces shared by all the pages:

    RecordTable  - a read-only table that shows rows and remembers which
                   object each row belongs to.
    BasePage     - the PARENT class of every page (Dashboard, Applicants ...).
                   Each page INHERITS from it and OVERRIDES refresh().
    show_error / show_info / ask_yes_no - simple message boxes.
"""

from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import (QAbstractItemView, QHBoxLayout, QHeaderView,
                             QLabel, QLineEdit, QMessageBox, QPushButton,
                             QTableWidget, QTableWidgetItem, QVBoxLayout,
                             QWidget)

from db import DatabaseError
from managers import AccessDenied


# ---------------------------------------------------------------------
# Message boxes
# ---------------------------------------------------------------------
def show_error(parent, message):
    QMessageBox.critical(parent, "Something went wrong", str(message))


def show_info(parent, message):
    QMessageBox.information(parent, "Done", str(message))


def ask_yes_no(parent, question):
    answer = QMessageBox.question(
        parent, "Please confirm", question,
        QMessageBox.StandardButton.Yes | QMessageBox.StandardButton.No)
    return answer == QMessageBox.StandardButton.Yes


def fill_combo(combo, items):
    """
    Refill a drop-down with (text, value) pairs but KEEP the user's current
    choice if it is still in the list. Returns True if the choice was kept.
    """
    previous = combo.currentData()
    combo.blockSignals(True)                   # avoid firing events while refilling
    combo.clear()
    for text, value in items:
        combo.addItem(text, value)
    index = combo.findData(previous) if previous is not None else -1
    combo.setCurrentIndex(index if index >= 0 else 0)
    combo.blockSignals(False)
    combo.currentIndexChanged.emit(combo.currentIndex())
    return index >= 0


def make_button(text, tooltip, style=None, shortcut=None):
    """Creates a button with a tooltip (helps users) and optional colour/shortcut."""
    button = QPushButton(text)
    button.setToolTip(tooltip)
    if style:
        button.setObjectName(style)            # 'secondary' or 'danger' in style.py
    if shortcut:
        button.setShortcut(shortcut)
    return button


# ---------------------------------------------------------------------
class RecordTable(QTableWidget):
    """
    A table that:
      - cannot be edited by typing (we edit through the forms instead)
      - selects a whole row at a time
      - keeps the OBJECT behind each row, so we can get it back on click
    """

    def __init__(self, headers):
        super().__init__()
        self.setColumnCount(len(headers))
        self.setHorizontalHeaderLabels(headers)
        self.setEditTriggers(QAbstractItemView.EditTrigger.NoEditTriggers)
        self.setSelectionBehavior(QAbstractItemView.SelectionBehavior.SelectRows)
        self.setSelectionMode(QAbstractItemView.SelectionMode.SingleSelection)
        self.setAlternatingRowColors(True)
        self.verticalHeader().setVisible(False)
        # each column is as wide as its longest text; the last one fills the rest
        self.horizontalHeader().setSectionResizeMode(QHeaderView.ResizeMode.ResizeToContents)
        self.horizontalHeader().setStretchLastSection(True)
        self.setWordWrap(False)
        self._objects = []                       # LIST: one object per row

    def show_rows(self, rows, objects=None):
        """
        rows    : list of tuples - the text for each cell
        objects : list of the matching objects (same order), or None
        """
        self.setSortingEnabled(False)            # must be off while filling
        self.setRowCount(len(rows))
        self._objects = list(objects) if objects is not None else list(rows)
        for row_number, row in enumerate(rows):
            for column_number, value in enumerate(row):
                item = QTableWidgetItem("" if value is None else str(value))
                # store the row's position so sorting does not mix objects up
                item.setData(Qt.ItemDataRole.UserRole, row_number)
                self.setItem(row_number, column_number, item)
        self.setSortingEnabled(True)

    def selected_object(self):
        """The object behind the selected row, or None."""
        row = self.currentRow()
        if row < 0 or self.item(row, 0) is None:
            return None
        position = self.item(row, 0).data(Qt.ItemDataRole.UserRole)
        return self._objects[position]


# ---------------------------------------------------------------------
class BasePage(QWidget):
    """
    Parent class for every page. It builds the title and gives every page
    the same helper methods. Each child page MUST override refresh().
    """

    def __init__(self, context, title, hint=""):
        super().__init__()
        self.context = context                   # shared AppContext
        self.page_layout = QVBoxLayout(self)
        self.page_layout.setContentsMargins(20, 16, 20, 16)

        title_label = QLabel(title)
        title_label.setObjectName("pageTitle")
        self.page_layout.addWidget(title_label)
        if hint:
            hint_label = QLabel(hint)
            hint_label.setObjectName("hint")
            hint_label.setWordWrap(True)
            self.page_layout.addWidget(hint_label)

    def refresh(self):
        """Reload what the page shows. Child classes override this."""
        raise NotImplementedError

    def make_search_bar(self, placeholder, on_change):
        """A search box. on_change is called every time the text changes."""
        bar = QHBoxLayout()
        label = QLabel("Search:")
        box = QLineEdit()
        box.setPlaceholderText(placeholder)
        box.setClearButtonEnabled(True)
        label.setBuddy(box)                      # screen readers link label + box
        box.textChanged.connect(on_change)
        bar.addWidget(label)
        bar.addWidget(box)
        return bar, box

    def run_action(self, action, success_message=None):
        """
        Runs a database action safely:
          - if it works: refresh the page and show a success message
          - if it fails: show the error, reload from the database so the
            screen never shows changes that were not saved
        Returns True if it worked.
        """
        try:
            action()
        except (ValueError, AttributeError, DatabaseError, AccessDenied) as error:
            show_error(self, error)
            self.context.reload_all()
            self.refresh()
            return False
        self.refresh()
        if success_message:
            show_info(self, success_message)
        return True
