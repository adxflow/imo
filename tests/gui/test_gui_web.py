"""Exercise the real browser adapter using temporary SQLite data and HTTP."""
import http.client
from pathlib import Path
import re
import select
import subprocess
import sys
import tempfile
from urllib.parse import urlencode

HOST = "127.0.0.1:8088"
NAME = "Web smoke property"
SECOND_NAME = "Second web smoke property"


def request(data=None, path="/event", expected_status=None):
    connection = http.client.HTTPConnection(HOST, timeout=5)
    try:
        if data is None:
            connection.request("GET", "/")
        else:
            connection.request("POST", path, urlencode(data), {
                "Origin": "http://" + HOST,
                "Content-Type": "application/x-www-form-urlencoded",
            })
        response = connection.getresponse()
        html = response.read().decode("utf-8")
        status = response.status
        location = response.getheader("Location")
        assert response.getheader("Cache-Control") == "no-store"
    finally:
        connection.close()

    if expected_status is not None:
        assert status == expected_status, status
        return html
    if data is not None and "NAT Web session ended." not in html:
        assert status == 303 and location == "/" and html == ""
        return request()
    assert status == 200, status
    return html


def revision(html):
    return re.search(r"name='revision' value='(\d+)'", html).group(1)


def form_values(html):
    values = dict(re.findall(r"<input type='text' name='(v\d+)'[^>]*value='([^']*)'", html))
    for name, options in re.findall(r"<select name='(v\d+)'[^>]*>(.*?)</select>", html, re.S):
        selected = re.search(r"<option value='(\d+)' selected", options)
        if selected:
            values[name] = selected.group(1)
    for name in re.findall(r"<input type='checkbox' name='(v\d+)' value='1' checked", html):
        values[name] = "1"
    # Browser form submission decodes HTML entities in attributes.
    from html import unescape
    return {key: unescape(value) for key, value in values.items()}


def click(html, caption, *, path="/event", **fields):
    for target, content in re.findall(
            r"onclick='natSend\((\d+),0\)'[^>]*>(.*?)</button>", html, re.S):
        if re.sub(r"<[^>]+>", "", content) == caption:
            return request(dict(form_values(html) | fields, revision=revision(html),
                                event_target=target, event_row=0), path=path)
    raise AssertionError(f"Missing button: {caption}")


def select_row(html, name):
    for target, row, cells in re.findall(
            r"<tr[^>]*onclick='natSend\((\d+),(\d+)\)'[^>]*>(.*?)</tr>", html, re.S):
        if f"<td>{name}</td>" in cells:
            return request(dict(form_values(html), revision=revision(html), event_target=target, event_row=row))
    raise AssertionError(f"Missing row: {name}")


def answer(html, decision, expected_status=None):
    return request(dict(revision=revision(html), decision=decision),
                   path="/confirm", expected_status=expected_status)


def check_confirmation(page):
    page = select_row(page, SECOND_NAME)
    field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
    first = click(page, "Löschen", **{field: SECOND_NAME})
    assert "Datensatz löschen" in first and "wirklich löschen?" in first
    assert "value='cancel' autofocus" in first and "value='accept'" in first
    # The current application is rendered beneath a separate, native modal.
    background, dialog = first.split("<dialog id='nat-confirm'", 1)
    assert "<body class='nat-modal'>" in background
    assert "body.nat-modal::before" in background
    assert "inert aria-hidden='true'>" in background
    assert "Verwaltung der Liegenschaften" in background
    assert f"<td>{SECOND_NAME}</td>" in background
    assert background.endswith("</form>")
    assert "open role='alertdialog' aria-modal='true'" in dialog
    assert "action='/confirm'" in dialog and "action='/event'" not in dialog
    assert "modal.showModal()" in dialog and "e.preventDefault()" in dialog
    assert "modal.querySelector('button[value=cancel]').click()" in dialog
    assert revision(background) == revision(dialog)
    assert request() == first

    # A modal owns the event loop: no other application action may dispatch.
    assert click(page, "Liegenschaften", **{field: SECOND_NAME}) == first
    assert answer(first, "invalid") == first
    page = answer(first, "cancel")
    assert f"<td>{SECOND_NAME}</td>" in page
    assert "<dialog id='nat-confirm'" not in page
    assert "inert aria-hidden='true'>" not in page

    second = click(page, "Löschen", **{field: SECOND_NAME})
    assert revision(second) != revision(first)
    assert answer(first, "accept") == second
    page = answer(second, "accept")
    assert f"<td>{SECOND_NAME}</td>" not in page
    assert f"<td>{NAME}</td>" in page and "Gelöscht." in page
    answer(second, "accept", expected_status=404)
    assert request() == page
    return page


