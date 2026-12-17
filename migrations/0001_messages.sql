-- Demandes reçues par le formulaire de contact (remplace data/messages.csv)
CREATE TABLE messages (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP, -- heure UTC
  name       TEXT    NOT NULL,
  company    TEXT    NOT NULL DEFAULT '',
  email      TEXT    NOT NULL,
  phone      TEXT    NOT NULL DEFAULT '',
  service    TEXT    NOT NULL DEFAULT '',
  message    TEXT    NOT NULL,
  consent    INTEGER NOT NULL
);
