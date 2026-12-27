CREATE TABLE tenants (
 id INTEGER PRIMARY KEY CHECK(id > 0),
 salutation TEXT NOT NULL,
 first_name TEXT NOT NULL,
 last_name TEXT NOT NULL,
 email TEXT NOT NULL,
 phone TEXT NOT NULL,
 account_name TEXT NOT NULL,
 iban TEXT NOT NULL,
 bic TEXT NOT NULL,
 info TEXT NOT NULL);