def save_fields(page, entries, selectors=()):
    fields = re.findall(r"<input type='text' name='(v\d+)'", page)
    choices = re.findall(r"<select name='(v\d+)'", page)
    assert len(fields) == len(entries), fields
    assert len(choices) == len(selectors), choices
    values = dict(zip(fields, entries))
    values.update(dict(zip(choices, selectors)))
    page = click(page, "Speichern", **values)
    assert "Gespeichert." in page
    return page


def choose(page, index, value):
    selector = re.findall(r"<select name='(v\d+)'", page)[index]
    return request(dict(form_values(page) | {selector: str(value)}, revision=revision(page),
                        event_target=selector[1:], event_row=0))


def check_payment_filters(page):
    # Two lease IDs and three distinct years, including the already imported
    # 2026 bank payments. The filter selects the editor's default lease too.
    page = save_fields(page, ("2027-01-04", "33", "Year 2027", ""), ("1", "1", "1"))
    page = save_fields(page, ("2025-01-04", "44", "Year 2025", ""), ("1", "1", "2"))
    assert "4 Zahlungen" in page and "Gesamt: 1778,00 €" in page
    rows = transaction_rows(page)
    assert "Datum ↑" in page
    assert [row[2] for row in rows] == ["2025-01-04", "2026-01-02", "2026-01-02", "2027-01-04"]
    assert int(rows[1][0]) < int(rows[2][0])  # deterministic equal-date ordering
    page = select_row(page, "Year 2025")
    previous = page
    info = re.findall(r"<input type='text' name='(v\d+)'", page)[-1]
    page = column_click(page, 3, **{info: "Unsaved editor value"})
    assert "Datum ↓" in page and transaction_rows(page) == rows[::-1]
    selected = re.search(r"<tr class='selected'[^>]*>(.*?)</tr>", page, re.S)
    assert selected and "<td>Year 2025</td>" in selected.group(1)
    assert form_values(page)[info] == "Unsaved editor value"
    page = column_click(previous, 3)
    assert "Previous view expired" in page and transaction_rows(page) == rows[::-1]
    target = re.search(r"onclick='natSend\((\d+),0,3\)'", page).group(1)
    page = column_click(page, 4, target)  # amount is not clickable
    assert "Datum ↓" in page and transaction_rows(page) == rows[::-1]
    year = re.findall(r"<select[^>]*>(.*?)</select>", page, re.S)[1]
    assert re.findall(r">(20\d\d)</option>", year) == ["2027", "2026", "2025"]
    page = choose(page, 0, 3)  # second lease
    assert "1 Zahlung" in page and "<td>44,00</td>" in page and "Datum ↓" in page
    page = choose(page, 1, 3)  # 2026
    assert "0 Zahlungen" in page and "<td>44,00</td>" not in page
    assert "Gesamt: 0,00 €" in page
    assert ">Alle löschen</button>" not in page and ">Bankumsätze zuordnen</button>" not in page
    page = choose(page, 0, 2)  # first lease, 2026 retained
    assert "2 Zahlungen" in page and page.count("<td>850,50</td>") == 2
    assert "Gesamt: 1701,00 €" in page
    assert "Datum ↓" in page and transaction_rows(page) == rows[1:3][::-1]
    page = column_click(page, 3)
    assert "Datum ↑" in page and transaction_rows(page) == rows[1:3]
    # The single-record editor still supports manual deletion.
    page = choose(page, 1, 1)
    page = select_row(page, "Year 2027")
    dialog = click(page, "Löschen")
    page = answer(dialog, "cancel")
    assert "Gesamt: 1734,00 €" in page
    page = answer(click(page, "Löschen"), "accept")
    assert "Gesamt: 1701,00 €" in page
    page = choose(page, 0, 3)
    page = select_row(page, "Year 2025")
    page = answer(click(page, "Löschen"), "accept")
    assert "0 Zahlungen" in page and "Gesamt: 0,00 €" in page
    page = choose(page, 0, 1)
    assert "2 Zahlungen" in page and "Gesamt: 1701,00 €" in page
    return page


def create_matching_payments(page, check_cancel=False):
    page = click(page, "Kontoumsätze")
    if check_cancel:
        page = click(page, "Neue Zahlung erstellen")
        assert "Bitte zuerst einen Kontoumsatz auswählen." in page
        page = select_row(page, "Gebühr")
        page = click(page, "Neue Zahlung erstellen")
        assert "Bitte eine gebuchte EUR-Einnahme auswählen." in page
        page = column_click(page, 3)
    ids = [row[0] for row in transaction_rows(page) if row[5] == "850,50"]
    assert len(ids) == 2
    for i, source_id in enumerate(ids):
        page = select_row(page, source_id)
        original = page
        page = click(page, "Neue Zahlung erstellen")
        background, modal = page.split("<dialog id='nat-custom'", 1)
        assert f"Neue Zahlung aus Kontoumsatz #{source_id}" in modal
        assert "inert aria-hidden='true'" in background
        assert transaction_rows(background) == transaction_rows(original)
        assert "Mietvertrag anhand der IBAN" in modal
        values = form_values(modal)
        selector = re.search(r"<select name='(v\d+)'", modal).group(1)
        assert values[selector] == "1"
        fields = re.findall(r"<input type='text' name='(v\d+)'", modal)
        assert values[fields[0]] == "2026-01-02" and values[fields[1]] == "850,50"
        assert "Miete;" in values[fields[2]]
        if check_cancel and i == 0:
            page = click(modal, "Abbrechen", path="/dialog-event", **{fields[1]: "1"})
            assert "<dialog id='nat-custom'" not in page
            assert transaction_rows(page) == transaction_rows(original)
            assert not highlighted_transactions(page)
            page = click(page, "Neue Zahlung erstellen")
            modal = page.split("<dialog id='nat-custom'", 1)[1]
            fields = re.findall(r"<input type='text' name='(v\d+)'", modal)
            page = click(modal, "Speichern", path="/dialog-event", **{fields[1]: "0"})
            assert "Betrag muss positiv sein" in page and "<dialog id='nat-custom'" in page
            modal = page.split("<dialog id='nat-custom'", 1)[1]
            fields = re.findall(r"<input type='text' name='(v\d+)'", modal)
            page = click(modal, "Speichern", path="/dialog-event", **{fields[1]: "850,50"})
        else:
            page = click(modal, "Speichern", path="/dialog-event")
        assert "<dialog id='nat-custom'" not in page
        assert transaction_rows(page) == transaction_rows(original)
        assert len(highlighted_transactions(page)) == i + 1 and source_id in highlighted_transactions(page)
        page = select_row(page, source_id)
        page = click(page, "Neue Zahlung erstellen")
        assert "bereits eine Zahlung zugeordnet" in page
    return click(page, "Zahlungen")


def check_rent_totals(page):
    page = click(page, "Mietforderungen")
    assert "Gesamt: 0,00 €" in page
    page = save_fields(page, ("2026-01-01", "850", "120,50", "Total rent 2026"), ("1", "1", "1"))
    page = save_fields(page, ("2025-01-01", "800", "100", "Total rent 2025"), ("1", "1", "2"))
    assert "Gesamt: 1870,50 €" in page
    page = choose(page, 0, 2)
    assert "Gesamt: 970,50 €" in page
    page = choose(page, 1, 2)  # 2025, first lease: no matching demands
    assert "Gesamt: 0,00 €" in page
    page = choose(page, 0, 1)
    assert "Gesamt: 900,00 €" in page
    page = select_row(page, "Total rent 2025")
    page = answer(click(page, "Löschen"), "accept")
    page = choose(page, 1, 1)
    page = select_row(page, "Total rent 2026")
    page = answer(click(page, "Löschen"), "accept")
    assert "Gesamt: 0,00 €" in page
    return page


def check_assignment(page, create, persisted):
    if create:
        page = click(page, "Gebäude")
        page = save_fields(page, ("Synthetic building", "", "", ""), ("1",))
        page = click(page, "Einheiten")
        page = save_fields(page, ("Synthetic unit", "70", "0", ""), ("1",))
        page = click(page, "Mieter")
        page = save_fields(page, ("", "", "Synthetic tenant", "", "", "",
                                  "de12 5001 0517 0648 4898 90", "", ""))
        page = click(page, "Mietverträge")
        page = save_fields(page, ("2026-01-01", "", "850", "0", "0", ""), ("1", "1"))
        page = save_fields(page, ("2025-01-01", "2025-12-31", "850", "0", "0", ""), ("1", "1"))
        page = check_rent_totals(page)
    page = click(page, "Zahlungen")
    if create:
        assert "Gesamt: 0,00 €" in page
        page = create_matching_payments(page, check_cancel=True)
    expected = 2 if create or persisted else 0
    assert "Gesamt: " + ("1701,00" if expected else "0,00") + " €" in page
    assert ">Bankumsätze zuordnen</button>" not in page and ">Alle löschen</button>" not in page
    assert page.count("<td>850,50</td>") == expected
    linked_ids = {row[-1] for row in transaction_rows(page) if row[-1]}
    page = click(page, "Kontoumsätze")
    assert highlighted_transactions(page) == linked_ids
    assert f"{expected} zugeordnet (gelb)" in page
    page = column_click(page, 4)
    assert highlighted_transactions(page) == linked_ids
    page = click(page, "Zahlungen")
    if create:
        page = check_payment_filters(page)
        page = check_invoice_from_bank(page)
        page = check_bank_delete(page)
    return page


def transaction_rows(page):
    from html import unescape
    body = re.search(r"<tbody>(.*?)</tbody>", page, re.S).group(1)
    return [[unescape(cell) for cell in re.findall(r"<td>(.*?)</td>", row, re.S)]
            for row in re.findall(r"<tr[^>]*>(.*?)</tr>", body, re.S)]


def highlighted_transactions(page):
    body = re.search(r"<tbody>(.*?)</tbody>", page, re.S).group(1)
    return {re.search(r"<td>(\d+)</td>", cells).group(1)
            for attrs, cells in re.findall(r"<tr([^>]*)>(.*?)</tr>", body, re.S)
            if "background-color:rgb(255,242,170)" in attrs}


def check_invoice_filters(page):
    # The bank-linked invoice belongs to the first building in 2026.
    assert "Gesamt: 1234,56 €" in page and "Rechnungsdatum ↑" in page
    page = click(page, "Gebäude")
    page = save_fields(page, ("Second invoice building", "", "", ""), ("1",))
    page = click(page, "Rechnungen")
    page = save_fields(page, ("INV-FUTURE", "2027-01-04", "", "alpha", "25,44", ""),
                       ("1", "1", "1"))
    page = save_fields(page, ("INV-PAST", "2025-01-04", "", "Zebra", "40", ""),
                       ("1", "1", "2"))
    rows = transaction_rows(page)
    assert [row[1] for row in rows] == ["INV-PAST", "INV-BANK-1", "INV-FUTURE"]
    assert "Gesamt: 1300,00 €" in page
    page = column_click(page, 4)
    assert "Rechnungsdatum ↓" in page and transaction_rows(page) == rows[::-1]
    page = select_row(page, "INV-FUTURE")
    info = re.findall(r"<input type='text' name='(v\d+)'", page)[-1]
    page = column_click(page, 6, **{info: "unsaved draft"})
    assert "Lieferant ↑" in page and form_values(page)[info] == "unsaved draft"
    assert [row[5] for row in transaction_rows(page)] == ["alpha", "Müller", "Zebra"]
    assert re.search(r"<tr class='selected'[^>]*>.*?<td>INV-FUTURE</td>", page, re.S)
    page = column_click(page, 6)
    assert "Lieferant ↓" in page
    assert [row[5] for row in transaction_rows(page)] == ["Zebra", "Müller", "alpha"]
    page = choose(page, 0, 2)  # first building, all years
    assert [row[1] for row in transaction_rows(page)] == ["INV-BANK-1", "INV-FUTURE"]
    assert "Gesamt: 1260,00 €" in page
    page = choose(page, 1, 2)  # 2027, first building
    assert [row[1] for row in transaction_rows(page)] == ["INV-FUTURE"]
    assert "Gesamt: 25,44 €" in page
    page = choose(page, 0, 3)  # second building, 2027: empty
    assert transaction_rows(page) == [] and "Gesamt: 0,00 €" in page
    page = choose(page, 1, 4)  # second building, 2025
    assert [row[1] for row in transaction_rows(page)] == ["INV-PAST"]
    page = select_row(page, "INV-PAST")
    amount = re.findall(r"<input type='text' name='(v\d+)'", page)[4]
    page = click(page, "Speichern", **{amount: "41,00"})
    assert "Gespeichert." in page and "Gesamt: 41,00 €" in page
    assert "Lieferant ↓" in page and [row[1] for row in transaction_rows(page)] == ["INV-PAST"]
    page = select_row(page, "INV-PAST")
    page = answer(click(page, "Löschen"), "accept")
    assert transaction_rows(page) == [] and "Gesamt: 0,00 €" in page
    assert "<option value='4' selected>2025</option>" in page
    page = choose(page, 0, 1)
    page = choose(page, 1, 1)
    page = select_row(page, "INV-FUTURE")
    page = answer(click(page, "Löschen"), "accept")
    assert [row[1] for row in transaction_rows(page)] == ["INV-BANK-1"]
    assert "Gesamt: 1234,56 €" in page
    # Remove the synthetic second building, leaving the original fixture intact.
    page = click(page, "Gebäude")
    page = select_row(page, "Second invoice building")
    page = answer(click(page, "Löschen"), "accept")
    return page


def check_invoice_from_bank(page):
    page = click(page, "Kontoumsätze")
    page = click(page, "Neue Rechnung erstellen")
    assert "Bitte zuerst einen Kontoumsatz auswählen." in page
    page = column_click(page, 6)
    page = column_click(page, 6)
    assert "Betrag ↓" in page
    page = select_row(page, "Gebühr")
    source_id = next(row[0] for row in transaction_rows(page) if row[4] == "Gebühr")
    original = page
    page = click(page, "Neue Rechnung erstellen")
    background, dialog = page.split("<dialog id='nat-custom'", 1)
    assert "inert aria-hidden='true'" in background and "0 Rechnungen (braun)" in background
    assert transaction_rows(background) == transaction_rows(original)
    assert f"Neue Rechnung aus Kontoumsatz #{source_id}" in dialog
    assert "action='/dialog-event'" in dialog
    fields = re.findall(r"<input type='text' name='(v\d+)'", dialog)
    values = form_values(dialog)
    assert [values[field] for field in fields] == ["", "2026-02-03", "", "Müller", "1234,56", "Gebühr"]
    assert click(original, "Rechnungen") == page  # covered application remains inert
    page = click(dialog, "Abbrechen", path="/dialog-event", **{fields[0]: "DISCARD"})
    assert "<dialog id='nat-custom'" not in page and "0 Rechnungen (braun)" in page
    assert transaction_rows(page) == transaction_rows(original)
    assert "<tr class='selected'" in page
    # Invalid data leaves the same dialog open without creating an invoice.
    page = click(page, "Neue Rechnung erstellen")
    dialog = page.split("<dialog id='nat-custom'", 1)[1]
    selector = re.search(r"<select name='(v\d+)'", dialog).group(1)
    page = click(dialog, "Speichern", path="/dialog-event", **{selector: "1"})
    assert "Pflichtfeld" in page and "0 Rechnungen (braun)" in page
    dialog = page.split("<dialog id='nat-custom'", 1)[1]
    fields = re.findall(r"<input type='text' name='(v\d+)'", dialog)
    page = click(dialog, "Speichern", path="/dialog-event", **{fields[0]: "INV-BANK-1"})
    assert "<dialog id='nat-custom'" not in page
    assert "1 Rechnung (braun)" in page and "background-color:rgb(224,194,158)" in page
    assert "Betrag ↓" in page and transaction_rows(page) == transaction_rows(original)
    filters = re.findall(r"<select name='(v\d+)'", original)
    assert [form_values(page)[name] for name in filters] == [form_values(original)[name] for name in filters]
    page = click(page, "Rechnungen")
    assert any(row[1] == "INV-BANK-1" and row[-1] == source_id for row in transaction_rows(page))
    page = check_invoice_filters(page)
    page = click(page, "Kontoumsätze")
    assert "Betrag ↓" in page and transaction_rows(page) == transaction_rows(original)
    assert len(highlighted_transactions(page)) == 2
    page = select_row(page, "Gebühr")
    page = click(page, "Neue Rechnung erstellen")
    assert "bereits eine Rechnung zugeordnet" in page
    return click(page, "Zahlungen")


def column_click(page, column, target=None, **fields):
    if target is None:
        target = re.search(rf"onclick='natSend\((\d+),0,{column}\)'", page).group(1)
    return request(dict(form_values(page) | fields, revision=revision(page), event_target=target,
                        event_row=0, event_column=column))


def check_bank_sorting(page):
    rows = transaction_rows(page)
    assert len(rows) == 6 and "Buchungstag ↑" in page
    assert "Gesamt: 452,44 €" in page
    assert [row[2] for row in rows] == sorted(row[2] for row in rows)
    previous = page
    page = column_click(page, 3)
    assert "Buchungstag ↓" in page and transaction_rows(page) == rows[::-1]
    assert "Gesamt: 452,44 €" in page
    replay = column_click(previous, 3)
    assert "Previous view expired" in replay and transaction_rows(replay) == rows[::-1]
    page = column_click(replay, 4)
    names = [row[3] for row in transaction_rows(page)]
    assert "Zahlungspartner ↑" in page and names == ["alpha", "Müller", "Müller", "Müller", "Müller", "Zebra"]
    page = column_click(page, 4)
    assert "Zahlungspartner ↓" in page and [row[3] for row in transaction_rows(page)] == names[::-1]
    before = transaction_rows(page)
    target = re.search(r"onclick='natSend\((\d+),0,4\)'", page).group(1)
    page = column_click(page, 5, target)  # non-clickable column
    assert transaction_rows(page) == before
    page = column_click(page, 999, target)
    assert transaction_rows(page) == before
    page = column_click(page, 8)
    dates = [row[7] for row in transaction_rows(page)]
    assert "Wertstellung ↑" in page and dates == sorted(dates)
    page = column_click(page, 6)
    from decimal import Decimal
    amounts = [Decimal(row[5].replace(".", "").replace(",", ".")) for row in transaction_rows(page)]
    assert "Betrag ↑" in page and amounts == sorted(amounts)
    page = select_row(page, "alpha")
    assert re.search(r"<tr class='selected'", page)
    page = column_click(page, 1)
    ids = [int(row[0]) for row in transaction_rows(page)]
    assert ids == sorted(ids) and "ID ↑" in page and "<tr class='selected'" not in page
    assert re.search(r"<input type='text'[^>]*value=''", page)
    page = column_click(page, 3)
    assert "Buchungstag ↑" in page and transaction_rows(page) == rows
    return page


def check_bank_delete(page):
    before = transaction_rows(page)
    assert len(before) == 2 and all(row[-1] for row in before)
    # A second, empty account makes the active filter hide all transactions.
    page = click(page, "Bankkonten")
    fields = re.findall(r"<input type='text' name='(v\d+)'", page)
    page = click(page, "Speichern", **dict(zip(fields, (
        "Other deletion filter", "Example bank", "Example holder", "DE12500105170648489890", "", "EUR", ""))))
    assert "<td>Other deletion filter</td>" in page
    page = click(page, "Kontoumsätze")
    page = choose(page, 0, 3)
    assert "0 Kontoumsätze" in page and "Gesamt: 0,00 €" in page
    dialog = click(page, "Alle löschen")
    assert "Alle 6 Kontoumsätze wirklich löschen?" in dialog
    assert "alle Bankkonten und Jahre" in dialog and "Umsatzverknüpfungen werden entfernt" in dialog
    page = answer(dialog, "cancel")
    page = choose(page, 0, 1)
    assert "6 Kontoumsätze" in page and "Gesamt: 452,44 €" in page
    page = choose(page, 0, 3)
    dialog = click(page, "Alle löschen")
    page = answer(dialog, "accept")
    assert "6 Kontoumsätze gelöscht. Zahlungen und Rechnungen bleiben erhalten." in page
    assert "0 Kontoumsätze" in page
    answer(dialog, "accept", expected_status=404)
    page = choose(page, 0, 1)
    assert "0 Kontoumsätze" in page and "Gesamt: 0,00 €" in page
    page = click(page, "Alle löschen")
    assert "Keine Kontoumsätze vorhanden." in page and "<dialog id='nat-confirm'" not in page
    page = click(page, "Bankkonten")
    assert "<td>Synthetic bank account</td>" in page and "<td>Other deletion filter</td>" in page
    page = click(page, "Rechnungen")
    assert any(row[1] == "INV-BANK-1" and row[-1] == "" for row in transaction_rows(page))
    page = click(page, "Zahlungen")
    assert transaction_rows(page) == [row[:-1] + [""] for row in before]
    # Reimport with unchanged detached payments: do not duplicate them.
    page = click(page, "Umsatzimport")
    field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
    for filename, count in (("bank_camt_v8.csv", 4), ("bank_camt_v8_sorting.csv", 2)):
        path = str(Path(__file__).resolve().parents[1] / "fixtures" / filename)
        page = click(page, "Importieren", **{field: path})
        assert f"{count} neu, 0 bereits vorhanden" in page
    page = click(page, "Zahlungen")
    assert page.count("<td>850,50</td>") == 2 and "Gesamt: 1701,00 €" in page
    assert all(not row[-1] for row in transaction_rows(page))
    # Reimport itself creates no payments. Remove the two detached records
    # individually, then explicitly recreate their links using the dialogs.
    for row in transaction_rows(page):
        page = select_row(page, row[0])
        page = answer(click(page, "Löschen"), "accept")
    assert "Gesamt: 0,00 €" in page
    page = create_matching_payments(page)
    assert "Gesamt: 1701,00 €" in page
    return page


def check_banking(page, create, persisted):
    page = click(page, "Bankkonten")
    account = "Synthetic bank account"
    assert (f"<td>{account}</td>" in page) == persisted
    if create:
        fields = re.findall(r"<input type='text' name='(v\d+)'", page)
        assert len(fields) == 7, fields
        page = click(page, "Speichern", **dict(zip(fields, (
            account, "Example bank", "Example holder", "DE89370400440532013000", "", "EUR", ""))))
        assert f"<td>{account}</td>" in page
        page = click(page, "Umsatzimport")
        field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
        filename = str(Path(__file__).resolve().parents[1] / "fixtures" / "bank_camt_v8.csv")
        page = click(page, "Importieren", **{field: filename})
        assert "4 neu, 0 bereits vorhanden, 1 vorgemerkt" in page
        page = click(page, "Importieren", **{field: filename})
        assert "0 neu, 4 bereits vorhanden, 1 vorgemerkt" in page
        filename = str(Path(__file__).resolve().parents[1] / "fixtures" / "bank_camt_v8_sorting.csv")
        page = click(page, "Importieren", **{field: filename})
        assert "2 neu, 0 bereits vorhanden, 0 vorgemerkt" in page
    page = click(page, "Kontoumsätze")
    expected = 6 if create or persisted else 0
    assert f"{expected} Kontoumsätze" in page
    assert (page.count("<td>Müller</td>") == 4) == (expected == 6)
    if expected:
        page = check_bank_sorting(page)
        # Select a table row, copy its IBAN (the default field) and choose
        # another column. The detached text entry must reflect the actual cell.
        page = select_row(page, "Müller")
        field = re.search(r"<input type='text' name='(v\d+)'[^>]*value='([^']*)'", page)
        assert field and field.group(2) == "DE12500105170648489890"
        selector = re.findall(r"<select name='(v\d+)'", page)[2]
        page = request(dict(form_values(page) | {selector: "4", field.group(1): "detached edit"},
                            revision=revision(page), event_target=selector[1:], event_row=0))
        assert re.search(r"<input type='text' name='v\d+'[^>]*value='Müller'", page)
        assert page.count("<td>Müller</td>") == 4
    return check_assignment(page, create, persisted)


def check_session(executable, work, create, persisted):
    with subprocess.Popen([executable], cwd=work, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, text=True) as process:
        try:
            assert select.select([process.stdout], [], [], 10)[0], "Startup timeout"
            startup = process.stdout.readline().strip()
            assert startup == f"NAT Web: http://{HOST}/", startup
            dashboard = request()
            assert "ADX | Immobilienverwaltung" in dashboard
            page = click(dashboard, "Liegenschaften")
            assert "Verwaltung der Liegenschaften" in page
            row = f"<td>{NAME}</td>"
            assert (row in page) == persisted
            assert f"<td>{SECOND_NAME}</td>" not in page
            if create:
                for name in (NAME, SECOND_NAME):
                    field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
                    old_page = page
                    page = click(page, "Speichern", **{field: name})
                    assert f"<td>{name}</td>" in page and "Gespeichert." in page

                    # A reload is now a GET and cannot repeat the save.
                    assert request() == page
                    # A stale POST (e.g. another tab or a replay) must not
                    # save twice, nor mutate any current widget state.
                    page = click(old_page, "Speichern", **{field: name})
                    assert "Previous view expired. No action was performed;" in page
                    assert page.count(f"<td>{name}</td>") == 1

                # Two properties leave the parent selector without a selection.
                # A disabled selected option would be omitted from form data.
                page = click(page, "Gebäude")
                selector = re.search(r"<select name='(v\d+)'[^>]*>(.*?)</select>", page, re.S)
                assert selector and "<option value='0' selected hidden>" in selector.group(2)
                field = selector.group(1)
                page = click(page, "Liegenschaften", **{field: "999"})
                assert f"Invalid browser request ({field}): Selector index outside available choices" in page
                assert "Verwaltung der Gebäude" in page
                page = click(page, "Liegenschaften", **{field: "not-an-index"})
                assert f"Invalid browser request ({field}):" in page

                page = click(page, "Liegenschaften", **{field: "0"})
                assert "Invalid browser request" not in page
                assert "Verwaltung der Liegenschaften" in page and row in page
                page = check_confirmation(page)

            page = check_banking(page, create, persisted)
            ended = click(page, "NAT Web beenden")
            assert "NAT Web session ended." in ended
            assert process.wait(timeout=5) == 0
            log = process.stdout.read()
            if create:
                assert f"Invalid browser request ({field}):" in log
                assert "CONSTRAINT_ERROR" in log
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()


if __name__ == "__main__":
    executable = str(Path(sys.argv[1]).resolve())
    persistent = sys.argv[2] == "sqlite"
    with tempfile.TemporaryDirectory() as work:
        check_session(executable, work, create=True, persisted=False)
        check_session(executable, work, create=False, persisted=persistent)
    print(f"PASS: IMO Web ({sys.argv[2]}), navigation, redirect, safe refresh and replay, selector zero, diagnostics, save, modal cancel/accept/replay, bank import, cell copy, typed bank and payment date sorting, complete bank deletion and payment unlinking, payment assignment, lease/year filters, scoped deletion and reassignment, reopen and shutdown")
