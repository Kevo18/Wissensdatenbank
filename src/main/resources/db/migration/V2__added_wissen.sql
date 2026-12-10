-- =====================================================================
--  Technische Wissensdatenbank – SQLite-Version (Flyway-Migration)
--  Schema + Inhalte: 13 Kategorien, 57 Artikel, 151 Tags.
--
--  Volltextsuche über FTS5 (in sqlite-jdbc enthalten), z. B.:
--    SELECT a.id, a.slug, a.titel,
--           snippet(artikel_fts, 2, '<mark>', '</mark>', ' … ', 20) AS ausschnitt
--    FROM artikel_fts
--    JOIN artikel a ON a.id = artikel_fts.rowid
--    WHERE artikel_fts MATCH 'drucker* wlan*'
--    ORDER BY bm25(artikel_fts, 10.0, 4.0, 1.0)
--    LIMIT 20;
--  ("wort*" = Wortanfang; Umlaute werden ignoriert: "schlussel" findet "Schlüssel")
-- =====================================================================


CREATE TABLE kategorien (
                            id            INTEGER PRIMARY KEY AUTOINCREMENT,
                            slug          TEXT    NOT NULL UNIQUE,
                            name          TEXT    NOT NULL,
                            beschreibung  TEXT,
                            icon          TEXT,
                            parent_id     INTEGER REFERENCES kategorien(id) ON DELETE SET NULL,
                            sortierung    INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE artikel (
                         id               INTEGER PRIMARY KEY AUTOINCREMENT,
                         slug             TEXT    NOT NULL UNIQUE,
                         titel            TEXT    NOT NULL,
                         zusammenfassung  TEXT    NOT NULL,
                         inhalt           TEXT    NOT NULL,          -- Markdown
                         kategorie_id     INTEGER NOT NULL REFERENCES kategorien(id),
                         schwierigkeit    TEXT    NOT NULL DEFAULT 'einsteiger'
                             CHECK (schwierigkeit IN ('einsteiger', 'fortgeschritten', 'experte')),
                         aufrufe          INTEGER NOT NULL DEFAULT 0,
                         veroeffentlicht  INTEGER NOT NULL DEFAULT 1,  -- 1 = ja, 0 = nein
                         erstellt_am      TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP,
                         aktualisiert_am  TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX artikel_kategorie_idx ON artikel (kategorie_id);

-- Für welche Betriebssysteme gilt ein Artikel?
CREATE TABLE artikel_betriebssysteme (
                                         artikel_id      INTEGER NOT NULL REFERENCES artikel(id) ON DELETE CASCADE,
                                         betriebssystem  TEXT    NOT NULL
                                             CHECK (betriebssystem IN ('windows', 'macos', 'linux', 'android', 'ios')),
                                         PRIMARY KEY (artikel_id, betriebssystem)
);

CREATE TABLE tags (
                      id    INTEGER PRIMARY KEY AUTOINCREMENT,
                      name  TEXT    NOT NULL UNIQUE
);

CREATE TABLE artikel_tags (
                              artikel_id  INTEGER NOT NULL REFERENCES artikel(id) ON DELETE CASCADE,
                              tag_id      INTEGER NOT NULL REFERENCES tags(id)    ON DELETE CASCADE,
                              PRIMARY KEY (artikel_id, tag_id)
);

-- "Siehe auch"
CREATE TABLE verwandte_artikel (
                                   artikel_id   INTEGER NOT NULL REFERENCES artikel(id) ON DELETE CASCADE,
                                   verwandt_id  INTEGER NOT NULL REFERENCES artikel(id) ON DELETE CASCADE,
                                   PRIMARY KEY (artikel_id, verwandt_id),
                                   CHECK (artikel_id <> verwandt_id)
);

-- "War dieser Artikel hilfreich?"
CREATE TABLE artikel_feedback (
                                  id           INTEGER PRIMARY KEY AUTOINCREMENT,
                                  artikel_id   INTEGER NOT NULL REFERENCES artikel(id) ON DELETE CASCADE,
                                  hilfreich    INTEGER NOT NULL,              -- 1 = ja, 0 = nein
                                  kommentar    TEXT,
                                  erstellt_am  TEXT    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX feedback_artikel_idx ON artikel_feedback (artikel_id);

-- ---------------------------------------------------------------------
-- Volltextsuche (FTS5). Die Trigger halten den Suchindex automatisch
-- aktuell, auch für Artikel, die eure App später anlegt oder ändert.
-- ---------------------------------------------------------------------
CREATE VIRTUAL TABLE artikel_fts USING fts5(
  titel, zusammenfassung, inhalt,
  content = 'artikel', content_rowid = 'id',
  tokenize = 'unicode61 remove_diacritics 2',
  prefix = '2 3'
);

CREATE TRIGGER artikel_fts_insert AFTER INSERT ON artikel BEGIN
    INSERT INTO artikel_fts (rowid, titel, zusammenfassung, inhalt)
    VALUES (new.id, new.titel, new.zusammenfassung, new.inhalt);
END;

CREATE TRIGGER artikel_fts_delete AFTER DELETE ON artikel BEGIN
    INSERT INTO artikel_fts (artikel_fts, rowid, titel, zusammenfassung, inhalt)
    VALUES ('delete', old.id, old.titel, old.zusammenfassung, old.inhalt);
END;

CREATE TRIGGER artikel_fts_update AFTER UPDATE OF titel, zusammenfassung, inhalt ON artikel BEGIN
    INSERT INTO artikel_fts (artikel_fts, rowid, titel, zusammenfassung, inhalt)
    VALUES ('delete', old.id, old.titel, old.zusammenfassung, old.inhalt);
    INSERT INTO artikel_fts (rowid, titel, zusammenfassung, inhalt)
    VALUES (new.id, new.titel, new.zusammenfassung, new.inhalt);
END;

-- =====================================================================
--  Daten
-- =====================================================================

-- Kategorien
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (1, 'drucker', 'Drucker & Scanner', 'Drucker verbinden, einrichten und Probleme beheben', 'printer', 10);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (2, 'netzwerk', 'Netzwerk & Internet', 'WLAN, IP-Adressen, DNS, Router und Netzwerkdiagnose', 'wifi', 20);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (3, 'windows', 'Windows', 'Einstellungen, Reparatur und Tipps für Windows 10/11', 'windows', 30);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (4, 'linux', 'Linux', 'Kommandozeile, Pakete, Dienste und Rechte unter Linux', 'terminal', 40);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (5, 'macos', 'macOS', 'Apple-Rechner einrichten und bedienen', 'apple', 50);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (6, 'software', 'Software installieren & verwalten', 'Programme installieren, aktualisieren und entfernen', 'package', 60);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (7, 'datenbanken', 'Datenbanken', 'PostgreSQL, MySQL/MariaDB, SQL und Datenbankbetrieb', 'database', 70);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (8, 'sicherheit', 'Sicherheit & Datenschutz', 'Passwörter, Zwei-Faktor, Verschlüsselung, Phishing', 'shield', 80);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (9, 'backup', 'Backup & Datenrettung', 'Daten sichern und gelöschte Dateien wiederherstellen', 'archive', 90);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (10, 'entwicklung', 'Entwicklung & Tools', 'Git, Python, Docker, Node.js, WSL und Editoren', 'code', 100);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (11, 'office', 'Office & E-Mail', 'E-Mail-Konten, PDFs und Büroanwendungen', 'mail', 110);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (12, 'hardware', 'Hardware & Fehlerbehebung', 'PC-Probleme, Monitore, Bluetooth, Festplatten', 'cpu', 120);
INSERT INTO kategorien (id, slug, name, beschreibung, icon, sortierung) VALUES (13, 'mobil', 'Smartphone & Tablet', 'Android und iPhone mit dem PC nutzen und sichern', 'phone', 130);

-- Tags
INSERT INTO tags (id, name) VALUES (1, 'drucker');
INSERT INTO tags (id, name) VALUES (2, 'wlan');
INSERT INTO tags (id, name) VALUES (3, 'usb');
INSERT INTO tags (id, name) VALUES (4, 'treiber');
INSERT INTO tags (id, name) VALUES (6, 'airprint');
INSERT INTO tags (id, name) VALUES (9, 'cups');
INSERT INTO tags (id, name) VALUES (10, 'ipp');
INSERT INTO tags (id, name) VALUES (11, 'kommandozeile');
INSERT INTO tags (id, name) VALUES (13, 'spooler');
INSERT INTO tags (id, name) VALUES (14, 'warteschlange');
INSERT INTO tags (id, name) VALUES (16, 'offline');
INSERT INTO tags (id, name) VALUES (18, 'fehlerbehebung');
INSERT INTO tags (id, name) VALUES (19, 'ip-adresse');
INSERT INTO tags (id, name) VALUES (20, 'netzwerk');
INSERT INTO tags (id, name) VALUES (22, 'dns');
INSERT INTO tags (id, name) VALUES (24, 'internet');
INSERT INTO tags (id, name) VALUES (27, 'ping');
INSERT INTO tags (id, name) VALUES (28, 'traceroute');
INSERT INTO tags (id, name) VALUES (29, 'diagnose');
INSERT INTO tags (id, name) VALUES (32, 'router');
INSERT INTO tags (id, name) VALUES (33, 'geschwindigkeit');
INSERT INTO tags (id, name) VALUES (34, 'mesh');
INSERT INTO tags (id, name) VALUES (36, 'portfreigabe');
INSERT INTO tags (id, name) VALUES (37, 'nat');
INSERT INTO tags (id, name) VALUES (38, 'fritzbox');
INSERT INTO tags (id, name) VALUES (39, 'server');
INSERT INTO tags (id, name) VALUES (40, 'windows');
INSERT INTO tags (id, name) VALUES (41, 'reparatur');
INSERT INTO tags (id, name) VALUES (42, 'sfc');
INSERT INTO tags (id, name) VALUES (43, 'dism');
INSERT INTO tags (id, name) VALUES (44, 'chkdsk');
INSERT INTO tags (id, name) VALUES (46, 'update');
INSERT INTO tags (id, name) VALUES (49, 'autostart');
INSERT INTO tags (id, name) VALUES (50, 'performance');
INSERT INTO tags (id, name) VALUES (52, 'screenshot');
INSERT INTO tags (id, name) VALUES (53, 'tastenkuerzel');
INSERT INTO tags (id, name) VALUES (55, 'benutzer');
INSERT INTO tags (id, name) VALUES (56, 'konto');
INSERT INTO tags (id, name) VALUES (57, 'administrator');
INSERT INTO tags (id, name) VALUES (60, 'produktivitaet');
INSERT INTO tags (id, name) VALUES (61, 'linux');
INSERT INTO tags (id, name) VALUES (62, 'paketmanager');
INSERT INTO tags (id, name) VALUES (63, 'apt');
INSERT INTO tags (id, name) VALUES (64, 'dnf');
INSERT INTO tags (id, name) VALUES (65, 'flatpak');
INSERT INTO tags (id, name) VALUES (66, 'software');
INSERT INTO tags (id, name) VALUES (67, 'ssh');
INSERT INTO tags (id, name) VALUES (68, 'sicherheit');
INSERT INTO tags (id, name) VALUES (72, 'systemd');
INSERT INTO tags (id, name) VALUES (73, 'dienste');
INSERT INTO tags (id, name) VALUES (74, 'logs');
INSERT INTO tags (id, name) VALUES (77, 'rechte');
INSERT INTO tags (id, name) VALUES (78, 'chmod');
INSERT INTO tags (id, name) VALUES (79, 'chown');
INSERT INTO tags (id, name) VALUES (82, 'speicherplatz');
INSERT INTO tags (id, name) VALUES (83, 'festplatte');
INSERT INTO tags (id, name) VALUES (86, 'cron');
INSERT INTO tags (id, name) VALUES (87, 'automatisierung');
INSERT INTO tags (id, name) VALUES (89, 'macos');
INSERT INTO tags (id, name) VALUES (91, 'homebrew');
INSERT INTO tags (id, name) VALUES (92, 'installation');
INSERT INTO tags (id, name) VALUES (95, 'umsteiger');
INSERT INTO tags (id, name) VALUES (98, 'winget');
INSERT INTO tags (id, name) VALUES (101, 'deinstallation');
INSERT INTO tags (id, name) VALUES (102, 'aufraeumen');
INSERT INTO tags (id, name) VALUES (105, 'grafikkarte');
INSERT INTO tags (id, name) VALUES (106, 'geraetemanager');
INSERT INTO tags (id, name) VALUES (107, 'postgresql');
INSERT INTO tags (id, name) VALUES (108, 'datenbank');
INSERT INTO tags (id, name) VALUES (110, 'docker');
INSERT INTO tags (id, name) VALUES (112, 'sql');
INSERT INTO tags (id, name) VALUES (115, 'psql');
INSERT INTO tags (id, name) VALUES (117, 'backup');
INSERT INTO tags (id, name) VALUES (118, 'pg_dump');
INSERT INTO tags (id, name) VALUES (119, 'restore');
INSERT INTO tags (id, name) VALUES (122, 'pg_hba');
INSERT INTO tags (id, name) VALUES (123, 'firewall');
INSERT INTO tags (id, name) VALUES (125, 'mysql');
INSERT INTO tags (id, name) VALUES (126, 'mariadb');
INSERT INTO tags (id, name) VALUES (131, 'grundlagen');
INSERT INTO tags (id, name) VALUES (132, 'join');
INSERT INTO tags (id, name) VALUES (135, 'index');
INSERT INTO tags (id, name) VALUES (136, 'explain');
INSERT INTO tags (id, name) VALUES (138, 'passwort');
INSERT INTO tags (id, name) VALUES (139, 'passwortmanager');
INSERT INTO tags (id, name) VALUES (141, '2fa');
INSERT INTO tags (id, name) VALUES (142, 'passkey');
INSERT INTO tags (id, name) VALUES (144, 'authenticator');
INSERT INTO tags (id, name) VALUES (145, 'phishing');
INSERT INTO tags (id, name) VALUES (146, 'e-mail');
INSERT INTO tags (id, name) VALUES (147, 'betrug');
INSERT INTO tags (id, name) VALUES (149, 'verschluesselung');
INSERT INTO tags (id, name) VALUES (150, 'bitlocker');
INSERT INTO tags (id, name) VALUES (151, 'filevault');
INSERT INTO tags (id, name) VALUES (152, 'luks');
INSERT INTO tags (id, name) VALUES (153, 'datenschutz');
INSERT INTO tags (id, name) VALUES (155, 'datensicherung');
INSERT INTO tags (id, name) VALUES (156, 'strategie');
INSERT INTO tags (id, name) VALUES (157, 'ransomware');
INSERT INTO tags (id, name) VALUES (160, 'dateiversionsverlauf');
INSERT INTO tags (id, name) VALUES (161, 'robocopy');
INSERT INTO tags (id, name) VALUES (163, 'rsync');
INSERT INTO tags (id, name) VALUES (165, 'time-machine');
INSERT INTO tags (id, name) VALUES (166, 'datenrettung');
INSERT INTO tags (id, name) VALUES (167, 'wiederherstellen');
INSERT INTO tags (id, name) VALUES (168, 'photorec');
INSERT INTO tags (id, name) VALUES (169, 'papierkorb');
INSERT INTO tags (id, name) VALUES (170, 'git');
INSERT INTO tags (id, name) VALUES (171, 'versionskontrolle');
INSERT INTO tags (id, name) VALUES (172, 'github');
INSERT INTO tags (id, name) VALUES (173, 'entwicklung');
INSERT INTO tags (id, name) VALUES (174, 'python');
INSERT INTO tags (id, name) VALUES (175, 'venv');
INSERT INTO tags (id, name) VALUES (176, 'pip');
INSERT INTO tags (id, name) VALUES (179, 'container');
INSERT INTO tags (id, name) VALUES (180, 'compose');
INSERT INTO tags (id, name) VALUES (182, 'nodejs');
INSERT INTO tags (id, name) VALUES (183, 'npm');
INSERT INTO tags (id, name) VALUES (184, 'javascript');
INSERT INTO tags (id, name) VALUES (186, 'wsl');
INSERT INTO tags (id, name) VALUES (190, 'vscode');
INSERT INTO tags (id, name) VALUES (191, 'editor');
INSERT INTO tags (id, name) VALUES (194, 'imap');
INSERT INTO tags (id, name) VALUES (195, 'smtp');
INSERT INTO tags (id, name) VALUES (196, 'outlook');
INSERT INTO tags (id, name) VALUES (197, 'thunderbird');
INSERT INTO tags (id, name) VALUES (198, 'pdf');
INSERT INTO tags (id, name) VALUES (199, 'office');
INSERT INTO tags (id, name) VALUES (200, 'dokumente');
INSERT INTO tags (id, name) VALUES (201, 'hardware');
INSERT INTO tags (id, name) VALUES (203, 'boot');
INSERT INTO tags (id, name) VALUES (204, 'pc');
INSERT INTO tags (id, name) VALUES (206, 'langsam');
INSERT INTO tags (id, name) VALUES (208, 'ssd');
INSERT INTO tags (id, name) VALUES (209, 'ram');
INSERT INTO tags (id, name) VALUES (210, 'bluetooth');
INSERT INTO tags (id, name) VALUES (211, 'kopfhoerer');
INSERT INTO tags (id, name) VALUES (212, 'maus');
INSERT INTO tags (id, name) VALUES (213, 'koppeln');
INSERT INTO tags (id, name) VALUES (214, 'monitor');
INSERT INTO tags (id, name) VALUES (215, 'bildschirm');
INSERT INTO tags (id, name) VALUES (216, 'hdmi');
INSERT INTO tags (id, name) VALUES (217, 'displayport');
INSERT INTO tags (id, name) VALUES (218, 'usb-c');
INSERT INTO tags (id, name) VALUES (221, 'smart');
INSERT INTO tags (id, name) VALUES (224, 'smartphone');
INSERT INTO tags (id, name) VALUES (225, 'fotos');
INSERT INTO tags (id, name) VALUES (227, 'android');
INSERT INTO tags (id, name) VALUES (228, 'iphone');
INSERT INTO tags (id, name) VALUES (231, 'icloud');
INSERT INTO tags (id, name) VALUES (232, 'google');

-- Artikel

-- Drucker unter Windows 10/11 einrichten (USB und WLAN)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (1, 'drucker-windows-einrichten', 'Drucker unter Windows 10/11 einrichten (USB und WLAN)', 'So verbindest du einen USB- oder Netzwerkdrucker mit Windows – inklusive manueller Einrichtung per IP-Adresse.', 1, 'einsteiger',
                                                                                                    '
                                                                                                    ## Voraussetzungen
                                                                                                    - Drucker ist eingeschaltet und hat Papier/Tinte.
                                                                                                    - Für WLAN-Drucker: PC und Drucker sind im **selben Netzwerk**.

                                                                                                    ## USB-Drucker
                                                                                                    1. Drucker per USB-Kabel anschließen und einschalten.
                                                                                                    2. Windows sucht den Treiber meist automatisch über Windows Update. Kurz warten.
                                                                                                    3. Prüfen unter **Einstellungen → Bluetooth & Geräte → Drucker & Scanner** (Windows 11) bzw. **Einstellungen → Geräte → Drucker & Scanner** (Windows 10).

                                                                                                    ## WLAN-/Netzwerkdrucker
                                                                                                    1. Drucker ins WLAN bringen: über das Display am Drucker (WLAN-Assistent), per **WPS-Taste** am Router oder mit der App des Herstellers.
                                                                                                    2. Am PC: **Einstellungen → Bluetooth & Geräte → Drucker & Scanner → Gerät hinzufügen**.
                                                                                                    3. Drucker in der Liste auswählen und **Gerät hinzufügen** klicken.

                                                                                                    ### Drucker wird nicht gefunden?
                                                                                                    1. Die IP-Adresse des Druckers herausfinden (Druckerdisplay → Netzwerkeinstellungen, Netzwerkkonfigurationsseite drucken oder in der Geräteliste des Routers).
                                                                                                    2. In „Drucker & Scanner" auf **Manuell hinzufügen** bzw. „Der gewünschte Drucker ist nicht aufgeführt" klicken.
                                                                                                    3. **Drucker unter Verwendung einer TCP/IP-Adresse oder eines Hostnamens hinzufügen** wählen und die IP eintragen.
                                                                                                    4. Treiber auswählen oder den Treiber von der Herstellerseite installieren.

                                                                                                    ## Testseite drucken
                                                                                                    Drucker anklicken → **Druckereigenschaften** → **Testseite drucken**.

                                                                                                    ## Tipps
                                                                                                    - Vergib dem Drucker im Router eine **feste IP (DHCP-Reservierung)** – sonst ist er nach einem Router-Neustart oft „offline".
                                                                                                    - Für Scanfunktion und Tintenstand lohnt sich das Softwarepaket des Herstellers.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (1, 'windows');

-- Drucker unter macOS hinzufügen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (2, 'drucker-macos-einrichten', 'Drucker unter macOS hinzufügen', 'Drucker am Mac über AirPrint, USB oder IP-Adresse einrichten.', 1, 'einsteiger',
                                                                                                    '
                                                                                                    ## Automatisch (AirPrint)
                                                                                                    Die meisten aktuellen Drucker unterstützen **AirPrint** – es ist kein Treiber nötig.
                                                                                                    1. Mac und Drucker im selben Netzwerk.
                                                                                                    2. **Systemeinstellungen → Drucker & Scanner → Drucker, Scanner oder Fax hinzufügen …**
                                                                                                    3. Im Tab **Standard** den Drucker auswählen, bei „Verwenden" **AirPrint** wählen → **Hinzufügen**.

                                                                                                    ## USB
                                                                                                    Drucker anschließen – macOS richtet ihn in der Regel automatisch ein.

                                                                                                    ## Per IP-Adresse
                                                                                                    1. Im Hinzufügen-Fenster den Tab **IP** öffnen.
                                                                                                    2. Adresse eintragen, Protokoll **IPP (Internet Printing Protocol)** wählen (alternativ *HP Jetdirect – Socket* oder *LPD*).
                                                                                                    3. Bei „Verwenden" AirPrint oder den passenden Treiber auswählen.

                                                                                                    ## Fehlerbehebung
                                                                                                    - Drucker aus der Liste entfernen (**–**) und neu hinzufügen.
                                                                                                    - Druckwarteschlange öffnen und hängende Aufträge löschen.
                                                                                                    - Rechtsklick in der Druckerliste → **Drucksystem zurücksetzen** (entfernt alle Drucker!).
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (2, 'macos');

-- Drucker unter Linux mit CUPS einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (3, 'drucker-linux-cups', 'Drucker unter Linux mit CUPS einrichten', 'Drucker unter Linux über die CUPS-Weboberfläche oder per Kommandozeile mit lpadmin einrichten.', 1, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## CUPS installieren und starten
                                                                                                    ```bash
                                                                                                    sudo apt install cups            # Debian/Ubuntu
                                                                                                    sudo dnf install cups            # Fedora
                                                                                                    sudo systemctl enable --now cups
                                                                                                    sudo usermod -aG lpadmin $USER   # Fedora: Gruppe "sys" bzw. "wheel"
                                                                                                    ```
                                                                                                    Danach einmal ab- und wieder anmelden.

                                                                                                    ## Über die Weboberfläche
                                                                                                    1. Browser öffnen: `http://localhost:631`
                                                                                                    2. **Verwaltung → Drucker hinzufügen**, mit deinem Linux-Benutzer anmelden.
                                                                                                    3. Netzwerkdrucker auswählen. Moderne Drucker funktionieren **treiberlos** über *IPP Everywhere*.

                                                                                                    ## Per Kommandozeile (treiberlos)
                                                                                                    ```bash
                                                                                                    # Drucker im Netz suchen
                                                                                                    lpinfo -v
                                                                                                    # Drucker anlegen (IP anpassen)
                                                                                                    sudo lpadmin -p Buero -E -v ipp://192.168.1.50/ipp/print -m everywhere
                                                                                                    # Als Standarddrucker setzen
                                                                                                    lpoptions -d Buero
                                                                                                    ```

                                                                                                    ## Nützliche Befehle
                                                                                                    | Befehl | Zweck |
                                                                                                    |---|---|
                                                                                                    | `lpstat -p -d` | Drucker und Standarddrucker anzeigen |
                                                                                                    | `lp datei.pdf` | Datei drucken |
                                                                                                    | `lpq` | Warteschlange anzeigen |
                                                                                                    | `cancel -a` | Alle Aufträge abbrechen |
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (3, 'linux');

-- Hängende Druckaufträge löschen (Druckwarteschlange leeren)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (4, 'druckwarteschlange-leeren', 'Hängende Druckaufträge löschen (Druckwarteschlange leeren)', 'Wenn ein Druckauftrag festhängt und nichts mehr gedruckt wird: Warteschlange und Spooler zurücksetzen.', 1, 'einsteiger',
                                                                                                    '
                                                                                                    ## Windows
                                                                                                    Erst normal versuchen: Drucker in **Drucker & Scanner** anklicken → **Druckwarteschlange öffnen** → Aufträge abbrechen.

                                                                                                    Hilft das nicht, Spooler zurücksetzen. **Eingabeaufforderung als Administrator** öffnen:
                                                                                                    ```cmd
                                                                                                    net stop spooler
                                                                                                    del /Q /F /S "%systemroot%\System32\spool\PRINTERS\*"
                                                                                                    net start spooler
                                                                                                    ```

                                                                                                    ## macOS
                                                                                                    Dock → Druckersymbol → Aufträge löschen, oder im Terminal:
                                                                                                    ```bash
                                                                                                    cancel -a
                                                                                                    ```

                                                                                                    ## Linux
                                                                                                    ```bash
                                                                                                    cancel -a          # alle eigenen Aufträge
                                                                                                    sudo cancel -a     # alle Aufträge aller Benutzer
                                                                                                    sudo systemctl restart cups
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (4, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (4, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (4, 'linux');

-- Drucker wird als „offline" angezeigt
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (5, 'drucker-offline-beheben', 'Drucker wird als „offline" angezeigt', 'Checkliste, wenn der Drucker offline ist, obwohl er eingeschaltet ist.', 1, 'einsteiger',
                                                                                                    '
                                                                                                    ## Schnellcheck
                                                                                                    1. Drucker aus- und wieder einschalten, 30 Sekunden warten.
                                                                                                    2. Ist der Drucker im WLAN? (Display/WLAN-LED prüfen, ggf. Netzwerkkonfigurationsseite drucken.)
                                                                                                    3. Ist der PC im selben Netzwerk (nicht im Gast-WLAN)?

                                                                                                    ## Häufigste Ursache: IP-Adresse hat sich geändert
                                                                                                    Der Router hat dem Drucker eine neue IP gegeben, Windows nutzt noch die alte.
                                                                                                    - **Lösung dauerhaft:** Im Router für den Drucker eine feste IP reservieren.
                                                                                                    - **Sofort:** Drucker entfernen und neu hinzufügen, oder unter **Druckereigenschaften → Anschlüsse** den Port auf die neue IP ändern.

                                                                                                    ## Windows-spezifisch
                                                                                                    - Warteschlange öffnen → Menü **Drucker** → Haken bei **Drucker offline verwenden** entfernen.
                                                                                                    - **Druckereigenschaften → Anschlüsse → Konfigurieren** → Haken bei **SNMP-Status aktiviert** entfernen. (Manche Drucker melden SNMP fehlerhaft und erscheinen dadurch offline.)
                                                                                                    - Spooler neu starten (siehe Artikel „Druckwarteschlange leeren").

                                                                                                    ## Wenn nichts hilft
                                                                                                    - Druckertreiber deinstallieren und aktuellen Treiber vom Hersteller installieren.
                                                                                                    - Testweise per USB anschließen, um ein Netzwerkproblem auszuschließen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (5, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (5, 'macos');

-- Eigene IP-Adresse herausfinden (lokal und öffentlich)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (6, 'ip-adresse-herausfinden', 'Eigene IP-Adresse herausfinden (lokal und öffentlich)', 'Lokale IP, Gateway und öffentliche IP-Adresse auf jedem Betriebssystem anzeigen.', 2, 'einsteiger',
                                                                                                    '
                                                                                                    ## Lokale vs. öffentliche IP
                                                                                                    - **Lokale IP** (z. B. `192.168.178.23`): Adresse im Heim-/Firmennetz.
                                                                                                    - **Öffentliche IP**: Adresse, mit der dein Router im Internet erscheint.

                                                                                                    ## Windows
                                                                                                    ```cmd
                                                                                                    ipconfig
                                                                                                    ```
                                                                                                    Wichtig: *IPv4-Adresse* und *Standardgateway* (= Router). Ausführlich: `ipconfig /all` (zeigt auch MAC-Adresse und DNS-Server).

                                                                                                    ## macOS
                                                                                                    ```bash
                                                                                                    ipconfig getifaddr en0     # WLAN meist en0
                                                                                                    route -n get default       # Gateway
                                                                                                    ```

                                                                                                    ## Linux
                                                                                                    ```bash
                                                                                                    ip -4 addr show
                                                                                                    hostname -I
                                                                                                    ip route | grep default
                                                                                                    ```

                                                                                                    ## Öffentliche IP
                                                                                                    ```bash
                                                                                                    curl ifconfig.me
                                                                                                    ```
                                                                                                    Oder im Browser eine Seite wie *wieistmeineip.de* aufrufen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (6, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (6, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (6, 'linux');

-- DNS-Cache leeren und DNS-Server ändern
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (7, 'dns-cache-leeren-dns-server-aendern', 'DNS-Cache leeren und DNS-Server ändern', 'Webseiten laden nicht, obwohl Internet da ist? DNS-Cache leeren oder einen anderen DNS-Server nutzen.', 2, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Symptom
                                                                                                    `ping 1.1.1.1` funktioniert, aber Webseiten wie `example.com` lassen sich nicht aufrufen → oft ein **DNS-Problem**.

                                                                                                    ## DNS-Cache leeren
                                                                                                    **Windows** (Eingabeaufforderung):
                                                                                                    ```cmd
                                                                                                    ipconfig /flushdns
                                                                                                    ```
                                                                                                    **macOS**:
                                                                                                    ```bash
                                                                                                    sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
                                                                                                    ```
                                                                                                    **Linux (systemd-resolved)**:
                                                                                                    ```bash
                                                                                                    resolvectl flush-caches
                                                                                                    ```

                                                                                                    ## DNS-Server ändern
                                                                                                    Bekannte öffentliche DNS-Server:
                                                                                                    | Anbieter | IPv4 |
                                                                                                    |---|---|
                                                                                                    | Cloudflare | `1.1.1.1`, `1.0.0.1` |
                                                                                                    | Quad9 (filtert Schadseiten) | `9.9.9.9`, `149.112.112.112` |
                                                                                                    | Google | `8.8.8.8`, `8.8.4.4` |

                                                                                                    - **Windows 11:** Einstellungen → Netzwerk & Internet → WLAN/Ethernet → Hardwareeigenschaften → **DNS-Serverzuweisung → Bearbeiten → Manuell**.
                                                                                                    - **macOS:** Systemeinstellungen → Netzwerk → Verbindung → Details → **DNS**.
                                                                                                    - **Am besten im Router** ändern – dann gilt es für alle Geräte.

                                                                                                    ## Testen
                                                                                                    ```bash
                                                                                                    nslookup example.com
                                                                                                    nslookup example.com 1.1.1.1
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (7, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (7, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (7, 'linux');

-- Netzwerkprobleme eingrenzen mit ping, traceroute und nslookup
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (8, 'netzwerkdiagnose-ping-traceroute', 'Netzwerkprobleme eingrenzen mit ping, traceroute und nslookup', 'Systematisch prüfen, wo eine Verbindung abbricht: eigenes Gerät, Router, Internet oder DNS.', 2, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Von innen nach außen prüfen
                                                                                                    | Schritt | Befehl | Wenn es fehlschlägt … |
                                                                                                    |---|---|---|
                                                                                                    | 1. Eigenes Netzwerk | `ipconfig` / `ip a` | keine IP → WLAN/Kabel/DHCP prüfen |
                                                                                                    | 2. Router | `ping 192.168.178.1` (Gateway) | Problem zwischen Gerät und Router |
                                                                                                    | 3. Internet | `ping 1.1.1.1` | Router hat kein Internet → Provider/Modem |
                                                                                                    | 4. DNS | `ping example.com` | Namensauflösung kaputt → DNS-Artikel |

                                                                                                    Hinweis: Unter Linux/macOS läuft `ping` endlos – mit **Strg+C** beenden oder `ping -c 4` nutzen.

                                                                                                    ## Wo bricht die Route ab?
                                                                                                    ```bash
                                                                                                    tracert example.com      # Windows
                                                                                                    traceroute example.com   # macOS/Linux
                                                                                                    ```
                                                                                                    Zeigt jede Station (Hop). Viele `*` am Ende bedeuten nicht zwingend einen Fehler – manche Server antworten einfach nicht auf Traceroute.

                                                                                                    ## Ist ein bestimmter Port erreichbar?
                                                                                                    **Windows PowerShell:**
                                                                                                    ```powershell
                                                                                                    Test-NetConnection server.example.com -Port 443
                                                                                                    ```
                                                                                                    **Linux/macOS:**
                                                                                                    ```bash
                                                                                                    nc -zv server.example.com 443
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (8, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (8, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (8, 'linux');

-- WLAN ist langsam oder bricht ab – was tun?
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (9, 'wlan-langsam', 'WLAN ist langsam oder bricht ab – was tun?', 'Ursachen für langsames WLAN finden und beheben: Frequenzband, Position, Kanal und Router.', 2, 'einsteiger',
                                                                                                    '
                                                                                                    ## 1. Ursache eingrenzen
                                                                                                    - **Speedtest** per WLAN und per LAN-Kabel vergleichen. Ist auch LAN langsam → Problem beim Anschluss/Provider.
                                                                                                    - Tritt es nur in bestimmten Räumen auf → Reichweitenproblem.

                                                                                                    ## 2. Frequenzband
                                                                                                    | Band | Vorteil | Nachteil |
                                                                                                    |---|---|---|
                                                                                                    | 2,4 GHz | große Reichweite, durch Wände | langsamer, oft überlastet |
                                                                                                    | 5 GHz | schnell | geringere Reichweite |
                                                                                                    | 6 GHz (Wi-Fi 6E/7) | sehr schnell, frei | nur kurze Distanz, neue Geräte |

                                                                                                    In der Nähe des Routers 5 GHz nutzen.

                                                                                                    ## 3. Routerposition
                                                                                                    - Erhöht, zentral, frei – nicht im Schrank, nicht hinter Fernseher oder Aquarium.
                                                                                                    - Abstand zu Mikrowelle und DECT-Telefonen.

                                                                                                    ## 4. Kanal
                                                                                                    Viele Nachbarnetze auf demselben Kanal bremsen. Im Router die **automatische Kanalwahl** aktivieren oder manuell wechseln (2,4 GHz: Kanäle 1, 6 oder 11).

                                                                                                    ## 5. Weitere Maßnahmen
                                                                                                    - Router-Firmware aktualisieren, Router neu starten.
                                                                                                    - WLAN-Treiber am PC aktualisieren.
                                                                                                    - Für große Wohnungen/Häuser: **Mesh-System** oder **Powerline/LAN-Access-Point** statt einfachem Repeater.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (9, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (9, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (9, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (9, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (9, 'ios');

-- Portfreigabe (Port-Forwarding) im Router einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (10, 'portfreigabe-router', 'Portfreigabe (Port-Forwarding) im Router einrichten', 'Einen Dienst im Heimnetz (z. B. Server, Spiel) aus dem Internet erreichbar machen – und worauf man achten muss.', 2, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Prinzip
                                                                                                    Der Router leitet Anfragen von außen auf einem bestimmten **Port** an ein Gerät im Heimnetz weiter.

                                                                                                    ## Schritte
                                                                                                    1. Dem Zielgerät eine **feste lokale IP** geben (DHCP-Reservierung im Router).
                                                                                                    2. Im Router die Portfreigabe anlegen:
                                                                                                       - **FRITZ!Box:** Internet → Freigaben → Portfreigaben → Gerät für Freigaben hinzufügen.
                                                                                                       - **Andere Router:** meist unter „NAT", „Virtual Server" oder „Port Forwarding".
                                                                                                    3. Externen Port, internen Port und Protokoll (TCP/UDP) angeben.
                                                                                                    4. Firewall am Zielgerät für den Port öffnen.
                                                                                                    5. **Von außen testen** (z. B. per Smartphone im Mobilnetz) – aus dem eigenen WLAN klappt der Test oft nicht.

                                                                                                    ## Typische Stolperfallen
                                                                                                    - **DS-Lite / CGNAT:** Viele Kabel- und Glasfaseranschlüsse haben keine eigene öffentliche IPv4. Dann funktioniert IPv4-Portfreigabe nicht – Alternativen: IPv6-Freigabe, VPN (z. B. WireGuard, Tailscale) oder Tunnel-Dienste.
                                                                                                    - **Wechselnde IP:** Für einen festen Namen einen **DynDNS**-Dienst einrichten (FRITZ!Box: MyFRITZ!).

                                                                                                    ## Sicherheit
                                                                                                    - Nur freigeben, was wirklich nötig ist. **Niemals** Datenbank- (5432, 3306) oder Remote-Desktop-Ports (3389) offen ins Internet stellen.
                                                                                                    - Für Fernzugriff ist ein **VPN** fast immer die sicherere Lösung.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (10, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (10, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (10, 'linux');

-- Windows reparieren mit SFC, DISM und CHKDSK
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (11, 'windows-systemdateien-reparieren', 'Windows reparieren mit SFC, DISM und CHKDSK', 'Beschädigte Systemdateien und Dateisystemfehler mit Bordmitteln reparieren.', 3, 'fortgeschritten',
                                                                                                    '
                                                                                                    Alle Befehle in einer **Eingabeaufforderung oder PowerShell als Administrator** ausführen.

                                                                                                    ## 1. Komponentenspeicher reparieren (DISM)
                                                                                                    ```cmd
                                                                                                    DISM /Online /Cleanup-Image /RestoreHealth
                                                                                                    ```
                                                                                                    Lädt bei Bedarf intakte Dateien über Windows Update. Dauert 5–20 Minuten.

                                                                                                    ## 2. Systemdateien prüfen (SFC)
                                                                                                    ```cmd
                                                                                                    sfc /scannow
                                                                                                    ```
                                                                                                    Ergebnis-Meldungen:
                                                                                                    - *Keine Integritätsverletzungen* → alles ok.
                                                                                                    - *Beschädigte Dateien gefunden und repariert* → neu starten.
                                                                                                    - *Konnte einige nicht reparieren* → DISM erneut ausführen, dann SFC wiederholen.

                                                                                                    ## 3. Laufwerk prüfen (CHKDSK)
                                                                                                    ```cmd
                                                                                                    chkdsk C: /f
                                                                                                    ```
                                                                                                    Für das Systemlaufwerk wird die Prüfung beim nächsten Neustart ausgeführt (mit **J** bestätigen).

                                                                                                    ## Reihenfolge merken
                                                                                                    **DISM → SFC → Neustart.** DISM zuerst, weil SFC die Reparaturdateien aus dem Komponentenspeicher nimmt.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (11, 'windows');

-- Windows Update hängt oder schlägt fehl
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (12, 'windows-update-probleme', 'Windows Update hängt oder schlägt fehl', 'Schritt für Schritt Update-Fehler beheben – von der Problembehandlung bis zum Zurücksetzen der Update-Komponenten.', 3, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## 1. Einfache Schritte
                                                                                                    - Neustart (nicht nur Herunterfahren).
                                                                                                    - Genug Speicherplatz? Mindestens ~20 GB auf C: frei.
                                                                                                    - **Problembehandlung:** Einstellungen → System → Problembehandlung → Andere Problembehandlungen → **Windows Update**.

                                                                                                    ## 2. Systemdateien reparieren
                                                                                                    Siehe Artikel „Windows reparieren mit SFC, DISM und CHKDSK".

                                                                                                    ## 3. Update-Komponenten zurücksetzen
                                                                                                    Eingabeaufforderung **als Administrator**:
                                                                                                    ```cmd
                                                                                                    net stop wuauserv
                                                                                                    net stop bits
                                                                                                    net stop cryptsvc
                                                                                                    ren C:\Windows\SoftwareDistribution SoftwareDistribution.old
                                                                                                    ren C:\Windows\System32\catroot2 catroot2.old
                                                                                                    net start cryptsvc
                                                                                                    net start bits
                                                                                                    net start wuauserv
                                                                                                    ```
                                                                                                    Danach neu starten und erneut nach Updates suchen. Die `.old`-Ordner können später gelöscht werden.

                                                                                                    ## 4. Einzelnes Update manuell installieren
                                                                                                    Die KB-Nummer aus dem Updateverlauf notieren und das Paket im **Microsoft Update-Katalog** (catalog.update.microsoft.com) herunterladen.

                                                                                                    ## 5. Inplace-Upgrade (Reparaturinstallation)
                                                                                                    Mit dem **Installationsassistenten / Media Creation Tool** von Microsoft Windows „über sich selbst" installieren und **Dateien und Apps behalten** wählen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (12, 'windows');

-- Autostart-Programme unter Windows verwalten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (13, 'windows-autostart-verwalten', 'Autostart-Programme unter Windows verwalten', 'Programme, die beim Start automatisch mitladen, deaktivieren – für einen schnelleren Start.', 3, 'einsteiger',
                                                                                                    '
                                                                                                    ## Über den Task-Manager
                                                                                                    1. **Strg + Umschalt + Esc** drücken.
                                                                                                    2. Reiter **Autostart von Apps** (Windows 11) bzw. **Autostart** (Windows 10).
                                                                                                    3. Programme mit hoher **Startauswirkung** rechtsklicken → **Deaktivieren**.

                                                                                                    ## Über die Einstellungen
                                                                                                    **Einstellungen → Apps → Autostart** – Schalter pro App.

                                                                                                    ## Eigene Programme in den Autostart legen
                                                                                                    1. **Win + R** → `shell:startup` → Enter.
                                                                                                    2. Verknüpfung des Programms in diesen Ordner legen.

                                                                                                    ## Was kann weg?
                                                                                                    Meist unkritisch: Chat-Programme, Cloud-Clients, die man nicht ständig braucht, Updater von Spielen/Launchern.
                                                                                                    Lieber aktiv lassen: Virenschutz, Treiber-Tools für Touchpad/Audio, Synchronisierung, die du wirklich nutzt.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (13, 'windows');

-- Screenshots und Bildschirmaufnahmen unter Windows
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (14, 'windows-screenshot', 'Screenshots und Bildschirmaufnahmen unter Windows', 'Alle Wege, unter Windows einen Bildschirmausschnitt oder ein Video aufzunehmen.', 3, 'einsteiger',
                                                                                                    '
                                                                                                    | Tastenkombination | Ergebnis |
                                                                                                    |---|---|
                                                                                                    | **Win + Umschalt + S** | Ausschnitt wählen (Snipping Tool), landet in der Zwischenablage |
                                                                                                    | **Win + Druck** | ganzer Bildschirm als Datei in *Bilder\Screenshots* |
                                                                                                    | **Alt + Druck** | aktives Fenster in die Zwischenablage |
                                                                                                    | **Druck** | je nach Einstellung ganzer Bildschirm oder Snipping Tool |
                                                                                                    | **Win + Alt + R** | Videoaufnahme des Spiels/Fensters (Xbox Game Bar) |

                                                                                                    ## Video vom Bildschirm
                                                                                                    Im **Snipping Tool** (Windows 11) oben auf das Kamera-/Videosymbol wechseln, Bereich auswählen, **Start**.

                                                                                                    ## Tipp
                                                                                                    Nach **Win + Umschalt + S** erscheint eine Benachrichtigung – anklicken, um den Screenshot zu beschriften und zu speichern.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (14, 'windows');

-- Neues Benutzerkonto unter Windows anlegen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (15, 'windows-benutzer-anlegen', 'Neues Benutzerkonto unter Windows anlegen', 'Ein lokales Benutzerkonto oder Microsoft-Konto hinzufügen und bei Bedarf zum Administrator machen.', 3, 'einsteiger',
                                                                                                    '
                                                                                                    ## Über die Einstellungen
                                                                                                    1. **Einstellungen → Konten → Andere Benutzer** (Win 10: *Familie & andere Benutzer*).
                                                                                                    2. **Konto hinzufügen**.
                                                                                                    3. Für ein **lokales Konto** ohne Microsoft-Konto: „Ich kenne die Anmeldeinformationen für diese Person nicht" → „Benutzer ohne Microsoft-Konto hinzufügen".
                                                                                                    4. Name, Passwort und Sicherheitsfragen eingeben.

                                                                                                    ## Kontotyp ändern
                                                                                                    Konto anklicken → **Kontotyp ändern** → *Standardbenutzer* oder *Administrator*.

                                                                                                    ## Per Kommandozeile (als Administrator)
                                                                                                    ```cmd
                                                                                                    net user Max GeheimesPasswort123 /add
                                                                                                    net localgroup Administratoren Max /add
                                                                                                    ```
                                                                                                    Hinweis: Auf englischen Windows-Versionen heißt die Gruppe `Administrators`.

                                                                                                    ## Empfehlung
                                                                                                    Im Alltag mit einem **Standardkonto** arbeiten und nur für Installationen Administratorrechte nutzen – das bremst viele Schadprogramme aus.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (15, 'windows');

-- Die wichtigsten Windows-Tastenkürzel
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (16, 'windows-tastenkuerzel', 'Die wichtigsten Windows-Tastenkürzel', 'Tastenkombinationen, die im Alltag am meisten Zeit sparen.', 3, 'einsteiger',
                                                                                                    '
                                                                                                    | Kürzel | Funktion |
                                                                                                    |---|---|
                                                                                                    | Win + E | Explorer öffnen |
                                                                                                    | Win + D | Desktop anzeigen |
                                                                                                    | Win + L | PC sperren |
                                                                                                    | Win + V | Zwischenablage-Verlauf (einmal aktivieren) |
                                                                                                    | Win + . | Emojis und Sonderzeichen |
                                                                                                    | Win + Pfeiltasten | Fenster andocken |
                                                                                                    | Win + Umschalt + S | Screenshot-Ausschnitt |
                                                                                                    | Win + I | Einstellungen |
                                                                                                    | Win + X | Schnellmenü (Geräte-Manager, Terminal …) |
                                                                                                    | Strg + Umschalt + Esc | Task-Manager |
                                                                                                    | Alt + Tab | Zwischen Fenstern wechseln |
                                                                                                    | Win + Tab | Aufgabenansicht / virtuelle Desktops |
                                                                                                    | Strg + Win + D | Neuer virtueller Desktop |
                                                                                                    | F2 | Datei umbenennen |
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (16, 'windows');

-- Software unter Linux installieren (apt, dnf, pacman, Flatpak)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (17, 'linux-pakete-installieren', 'Software unter Linux installieren (apt, dnf, pacman, Flatpak)', 'Programme über den Paketmanager installieren, aktualisieren und entfernen – für die gängigen Distributionen.', 4, 'einsteiger',
                                                                                                    '
                                                                                                    ## Debian, Ubuntu, Linux Mint (apt)
                                                                                                    ```bash
                                                                                                    sudo apt update              # Paketlisten aktualisieren
                                                                                                    sudo apt install vlc         # installieren
                                                                                                    sudo apt upgrade             # alles aktualisieren
                                                                                                    sudo apt remove vlc          # entfernen
                                                                                                    sudo apt autoremove          # nicht mehr benötigte Abhängigkeiten löschen
                                                                                                    apt search bildbearbeitung   # suchen
                                                                                                    ```

                                                                                                    ## Fedora, RHEL, Rocky (dnf)
                                                                                                    ```bash
                                                                                                    sudo dnf install vlc
                                                                                                    sudo dnf upgrade
                                                                                                    sudo dnf remove vlc
                                                                                                    ```

                                                                                                    ## Arch, Manjaro (pacman)
                                                                                                    ```bash
                                                                                                    sudo pacman -Syu             # System aktualisieren
                                                                                                    sudo pacman -S vlc
                                                                                                    sudo pacman -Rs vlc
                                                                                                    ```

                                                                                                    ## Distributionsübergreifend: Flatpak
                                                                                                    ```bash
                                                                                                    flatpak install flathub org.videolan.VLC
                                                                                                    flatpak update
                                                                                                    ```

                                                                                                    ## .deb- oder .rpm-Datei installieren
                                                                                                    ```bash
                                                                                                    sudo apt install ./programm.deb
                                                                                                    sudo dnf install ./programm.rpm
                                                                                                    ```
                                                                                                    Nur Pakete aus vertrauenswürdigen Quellen (Herstellerseite) installieren.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (17, 'linux');

-- SSH-Schlüssel erstellen und Passwort-Login abschalten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (18, 'ssh-schluessel-einrichten', 'SSH-Schlüssel erstellen und Passwort-Login abschalten', 'Sicher per SSH-Schlüssel auf einen Server zugreifen statt mit Passwort.', 4, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## 1. Schlüsselpaar erzeugen (auf deinem PC)
                                                                                                    Funktioniert in Linux, macOS und Windows-PowerShell:
                                                                                                    ```bash
                                                                                                    ssh-keygen -t ed25519 -C "max@laptop"
                                                                                                    ```
                                                                                                    Speicherort bestätigen, eine **Passphrase** vergeben. Es entstehen:
                                                                                                    - `~/.ssh/id_ed25519` → **privater Schlüssel, niemals weitergeben**
                                                                                                    - `~/.ssh/id_ed25519.pub` → öffentlicher Schlüssel

                                                                                                    ## 2. Öffentlichen Schlüssel auf den Server kopieren
                                                                                                    ```bash
                                                                                                    ssh-copy-id benutzer@server
                                                                                                    ```
                                                                                                    Unter Windows (ohne ssh-copy-id):
                                                                                                    ```powershell
                                                                                                    type $env:USERPROFILE\.ssh\id_ed25519.pub | ssh benutzer@server "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys"
                                                                                                    ```

                                                                                                    ## 3. Testen
                                                                                                    ```bash
                                                                                                    ssh benutzer@server
                                                                                                    ```

                                                                                                    ## 4. Passwort-Login abschalten (auf dem Server)
                                                                                                    **Erst wenn der Schlüssel-Login sicher funktioniert!** In `/etc/ssh/sshd_config`:
                                                                                                    ```
                                                                                                    PasswordAuthentication no
                                                                                                    PermitRootLogin no
                                                                                                    ```
                                                                                                    ```bash
                                                                                                    sudo systemctl restart ssh     # Debian/Ubuntu
                                                                                                    sudo systemctl restart sshd    # Fedora/RHEL
                                                                                                    ```
                                                                                                    Eine zweite SSH-Sitzung offen lassen, bis der neue Login getestet ist.

                                                                                                    ## Bequemer: ~/.ssh/config
                                                                                                    ```
                                                                                                    Host meinserver
                                                                                                        HostName 203.0.113.10
                                                                                                        User max
                                                                                                        IdentityFile ~/.ssh/id_ed25519
                                                                                                    ```
                                                                                                    Danach reicht `ssh meinserver`.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (18, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (18, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (18, 'windows');

-- Dienste unter Linux verwalten mit systemctl und journalctl
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (19, 'linux-systemd-dienste', 'Dienste unter Linux verwalten mit systemctl und journalctl', 'Dienste starten, stoppen, beim Booten aktivieren, Logs lesen und eigene Dienste anlegen.', 4, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Grundbefehle
                                                                                                    ```bash
                                                                                                    systemctl status nginx          # Zustand und letzte Logzeilen
                                                                                                    sudo systemctl start nginx
                                                                                                    sudo systemctl stop nginx
                                                                                                    sudo systemctl restart nginx
                                                                                                    sudo systemctl enable --now nginx   # beim Boot starten + sofort starten
                                                                                                    sudo systemctl disable nginx
                                                                                                    systemctl list-units --type=service --state=failed   # fehlgeschlagene Dienste
                                                                                                    ```

                                                                                                    ## Logs lesen
                                                                                                    ```bash
                                                                                                    journalctl -u nginx             # alle Logs des Dienstes
                                                                                                    journalctl -u nginx -f          # live mitlesen
                                                                                                    journalctl -u nginx --since "1 hour ago"
                                                                                                    journalctl -b -p err            # Fehler seit dem letzten Boot
                                                                                                    ```

                                                                                                    ## Eigenen Dienst anlegen
                                                                                                    Datei `/etc/systemd/system/meine-app.service`:
                                                                                                    ```ini
                                                                                                    [Unit]
                                                                                                    Description=Meine App
                                                                                                    After=network.target

                                                                                                    [Service]
                                                                                                    User=app
                                                                                                    WorkingDirectory=/opt/meine-app
                                                                                                    ExecStart=/opt/meine-app/.venv/bin/python app.py
                                                                                                    Restart=on-failure

                                                                                                    [Install]
                                                                                                    WantedBy=multi-user.target
                                                                                                    ```
                                                                                                    ```bash
                                                                                                    sudo systemctl daemon-reload
                                                                                                    sudo systemctl enable --now meine-app
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (19, 'linux');

-- Linux-Dateirechte verstehen: chmod, chown und sudo
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (20, 'linux-dateirechte', 'Linux-Dateirechte verstehen: chmod, chown und sudo', 'Was rwx bedeutet, wie man Rechte setzt und warum chmod 777 keine Lösung ist.', 4, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Rechte lesen
                                                                                                    ```bash
                                                                                                    ls -l
                                                                                                    -rw-r--r-- 1 max users 1200 Dez 10 10:00 notiz.txt
                                                                                                    drwxr-xr-x 2 max users 4096 Dez 10 10:00 projekte
                                                                                                    ```
                                                                                                    Drei Gruppen à drei Zeichen: **Besitzer | Gruppe | Andere**
                                                                                                    - `r` = lesen (4), `w` = schreiben (2), `x` = ausführen bzw. Ordner betreten (1)

                                                                                                    ## Rechte setzen
                                                                                                    ```bash
                                                                                                    chmod 644 datei.txt      # rw-r--r--  (normale Dateien)
                                                                                                    chmod 755 skript.sh      # rwxr-xr-x  (Programme, Ordner)
                                                                                                    chmod 600 geheim.key     # rw-------  (private Schlüssel)
                                                                                                    chmod +x skript.sh       # ausführbar machen
                                                                                                    chmod -R 755 ordner/     # rekursiv
                                                                                                    ```

                                                                                                    ## Besitzer ändern
                                                                                                    ```bash
                                                                                                    sudo chown max datei.txt
                                                                                                    sudo chown -R max:www-data /var/www/seite
                                                                                                    ```

                                                                                                    ## Wichtig
                                                                                                    - `chmod 777` gibt **jedem** Schreibrechte – das „löst" Rechteprobleme, öffnet aber Sicherheitslücken. Stattdessen den richtigen Besitzer bzw. die richtige Gruppe setzen.
                                                                                                    - `sudo` nur für Befehle nutzen, die wirklich Administratorrechte brauchen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (20, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (20, 'macos');

-- Speicherplatz unter Linux prüfen und freigeben
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (21, 'linux-speicherplatz', 'Speicherplatz unter Linux prüfen und freigeben', 'Herausfinden, was die Festplatte füllt, und sicher Platz schaffen.', 4, 'einsteiger',
                                                                                                    '
                                                                                                    ## Wie voll ist die Platte?
                                                                                                    ```bash
                                                                                                    df -h
                                                                                                    ```

                                                                                                    ## Was belegt den Platz?
                                                                                                    ```bash
                                                                                                    du -sh ~/* | sort -h          # Größe der Ordner im Home
                                                                                                    sudo du -xh / --max-depth=1 | sort -h
                                                                                                    ```
                                                                                                    Komfortabler mit **ncdu** (interaktiv):
                                                                                                    ```bash
                                                                                                    sudo apt install ncdu
                                                                                                    ncdu /
                                                                                                    ```

                                                                                                    ## Typische Platzfresser aufräumen
                                                                                                    ```bash
                                                                                                    sudo apt clean                        # Paket-Cache
                                                                                                    sudo apt autoremove                   # alte Abhängigkeiten/Kernel
                                                                                                    sudo journalctl --vacuum-size=200M    # System-Logs begrenzen
                                                                                                    docker system prune                   # ungenutzte Docker-Daten (Vorsicht!)
                                                                                                    flatpak uninstall --unused
                                                                                                    ```

                                                                                                    ## Große Dateien finden
                                                                                                    ```bash
                                                                                                    sudo find / -xdev -type f -size +1G -exec ls -lh {} \; 2>/dev/null
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (21, 'linux');

-- Aufgaben automatisch planen mit cron
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (22, 'linux-cronjobs', 'Aufgaben automatisch planen mit cron', 'Skripte zeitgesteuert ausführen, z. B. nächtliche Backups.', 4, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Crontab bearbeiten
                                                                                                    ```bash
                                                                                                    crontab -e        # eigener Benutzer
                                                                                                    sudo crontab -e   # root
                                                                                                    crontab -l        # anzeigen
                                                                                                    ```

                                                                                                    ## Aufbau einer Zeile
                                                                                                    ```
                                                                                                    ┌ Minute (0-59)
                                                                                                    │ ┌ Stunde (0-23)
                                                                                                    │ │ ┌ Tag im Monat (1-31)
                                                                                                    │ │ │ ┌ Monat (1-12)
                                                                                                    │ │ │ │ ┌ Wochentag (0-7, 0 und 7 = Sonntag)
                                                                                                    │ │ │ │ │
                                                                                                    * * * * *  befehl
                                                                                                    ```

                                                                                                    ## Beispiele
                                                                                                    ```
                                                                                                    30 2 * * *    /home/max/backup.sh            # täglich 02:30
                                                                                                    0 */4 * * *   /usr/local/bin/sync.sh         # alle 4 Stunden
                                                                                                    0 8 * * 1-5   /home/max/bericht.sh           # werktags 08:00
                                                                                                    @reboot       /home/max/start.sh             # nach jedem Neustart
                                                                                                    ```

                                                                                                    ## Tipps
                                                                                                    - **Absolute Pfade** verwenden – cron hat eine minimale Umgebung.
                                                                                                    - Ausgabe protokollieren: `... >> /home/max/backup.log 2>&1`
                                                                                                    - Zeiten prüfen mit Tools wie *crontab.guru*.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (22, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (22, 'macos');

-- Software auf dem Mac installieren (App Store, DMG, Homebrew)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (23, 'macos-software-installieren', 'Software auf dem Mac installieren (App Store, DMG, Homebrew)', 'Programme auf dem Mac installieren und Warnungen von Gatekeeper verstehen.', 5, 'einsteiger',
                                                                                                    '
                                                                                                    ## App Store
                                                                                                    Am einfachsten und sichersten: **App Store** öffnen, App suchen, **Laden**.

                                                                                                    ## .dmg-Datei
                                                                                                    1. Datei doppelklicken – ein virtuelles Laufwerk öffnet sich.
                                                                                                    2. App-Symbol in den Ordner **Programme** ziehen.
                                                                                                    3. Laufwerk auswerfen, `.dmg` löschen.

                                                                                                    ## .pkg-Datei
                                                                                                    Doppelklicken und dem Installationsassistenten folgen.

                                                                                                    ## „App kann nicht geöffnet werden"
                                                                                                    macOS blockiert Apps unbekannter Entwickler (Gatekeeper). Wenn du der Quelle vertraust:
                                                                                                    **Systemeinstellungen → Datenschutz & Sicherheit → „Dennoch öffnen"**.

                                                                                                    ## Homebrew (für Entwickler und Power-User)
                                                                                                    Installation im Terminal (Befehl von brew.sh):
                                                                                                    ```bash
                                                                                                    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
                                                                                                    ```
                                                                                                    Benutzung:
                                                                                                    ```bash
                                                                                                    brew install git            # Kommandozeilen-Programme
                                                                                                    brew install --cask firefox # grafische Programme
                                                                                                    brew update && brew upgrade # alles aktualisieren
                                                                                                    brew uninstall firefox
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (23, 'macos');

-- macOS: wichtige Tastenkürzel und Tipps für Umsteiger
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (24, 'macos-tastenkuerzel-tipps', 'macOS: wichtige Tastenkürzel und Tipps für Umsteiger', 'Die wichtigsten Kürzel für alle, die von Windows auf den Mac wechseln.', 5, 'einsteiger',
                                                                                                    '
                                                                                                    | Mac | Windows-Gegenstück | Funktion |
                                                                                                    |---|---|---|
                                                                                                    | ⌘ + C / V / X | Strg + C / V / X | Kopieren / Einfügen / Ausschneiden |
                                                                                                    | ⌘ + Leertaste | Win | Spotlight-Suche (Apps starten) |
                                                                                                    | ⌘ + Tab | Alt + Tab | App wechseln |
                                                                                                    | ⌘ + Q | Alt + F4 | App beenden |
                                                                                                    | ⌘ + W | Strg + W | Fenster/Tab schließen |
                                                                                                    | ⌘ + ⌥ + Esc | Strg + Umschalt + Esc | Sofort beenden (hängende Apps) |
                                                                                                    | ⌘ + ⇧ + 3 / 4 / 5 | Druck / Win+Umschalt+S | Screenshot ganz / Bereich / Menü |
                                                                                                    | ⌘ + ⌫ | Entf | In den Papierkorb |
                                                                                                    | Enter im Finder | F2 | Umbenennen |
                                                                                                    | ⌃ + ⌘ + Q | Win + L | Bildschirm sperren |

                                                                                                    ## Tipps
                                                                                                    - Fenster schließen (rotes X) beendet die App meist **nicht** – dafür ⌘ + Q.
                                                                                                    - Leertaste im Finder = **Übersicht**: schnelle Vorschau jeder Datei.
                                                                                                    - Rechtsklick auf dem Trackpad: mit zwei Fingern tippen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (24, 'macos');

-- Software unter Windows installieren – sicher und mit winget
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (25, 'software-installieren-windows-winget', 'Software unter Windows installieren – sicher und mit winget', 'Programme aus sicheren Quellen installieren und mit dem Paketmanager winget alles auf einmal aktualisieren.', 6, 'einsteiger',
                                                                                                    '
                                                                                                    ## Klassisch: Installer herunterladen
                                                                                                    1. Programm **nur von der offiziellen Herstellerseite** oder aus dem **Microsoft Store** laden – nicht von Download-Portalen mit „Download"-Werbebuttons.
                                                                                                    2. `.exe` oder `.msi` ausführen, Benutzerkontensteuerung bestätigen.
                                                                                                    3. Bei jedem Schritt lesen: Häkchen für **Zusatzsoftware** (Toolbars, „empfohlene Angebote") entfernen.

                                                                                                    ## Modern: winget (in Windows 10/11 enthalten)
                                                                                                    Terminal oder PowerShell öffnen:
                                                                                                    ```powershell
                                                                                                    winget search vlc                       # Programm suchen
                                                                                                    winget install --id VideoLAN.VLC -e     # installieren (-e = exakte ID)
                                                                                                    winget list                             # installierte Programme
                                                                                                    winget upgrade                          # verfügbare Updates anzeigen
                                                                                                    winget upgrade --all                    # alles aktualisieren
                                                                                                    winget uninstall --id VideoLAN.VLC -e
                                                                                                    ```

                                                                                                    ## Mehrere Programme auf einmal (neuer PC)
                                                                                                    ```powershell
                                                                                                    winget install -e --id Mozilla.Firefox
                                                                                                    winget install -e --id 7zip.7zip
                                                                                                    winget install -e --id Microsoft.VisualStudioCode
                                                                                                    winget install -e --id Git.Git
                                                                                                    ```
                                                                                                    Oder installierte Programme exportieren und auf dem neuen PC importieren:
                                                                                                    ```powershell
                                                                                                    winget export -o programme.json
                                                                                                    winget import -i programme.json
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (25, 'windows');

-- Programme vollständig deinstallieren
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (26, 'software-deinstallieren', 'Programme vollständig deinstallieren', 'Programme sauber entfernen – inklusive Resten in Benutzerordnern.', 6, 'einsteiger',
                                                                                                    '
                                                                                                    ## Windows
                                                                                                    - **Einstellungen → Apps → Installierte Apps** → drei Punkte → **Deinstallieren**.
                                                                                                    - Oder per Terminal: `winget uninstall --id Hersteller.Programm -e`
                                                                                                    - Reste liegen oft in `%APPDATA%` und `%LOCALAPPDATA%` (in die Explorer-Adresszeile eingeben). Ordner des Programms dort löschen, wenn du keine Einstellungen mehr brauchst.
                                                                                                    - Lässt sich ein Programm nicht entfernen: Microsofts **„Problembehandlung für das Installieren und Deinstallieren von Programmen"** nutzen.

                                                                                                    ## macOS
                                                                                                    - App aus **Programme** in den Papierkorb ziehen.
                                                                                                    - Reste: Finder → **Gehe zu → Gehe zum Ordner** → `~/Library/Application Support`, `~/Library/Preferences`, `~/Library/Caches` – nach dem App-Namen suchen.
                                                                                                    - Homebrew: `brew uninstall --cask name` (mit `--zap` inkl. Einstellungen).

                                                                                                    ## Linux
                                                                                                    ```bash
                                                                                                    sudo apt remove paket       # Programm entfernen
                                                                                                    sudo apt purge paket        # inkl. systemweiter Konfiguration
                                                                                                    sudo apt autoremove         # verwaiste Abhängigkeiten
                                                                                                    ```
                                                                                                    Persönliche Einstellungen liegen in `~/.config/programm` oder `~/.programm`.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (26, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (26, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (26, 'linux');

-- Treiber aktualisieren – richtig und ohne Zusatztools
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (27, 'treiber-aktualisieren', 'Treiber aktualisieren – richtig und ohne Zusatztools', 'Wann Treiber-Updates sinnvoll sind und wo man sie sicher bekommt.', 6, 'einsteiger',
                                                                                                    '
                                                                                                    ## Grundsatz
                                                                                                    „Never touch a running system" gilt für die meisten Treiber. Aktualisieren lohnt sich bei **Problemen**, für **Grafikkarten** (Spiele) und bei Sicherheitsupdates.

                                                                                                    ## Quellen (in dieser Reihenfolge)
                                                                                                    1. **Windows Update → Erweiterte Optionen → Optionale Updates → Treiberupdates**
                                                                                                    2. **Herstellerseite** des PCs/Laptops (Dell, Lenovo, HP …) – oft mit eigenem Update-Tool.
                                                                                                    3. **Grafikkarte:** direkt bei NVIDIA, AMD oder Intel.

                                                                                                    ## Geräte-Manager
                                                                                                    **Win + X → Geräte-Manager**
                                                                                                    - Gelbes Ausrufezeichen = Treiber fehlt/defekt.
                                                                                                    - Rechtsklick → **Treiber aktualisieren** oder **Gerät deinstallieren** (danach Neustart – Windows installiert neu).
                                                                                                    - **Vorheriger Treiber**: Gerät → Eigenschaften → Treiber → *Vorheriger Treiber*, falls ein Update Probleme macht.

                                                                                                    ## Finger weg von …
                                                                                                    „Driver Booster"-artigen Programmen und Webseiten, die „veraltete Treiber gefunden" melden. Sie installieren oft falsche Treiber oder Werbung.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (27, 'windows');

-- PostgreSQL-Datenbank installieren und aufsetzen (Windows, Linux, Docker)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (28, 'postgresql-installieren', 'PostgreSQL-Datenbank installieren und aufsetzen (Windows, Linux, Docker)', 'PostgreSQL-Server auf Windows, Ubuntu/Debian oder als Docker-Container aufsetzen.', 7, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Windows
                                                                                                    1. Installer von **postgresql.org → Download → Windows** (EDB-Installer) laden.
                                                                                                    2. Installieren: Komponenten *PostgreSQL Server*, *pgAdmin 4* und *Command Line Tools* auswählen.
                                                                                                    3. Passwort für den Superuser **postgres** vergeben und gut aufbewahren. Port **5432** beibehalten.
                                                                                                    4. Testen in der „SQL Shell (psql)" oder in pgAdmin.

                                                                                                    ## Ubuntu / Debian
                                                                                                    ```bash
                                                                                                    sudo apt update
                                                                                                    sudo apt install postgresql postgresql-contrib
                                                                                                    sudo systemctl status postgresql
                                                                                                    sudo -u postgres psql -c "SELECT version();"
                                                                                                    ```
                                                                                                    Für die jeweils neueste Version das offizielle **PGDG-Repository** von postgresql.org einbinden.

                                                                                                    ## macOS
                                                                                                    **Postgres.app** (postgresapp.com) oder per Homebrew:
                                                                                                    ```bash
                                                                                                    brew install postgresql@17
                                                                                                    brew services start postgresql@17
                                                                                                    ```

                                                                                                    ## Docker (überall, ideal zum Entwickeln)
                                                                                                    ```bash
                                                                                                    docker run -d --name pg \
                                                                                                      -e POSTGRES_PASSWORD=geheim \
                                                                                                      -p 5432:5432 \
                                                                                                      -v pgdata:/var/lib/postgresql/data \
                                                                                                      postgres:17
                                                                                                    docker exec -it pg psql -U postgres
                                                                                                    ```
                                                                                                    Hinweis: Ab dem Image `postgres:18` wird das Volume unter `/var/lib/postgresql` eingehängt statt unter `.../data`.

                                                                                                    ## Verbindung testen
                                                                                                    ```bash
                                                                                                    psql -h localhost -U postgres
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (28, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (28, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (28, 'macos');

-- PostgreSQL: Datenbank und Benutzer anlegen, psql-Grundlagen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (29, 'postgresql-datenbank-benutzer-anlegen', 'PostgreSQL: Datenbank und Benutzer anlegen, psql-Grundlagen', 'Eine eigene Datenbank mit eigenem Benutzer anlegen, statt alles als postgres zu machen.', 7, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Als Superuser verbinden
                                                                                                    ```bash
                                                                                                    sudo -u postgres psql          # Linux
                                                                                                    psql -U postgres               # Windows/macOS
                                                                                                    ```

                                                                                                    ## Benutzer (Rolle) und Datenbank anlegen
                                                                                                    ```sql
                                                                                                    CREATE ROLE app_user WITH LOGIN PASSWORD ''sicheres-passwort'';
                                                                                                    CREATE DATABASE wissen OWNER app_user ENCODING ''UTF8'';
                                                                                                    ```
                                                                                                    Weil `app_user` Besitzer der Datenbank ist, darf er darin Tabellen anlegen.

                                                                                                    ## Nur-Lese-Benutzer (z. B. für Reporting)
                                                                                                    ```sql
                                                                                                    CREATE ROLE leser WITH LOGIN PASSWORD ''anderes-passwort'';
                                                                                                    \c wissen
                                                                                                    GRANT CONNECT ON DATABASE wissen TO leser;
                                                                                                    GRANT USAGE ON SCHEMA public TO leser;
                                                                                                    GRANT SELECT ON ALL TABLES IN SCHEMA public TO leser;
                                                                                                    ALTER DEFAULT PRIVILEGES FOR ROLE app_user IN SCHEMA public GRANT SELECT ON TABLES TO leser;
                                                                                                    ```

                                                                                                    ## Wichtige psql-Befehle
                                                                                                    | Befehl | Bedeutung |
                                                                                                    |---|---|
                                                                                                    | `\l` | Datenbanken auflisten |
                                                                                                    | `\c name` | zu Datenbank wechseln |
                                                                                                    | `\dt` | Tabellen anzeigen |
                                                                                                    | `\d tabelle` | Struktur einer Tabelle |
                                                                                                    | `\du` | Rollen/Benutzer |
                                                                                                    | `\i datei.sql` | SQL-Datei ausführen |
                                                                                                    | `\x` | erweiterte Anzeige an/aus |
                                                                                                    | `\q` | beenden |

                                                                                                    ## Passwort ändern
                                                                                                    ```sql
                                                                                                    ALTER ROLE app_user WITH PASSWORD ''neues-passwort'';
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (29, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (29, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (29, 'macos');

-- PostgreSQL sichern und wiederherstellen (pg_dump, pg_restore)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (30, 'postgresql-backup-restore', 'PostgreSQL sichern und wiederherstellen (pg_dump, pg_restore)', 'Regelmäßige Backups einer PostgreSQL-Datenbank erstellen und im Notfall zurückspielen.', 7, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Backup einer Datenbank
                                                                                                    ```bash
                                                                                                    # Custom-Format (komprimiert, flexibel beim Wiederherstellen) – empfohlen
                                                                                                    pg_dump -h localhost -U postgres -Fc -d wissen -f wissen_$(date +%F).dump

                                                                                                    # Reines SQL (lesbar, mit psql einspielbar)
                                                                                                    pg_dump -U postgres -d wissen -f wissen.sql
                                                                                                    ```

                                                                                                    ## Rollen und globale Einstellungen sichern
                                                                                                    `pg_dump` sichert **keine** Benutzer/Rollen:
                                                                                                    ```bash
                                                                                                    pg_dumpall -U postgres --globals-only -f globals.sql
                                                                                                    ```

                                                                                                    ## Wiederherstellen
                                                                                                    ```bash
                                                                                                    # Leere Zieldatenbank anlegen
                                                                                                    createdb -U postgres wissen
                                                                                                    # Custom-Format
                                                                                                    pg_restore -U postgres -d wissen --no-owner wissen_2026-12-10.dump
                                                                                                    # SQL-Datei
                                                                                                    psql -U postgres -d wissen -f wissen.sql
                                                                                                    ```
                                                                                                    Bestehende Datenbank überschreiben: `pg_restore --clean --if-exists -d wissen datei.dump`

                                                                                                    ## Automatisieren (Linux, cron)
                                                                                                    ```bash
                                                                                                    0 3 * * * pg_dump -U postgres -Fc -d wissen -f /backup/wissen_$(date +\%F).dump && find /backup -name ''wissen_*.dump'' -mtime +14 -delete
                                                                                                    ```
                                                                                                    Das Passwort hinterlegst du in `~/.pgpass` (Rechte 600):
                                                                                                    ```
                                                                                                    localhost:5432:*:postgres:geheim
                                                                                                    ```

                                                                                                    ## Wichtig
                                                                                                    - Backups **regelmäßig testweise zurückspielen** – ein ungetestetes Backup ist kein Backup.
                                                                                                    - Backups nicht nur auf demselben Server lagern (siehe 3-2-1-Regel).
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (30, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (30, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (30, 'macos');

-- Fernzugriff auf PostgreSQL erlauben
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (31, 'postgresql-fernzugriff', 'Fernzugriff auf PostgreSQL erlauben', 'PostgreSQL so konfigurieren, dass andere Rechner im Netzwerk sich verbinden können.', 7, 'experte',
                                                                                                    '
                                                                                                    Standardmäßig lauscht PostgreSQL nur auf `localhost`. Für Zugriff von anderen Rechnern sind zwei Dateien nötig.

                                                                                                    ## Konfigurationsdateien finden
                                                                                                    ```sql
                                                                                                    SHOW config_file;
                                                                                                    SHOW hba_file;
                                                                                                    ```

                                                                                                    ## 1. postgresql.conf – auf Netzwerk lauschen
                                                                                                    ```
                                                                                                    listen_addresses = ''*''          # oder gezielt: ''localhost,192.168.1.10''
                                                                                                    ```

                                                                                                    ## 2. pg_hba.conf – wer darf sich verbinden?
                                                                                                    Zeile ergänzen (Netz anpassen):
                                                                                                    ```
                                                                                                    # TYPE  DATABASE  USER      ADDRESS           METHOD
                                                                                                    host    wissen    app_user  192.168.1.0/24    scram-sha-256
                                                                                                    ```

                                                                                                    ## 3. Neu starten
                                                                                                    ```bash
                                                                                                    sudo systemctl restart postgresql
                                                                                                    ```
                                                                                                    (Änderungen nur an `pg_hba.conf` brauchen nur `SELECT pg_reload_conf();`.)

                                                                                                    ## 4. Firewall öffnen – nur fürs eigene Netz
                                                                                                    ```bash
                                                                                                    sudo ufw allow from 192.168.1.0/24 to any port 5432 proto tcp
                                                                                                    ```
                                                                                                    Windows: *Windows Defender Firewall → Eingehende Regel* für TCP-Port 5432, Bereich auf das lokale Netz begrenzen.

                                                                                                    ## 5. Testen vom anderen Rechner
                                                                                                    ```bash
                                                                                                    psql -h 192.168.1.10 -U app_user -d wissen
                                                                                                    ```

                                                                                                    ## Sicherheit
                                                                                                    - Port 5432 **niemals** per Portfreigabe ins Internet öffnen. Für Fernzugriff von außen: VPN oder SSH-Tunnel:
                                                                                                      `ssh -L 5432:localhost:5432 benutzer@server`
                                                                                                    - Keine `trust`-Einträge für Netzwerkadressen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (31, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (31, 'windows');

-- MySQL-/MariaDB-Datenbank installieren und absichern
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (32, 'mysql-mariadb-installieren', 'MySQL-/MariaDB-Datenbank installieren und absichern', 'MariaDB unter Linux installieren, absichern und Datenbank mit Benutzer anlegen.', 7, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Installation (Ubuntu/Debian)
                                                                                                    ```bash
                                                                                                    sudo apt update
                                                                                                    sudo apt install mariadb-server
                                                                                                    sudo systemctl enable --now mariadb
                                                                                                    ```
                                                                                                    Windows: MariaDB- oder MySQL-Installer von der offiziellen Seite, oder `winget install -e --id MariaDB.Server`.

                                                                                                    ## Absichern
                                                                                                    ```bash
                                                                                                    sudo mariadb-secure-installation     # bei MySQL: sudo mysql_secure_installation
                                                                                                    ```
                                                                                                    Anonyme Benutzer und Testdatenbank entfernen, Root-Login aus dem Netz verbieten.

                                                                                                    ## Datenbank und Benutzer anlegen
                                                                                                    ```bash
                                                                                                    sudo mariadb
                                                                                                    ```
                                                                                                    ```sql
                                                                                                    CREATE DATABASE wissen CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
                                                                                                    CREATE USER ''app''@''localhost'' IDENTIFIED BY ''sicheres-passwort'';
                                                                                                    GRANT ALL PRIVILEGES ON wissen.* TO ''app''@''localhost'';
                                                                                                    ```

                                                                                                    ## Wichtige Unterschiede zu PostgreSQL
                                                                                                    | | MariaDB/MySQL | PostgreSQL |
                                                                                                    |---|---|---|
                                                                                                    | Port | 3306 | 5432 |
                                                                                                    | Konsole | `mariadb` / `mysql` | `psql` |
                                                                                                    | Datenbanken anzeigen | `SHOW DATABASES;` | `\l` |
                                                                                                    | Tabellen anzeigen | `SHOW TABLES;` | `\dt` |
                                                                                                    | Backup | `mariadb-dump` / `mysqldump` | `pg_dump` |

                                                                                                    Tipp: Immer **utf8mb4** verwenden – das alte `utf8` von MySQL speichert z. B. keine Emojis.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (32, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (32, 'windows');

-- SQL-Grundlagen: Tabellen anlegen, abfragen, verknüpfen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (33, 'sql-grundlagen', 'SQL-Grundlagen: Tabellen anlegen, abfragen, verknüpfen', 'Die wichtigsten SQL-Befehle mit Beispielen – vom CREATE TABLE bis zum JOIN.', 7, 'einsteiger',
                                                                                                    '
                                                                                                    ## Tabelle anlegen
                                                                                                    ```sql
                                                                                                    CREATE TABLE kunden (
                                                                                                      id        serial PRIMARY KEY,
                                                                                                      name      text NOT NULL,
                                                                                                      email     text UNIQUE,
                                                                                                      erstellt  timestamptz DEFAULT now()
                                                                                                    );

                                                                                                    CREATE TABLE bestellungen (
                                                                                                      id         serial PRIMARY KEY,
                                                                                                      kunde_id   int REFERENCES kunden(id),
                                                                                                      betrag     numeric(10,2) NOT NULL
                                                                                                    );
                                                                                                    ```

                                                                                                    ## Daten einfügen, ändern, löschen
                                                                                                    ```sql
                                                                                                    INSERT INTO kunden (name, email) VALUES (''Anna'', ''anna@example.com'');
                                                                                                    UPDATE kunden SET email = ''anna@neu.de'' WHERE id = 1;
                                                                                                    DELETE FROM kunden WHERE id = 1;
                                                                                                    ```
                                                                                                    ⚠️ `UPDATE`/`DELETE` **ohne WHERE** betreffen alle Zeilen!

                                                                                                    ## Abfragen
                                                                                                    ```sql
                                                                                                    SELECT name, email FROM kunden WHERE name ILIKE ''a%'' ORDER BY name LIMIT 10;
                                                                                                    ```

                                                                                                    ## Gruppieren
                                                                                                    ```sql
                                                                                                    SELECT kunde_id, count(*) AS anzahl, sum(betrag) AS umsatz
                                                                                                    FROM bestellungen
                                                                                                    GROUP BY kunde_id
                                                                                                    HAVING sum(betrag) > 100;
                                                                                                    ```

                                                                                                    ## Tabellen verknüpfen (JOIN)
                                                                                                    ```sql
                                                                                                    SELECT k.name, b.betrag
                                                                                                    FROM kunden k
                                                                                                    JOIN bestellungen b ON b.kunde_id = k.id;      -- nur Kunden mit Bestellungen

                                                                                                    SELECT k.name, count(b.id)
                                                                                                    FROM kunden k
                                                                                                    LEFT JOIN bestellungen b ON b.kunde_id = k.id  -- auch Kunden ohne Bestellungen
                                                                                                    GROUP BY k.name;
                                                                                                    ```

                                                                                                    ## Transaktionen
                                                                                                    ```sql
                                                                                                    BEGIN;
                                                                                                    UPDATE konten SET saldo = saldo - 50 WHERE id = 1;
                                                                                                    UPDATE konten SET saldo = saldo + 50 WHERE id = 2;
                                                                                                    COMMIT;   -- oder ROLLBACK; zum Verwerfen
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (33, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (33, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (33, 'macos');

-- Langsame Datenbankabfragen beschleunigen: EXPLAIN und Indexe
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (34, 'datenbank-indexe-performance', 'Langsame Datenbankabfragen beschleunigen: EXPLAIN und Indexe', 'Langsame Abfragen analysieren und mit dem richtigen Index beschleunigen.', 7, 'experte',
                                                                                                    '
                                                                                                    ## 1. Abfrage analysieren
                                                                                                    ```sql
                                                                                                    EXPLAIN ANALYZE
                                                                                                    SELECT * FROM bestellungen WHERE kunde_id = 42;
                                                                                                    ```
                                                                                                    Achte auf:
                                                                                                    - **Seq Scan** auf großen Tabellen → es wird die ganze Tabelle gelesen.
                                                                                                    - **actual time** – wo geht die Zeit verloren?
                                                                                                    - Große Abweichung zwischen geschätzten (`rows=`) und tatsächlichen Zeilen → Statistiken veraltet: `ANALYZE tabelle;`

                                                                                                    ## 2. Index anlegen
                                                                                                    ```sql
                                                                                                    CREATE INDEX bestellungen_kunde_idx ON bestellungen (kunde_id);
                                                                                                    -- auf Produktivsystemen ohne Schreibsperre:
                                                                                                    CREATE INDEX CONCURRENTLY bestellungen_kunde_idx ON bestellungen (kunde_id);
                                                                                                    ```

                                                                                                    ## Welcher Index wofür?
                                                                                                    | Situation | Index |
                                                                                                    |---|---|
                                                                                                    | `=`, `<`, `>`, `ORDER BY` | B-Tree (Standard) |
                                                                                                    | mehrere Spalten im WHERE | zusammengesetzter Index, häufigste Filterspalte zuerst |
                                                                                                    | Volltextsuche, Arrays, JSONB | GIN |
                                                                                                    | `LIKE ''%text%''` | GIN mit `pg_trgm` |
                                                                                                    | nur ein Teil der Zeilen relevant | Partieller Index: `... WHERE aktiv` |

                                                                                                    ## Wann Indexe nicht helfen
                                                                                                    - Sehr kleine Tabellen.
                                                                                                    - Funktionen auf der Spalte: `WHERE lower(email) = ...` braucht einen Index auf `lower(email)`.
                                                                                                    - Jeder Index verlangsamt `INSERT`/`UPDATE` – keine Indexe „auf Verdacht".

                                                                                                    ## Langsamste Abfragen finden
                                                                                                    Erweiterung **pg_stat_statements** aktivieren und nach `total_exec_time` sortieren.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (34, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (34, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (34, 'macos');

-- Sichere Passwörter und Passwortmanager
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (35, 'passwortmanager-nutzen', 'Sichere Passwörter und Passwortmanager', 'Warum jedes Konto ein eigenes Passwort braucht und wie ein Passwortmanager das einfach macht.', 8, 'einsteiger',
                                                                                                    '
                                                                                                    ## Die drei Regeln
                                                                                                    1. **Für jedes Konto ein eigenes Passwort.** Wird ein Dienst gehackt, sind sonst alle Konten offen.
                                                                                                    2. **Lang statt kompliziert:** Passphrasen aus 4–5 zufälligen Wörtern (`Tasse-Wolke-Fahrrad-Zitrone`) sind stark und merkbar.
                                                                                                    3. **Zwei-Faktor-Authentifizierung** für wichtige Konten (E-Mail, Bank, Cloud).

                                                                                                    ## Passwortmanager
                                                                                                    Speichert alle Passwörter verschlüsselt; du merkst dir nur ein **Master-Passwort**.

                                                                                                    | Programm | Besonderheit |
                                                                                                    |---|---|
                                                                                                    | Bitwarden | Open Source, kostenlos auf allen Geräten |
                                                                                                    | KeePassXC | Lokal, kein Cloud-Konto, Open Source |
                                                                                                    | 1Password | komfortabel, kostenpflichtig |
                                                                                                    | Browser/OS (Apple-Passwörter, Google) | eingebaut, gut für ein Ökosystem |

                                                                                                    ## Einrichten
                                                                                                    1. Passwortmanager installieren und starkes Master-Passwort wählen (nirgends sonst verwenden!).
                                                                                                    2. Browser-Erweiterung installieren.
                                                                                                    3. Wiederherstellungsdaten (Notfallkit) ausdrucken und sicher aufbewahren.
                                                                                                    4. Nach und nach die wichtigsten Konten auf neue, generierte Passwörter umstellen.

                                                                                                    ## Wurde ich gehackt?
                                                                                                    Auf **haveibeenpwned.com** prüfen, ob deine E-Mail-Adresse in bekannten Datenlecks vorkommt.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (35, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (35, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (35, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (35, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (35, 'ios');

-- Zwei-Faktor-Authentifizierung (2FA) und Passkeys einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (36, 'zwei-faktor-authentifizierung', 'Zwei-Faktor-Authentifizierung (2FA) und Passkeys einrichten', 'Konten mit einem zweiten Faktor schützen – Authenticator-App, Sicherheitsschlüssel oder Passkey.', 8, 'einsteiger',
                                                                                                    '
                                                                                                    ## Was ist 2FA?
                                                                                                    Zusätzlich zum Passwort brauchst du etwas, das du **besitzt** (Handy, Schlüssel). Ein gestohlenes Passwort allein reicht dann nicht mehr.

                                                                                                    ## Methoden (von sicher nach weniger sicher)
                                                                                                    1. **Passkey / Sicherheitsschlüssel** (FIDO2, z. B. YubiKey) – phishing-resistent.
                                                                                                    2. **Authenticator-App** (TOTP: Aegis, 2FAS, Google/Microsoft Authenticator, Bitwarden) – 6-stelliger Code.
                                                                                                    3. **SMS-Code** – besser als nichts, aber anfällig (SIM-Swapping).

                                                                                                    ## Einrichten (Authenticator-App)
                                                                                                    1. Im Konto unter **Sicherheit → Zwei-Faktor/Bestätigung in zwei Schritten** aktivieren.
                                                                                                    2. QR-Code mit der App scannen.
                                                                                                    3. Angezeigten Code zur Bestätigung eingeben.
                                                                                                    4. **Backup-Codes** herunterladen/ausdrucken und sicher aufbewahren!

                                                                                                    ## Passkeys
                                                                                                    Passkeys ersetzen das Passwort ganz: Anmeldung per Fingerabdruck/Gesicht/PIN am eigenen Gerät. Bei Diensten, die es anbieten, unter Sicherheitseinstellungen „Passkey erstellen" wählen. Synchronisiert werden sie über Apple/Google/Microsoft oder einen Passwortmanager.

                                                                                                    ## Handy verloren?
                                                                                                    Mit Backup-Codes anmelden und 2FA neu einrichten. Deshalb: Backup-Codes **nie** nur auf dem Handy speichern.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (36, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (36, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (36, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (36, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (36, 'ios');

-- Phishing-Mails und Betrugsnachrichten erkennen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (37, 'phishing-erkennen', 'Phishing-Mails und Betrugsnachrichten erkennen', 'Typische Merkmale von Phishing und was zu tun ist, wenn man doch geklickt hat.', 8, 'einsteiger',
                                                                                                    '
                                                                                                    ## Warnsignale
                                                                                                    - **Druck und Angst:** „Ihr Konto wird in 24 Stunden gesperrt!"
                                                                                                    - **Absenderadresse** passt nicht zum Unternehmen (`service@paypa1-sicherheit.info`).
                                                                                                    - **Link-Ziel** stimmt nicht – mit der Maus über den Link fahren (nicht klicken) und Adresse prüfen.
                                                                                                    - Allgemeine Anrede, Rechtschreibfehler (zunehmend seltener!).
                                                                                                    - Aufforderung, **Passwort, TAN oder Kartendaten** einzugeben.
                                                                                                    - Unerwartete Anhänge (`.zip`, `.html`, Office-Dateien mit Makros).
                                                                                                    - SMS/Messenger: „Paket konnte nicht zugestellt werden", „Hallo Mama, das ist meine neue Nummer".

                                                                                                    ## Goldene Regel
                                                                                                    Nie über den Link in der Nachricht einloggen. Stattdessen die Seite **selbst** im Browser aufrufen oder die App öffnen.

                                                                                                    ## Doch geklickt oder Daten eingegeben?
                                                                                                    1. **Sofort Passwort ändern** – auch bei allen Konten mit demselben Passwort.
                                                                                                    2. Bei Bankdaten: Bank anrufen bzw. **Sperr-Notruf 116 116**.
                                                                                                    3. Bei geöffnetem Anhang: Gerät vom Netz trennen, Virenscan durchführen.
                                                                                                    4. In der Firma: **sofort die IT informieren** – das ist kein Grund zur Scham.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (37, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (37, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (37, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (37, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (37, 'ios');

-- Festplatte verschlüsseln (BitLocker, FileVault, LUKS)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (38, 'festplatte-verschluesseln', 'Festplatte verschlüsseln (BitLocker, FileVault, LUKS)', 'Daten auf Laptop und PC bei Diebstahl schützen – mit den eingebauten Verschlüsselungen.', 8, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Warum?
                                                                                                    Ohne Verschlüsselung kann jeder, der deinen Laptop hat, die Festplatte ausbauen und alles lesen – das Windows-Passwort schützt davor **nicht**.

                                                                                                    ## Windows: BitLocker / Geräteverschlüsselung
                                                                                                    - **Windows Pro/Enterprise:** Systemsteuerung → **BitLocker-Laufwerkverschlüsselung** → *BitLocker aktivieren*.
                                                                                                    - **Windows Home:** Einstellungen → Datenschutz & Sicherheit → **Geräteverschlüsselung** (wenn verfügbar).
                                                                                                    - Prüfen per Admin-Konsole: `manage-bde -status`

                                                                                                    ## macOS: FileVault
                                                                                                    **Systemeinstellungen → Datenschutz & Sicherheit → FileVault → Einschalten.** Auf Macs mit Apple-Chip läuft das praktisch ohne Leistungsverlust.

                                                                                                    ## Linux: LUKS
                                                                                                    Am einfachsten bei der **Installation** die Option „Festplatte verschlüsseln" wählen. Nachträglich ist es aufwendig (Neuinstallation empfohlen).
                                                                                                    Externe Laufwerke: mit GNOME *Laufwerke* oder `cryptsetup luksFormat`.

                                                                                                    ## ⚠️ Wiederherstellungsschlüssel sichern!
                                                                                                    Ohne Passwort **und** ohne Wiederherstellungsschlüssel sind die Daten für immer verloren.
                                                                                                    - Schlüssel ausdrucken oder im Passwortmanager speichern.
                                                                                                    - Bei Microsoft-Konto: unter aka.ms/myrecoverykey hinterlegt – vorher prüfen, ob er dort wirklich steht.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (38, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (38, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (38, 'linux');

-- Die 3-2-1-Backup-Regel: So sicherst du richtig
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (39, 'backup-strategie-3-2-1', 'Die 3-2-1-Backup-Regel: So sicherst du richtig', 'Eine einfache, bewährte Strategie gegen Datenverlust durch Defekt, Diebstahl oder Ransomware.', 9, 'einsteiger',
                                                                                                    '
                                                                                                    ## Die Regel
                                                                                                    - **3** Kopien deiner Daten (Original + 2 Backups)
                                                                                                    - auf **2** verschiedenen Medien (z. B. interne SSD + externe Festplatte/NAS)
                                                                                                    - **1** Kopie außer Haus (Cloud oder Festplatte bei Familie/im Büro)

                                                                                                    ## Warum so?
                                                                                                    | Gefahr | Schützt davor |
                                                                                                    |---|---|
                                                                                                    | Festplatte defekt | zweites Medium |
                                                                                                    | Brand, Einbruch, Wasser | Kopie außer Haus |
                                                                                                    | Ransomware / versehentlich gelöscht | Backup mit **Versionen**, das nicht dauerhaft verbunden ist |

                                                                                                    ## Wichtig
                                                                                                    - **Synchronisierung ist kein Backup:** Löschst du in OneDrive/Dropbox, ist es auch in der Cloud weg (abgesehen vom Papierkorb).
                                                                                                    - Backups **automatisieren** – manuell wird es vergessen.
                                                                                                    - **Wiederherstellung testen:** regelmäßig eine Datei zurückholen.
                                                                                                    - Externe Backup-Festplatte nach dem Backup **abstecken** (Schutz vor Ransomware).

                                                                                                    ## Werkzeuge
                                                                                                    - Windows: Dateiversionsverlauf, Windows-Sicherung, Veeam Agent (kostenlos)
                                                                                                    - macOS: Time Machine
                                                                                                    - Linux: Déjà Dup, rsync, restic, BorgBackup
                                                                                                    - Cloud-Backup: Backblaze, restic/Borg auf Speicher eines Anbieters
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (39, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (39, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (39, 'linux');

-- Backups unter Windows einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (40, 'backup-windows', 'Backups unter Windows einrichten', 'Eigene Dateien unter Windows automatisch auf eine externe Festplatte sichern.', 9, 'einsteiger',
                                                                                                    '
                                                                                                    ## Dateiversionsverlauf (empfohlen für persönliche Dateien)
                                                                                                    Sichert Bibliotheken, Desktop usw. automatisch mit **älteren Versionen**.
                                                                                                    1. Externe Festplatte anschließen.
                                                                                                    2. **Systemsteuerung → Dateiversionsverlauf** (in der Suche „Dateiversionsverlauf" eingeben).
                                                                                                    3. Laufwerk auswählen → **Einschalten**.
                                                                                                    4. Unter *Erweiterte Einstellungen* Intervall (z. B. stündlich) und Aufbewahrung festlegen.

                                                                                                    Wiederherstellen: Rechtsklick auf Ordner → **Eigenschaften → Vorgängerversionen** oder im Dateiversionsverlauf **Persönliche Dateien wiederherstellen**.

                                                                                                    ## Windows-Sicherung (App)
                                                                                                    Sichert Ordner, Einstellungen und Apps-Liste in **OneDrive** – praktisch für den Umzug auf einen neuen PC, aber kein vollständiges Backup.

                                                                                                    ## Ganzes System sichern
                                                                                                    Für ein komplettes Abbild (Windows + Programme) eignen sich Tools wie **Veeam Agent for Windows Free** oder **Macrium Reflect**.

                                                                                                    ## Für Fortgeschrittene: robocopy
                                                                                                    Ordner spiegeln:
                                                                                                    ```cmd
                                                                                                    robocopy "C:\Users\Max\Dokumente" "E:\Backup\Dokumente" /MIR /R:2 /W:5 /LOG:E:\Backup\log.txt
                                                                                                    ```
                                                                                                    ⚠️ `/MIR` **löscht im Ziel**, was in der Quelle fehlt – ein versehentlich gelöschtes Original wird beim nächsten Lauf auch im Backup gelöscht. Für echte Backups mit Versionen lieber den Dateiversionsverlauf nutzen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (40, 'windows');

-- Backups unter Linux mit rsync (und Time Machine auf dem Mac)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (41, 'backup-linux-rsync', 'Backups unter Linux mit rsync (und Time Machine auf dem Mac)', 'Ordner mit rsync zuverlässig auf ein externes Laufwerk oder einen Server sichern.', 9, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Grundbefehl
                                                                                                    ```bash
                                                                                                    rsync -aAXv --delete /home/max/ /media/max/Backup/home/
                                                                                                    ```
                                                                                                    | Option | Bedeutung |
                                                                                                    |---|---|
                                                                                                    | `-a` | Archivmodus: Rechte, Zeiten, Links erhalten |
                                                                                                    | `-A -X` | ACLs und erweiterte Attribute |
                                                                                                    | `-v` | ausführliche Ausgabe |
                                                                                                    | `--delete` | im Ziel löschen, was in der Quelle fehlt |
                                                                                                    | `--dry-run` | nur anzeigen, was passieren würde |

                                                                                                    ⚠️ Der **abschließende Schrägstrich** zählt: `/home/max/` kopiert den *Inhalt*, `/home/max` den Ordner selbst.

                                                                                                    ## Immer zuerst testen
                                                                                                    ```bash
                                                                                                    rsync -aAXv --delete --dry-run /home/max/ /media/max/Backup/home/
                                                                                                    ```

                                                                                                    ## Auf einen Server (über SSH)
                                                                                                    ```bash
                                                                                                    rsync -aAXv --delete -e ssh /home/max/ backup@nas:/backup/max/
                                                                                                    ```

                                                                                                    ## Ausschlüsse
                                                                                                    ```bash
                                                                                                    rsync -aAXv --exclude=''.cache'' --exclude=''Downloads'' /home/max/ /media/max/Backup/home/
                                                                                                    ```

                                                                                                    ## Mit Versionen
                                                                                                    rsync spiegelt nur. Für Backups mit Versionsverlauf und Verschlüsselung: **restic** oder **BorgBackup**.

                                                                                                    ## macOS: Time Machine
                                                                                                    Externe Festplatte anschließen → **Systemeinstellungen → Allgemein → Time Machine → Backup-Volume hinzufügen**. Sichert stündlich mit Versionen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (41, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (41, 'macos');

-- Gelöschte Dateien wiederherstellen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (42, 'geloeschte-dateien-wiederherstellen', 'Gelöschte Dateien wiederherstellen', 'Was du tun kannst, wenn wichtige Dateien gelöscht wurden – und was du sofort lassen solltest.', 9, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Sofort: nichts mehr auf das Laufwerk schreiben!
                                                                                                    Jede neue Datei kann die gelöschten Daten überschreiben. Keine Programme installieren, keine Downloads auf dieses Laufwerk.

                                                                                                    ## Der Reihe nach prüfen
                                                                                                    1. **Papierkorb** (auch im Cloud-Speicher: OneDrive, Google Drive, Dropbox haben eigene Papierkörbe, meist 30 Tage).
                                                                                                    2. **Vorgängerversionen** (Windows: Rechtsklick auf Ordner → Eigenschaften → Vorgängerversionen) bzw. **Time Machine** am Mac.
                                                                                                    3. **Backups** (externe Festplatte, NAS).

                                                                                                    ## Wiederherstellungs-Software
                                                                                                    Programme auf einem **anderen** Laufwerk/USB-Stick starten:
                                                                                                    - **PhotoRec / TestDisk** (kostenlos, alle Systeme) – findet Dateien anhand ihrer Struktur.
                                                                                                    - **Windows File Recovery** (`winfr`, aus dem Microsoft Store, Kommandozeile):
                                                                                                      ```cmd
                                                                                                      winfr C: E:\Rettung /regular /n \Users\Max\Dokumente\
                                                                                                      ```
                                                                                                      Ziel (`E:`) muss ein anderes Laufwerk sein.

                                                                                                    ## SSDs: geringe Chancen
                                                                                                    SSDs löschen freigegebene Blöcke durch **TRIM** oft innerhalb von Minuten endgültig. Bei SSDs sind Backups der einzige verlässliche Schutz.

                                                                                                    ## Defekte Festplatte (klackert, wird nicht erkannt)
                                                                                                    Nicht weiter benutzen – jeder Startversuch kann den Schaden vergrößern. Für wichtige Daten einen **professionellen Datenretter** beauftragen.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (42, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (42, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (42, 'linux');

-- Git einrichten und die ersten Schritte
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (43, 'git-erste-schritte', 'Git einrichten und die ersten Schritte', 'Git installieren, konfigurieren und die wichtigsten Befehle für den Alltag.', 10, 'einsteiger',
                                                                                                    '
                                                                                                    ## Installation
                                                                                                    - **Windows:** `winget install -e --id Git.Git` (oder git-scm.com)
                                                                                                    - **macOS:** `xcode-select --install` oder `brew install git`
                                                                                                    - **Linux:** `sudo apt install git`

                                                                                                    ## Einmalig konfigurieren
                                                                                                    ```bash
                                                                                                    git config --global user.name "Max Mustermann"
                                                                                                    git config --global user.email "max@example.com"
                                                                                                    git config --global init.defaultBranch main
                                                                                                    ```

                                                                                                    ## Neues Projekt
                                                                                                    ```bash
                                                                                                    git init
                                                                                                    git add .
                                                                                                    git commit -m "Erster Commit"
                                                                                                    git remote add origin git@github.com:max/projekt.git
                                                                                                    git push -u origin main
                                                                                                    ```

                                                                                                    ## Bestehendes Projekt holen
                                                                                                    ```bash
                                                                                                    git clone git@github.com:max/projekt.git
                                                                                                    ```

                                                                                                    ## Täglicher Ablauf
                                                                                                    ```bash
                                                                                                    git pull                     # neueste Änderungen holen
                                                                                                    git status                   # was hat sich geändert?
                                                                                                    git add datei.py             # Änderungen vormerken
                                                                                                    git commit -m "Fehler beim Login behoben"
                                                                                                    git push
                                                                                                    ```

                                                                                                    ## Branches
                                                                                                    ```bash
                                                                                                    git switch -c feature/suche   # neuen Branch erstellen und wechseln
                                                                                                    git switch main
                                                                                                    git merge feature/suche
                                                                                                    ```

                                                                                                    ## .gitignore
                                                                                                    Datei `.gitignore` im Projektordner, z. B.:
                                                                                                    ```
                                                                                                    .venv/
                                                                                                    node_modules/
                                                                                                    .env
                                                                                                    *.log
                                                                                                    ```
                                                                                                    **Passwörter und `.env`-Dateien niemals committen.**

                                                                                                    ## Letzten Commit korrigieren (noch nicht gepusht)
                                                                                                    ```bash
                                                                                                    git commit --amend
                                                                                                    ```
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (43, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (43, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (43, 'linux');

-- Python installieren und virtuelle Umgebungen (venv) nutzen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (44, 'python-installieren-venv', 'Python installieren und virtuelle Umgebungen (venv) nutzen', 'Python richtig installieren und Projekte mit venv sauber voneinander trennen.', 10, 'einsteiger',
                                                                                                    '
                                                                                                    ## Installation
                                                                                                    **Windows:** Installer von python.org oder:
                                                                                                    ```powershell
                                                                                                    winget install -e --id Python.Python.3.13
                                                                                                    ```
                                                                                                    Beim offiziellen Installer **„Add python.exe to PATH"** anhaken. Starten mit `py` oder `python`.

                                                                                                    **macOS:** `brew install python` (Aufruf: `python3`).

                                                                                                    **Linux (Debian/Ubuntu):**
                                                                                                    ```bash
                                                                                                    sudo apt install python3 python3-venv python3-pip
                                                                                                    ```

                                                                                                    ## Virtuelle Umgebung anlegen
                                                                                                    Jedes Projekt bekommt eigene Pakete:
                                                                                                    ```bash
                                                                                                    cd mein-projekt
                                                                                                    python -m venv .venv          # Linux/macOS ggf. python3
                                                                                                    ```
                                                                                                    Aktivieren:
                                                                                                    ```bash
                                                                                                    source .venv/bin/activate     # Linux/macOS
                                                                                                    .venv\Scripts\activate        # Windows (cmd/PowerShell)
                                                                                                    ```
                                                                                                    Danach steht `(.venv)` vor der Eingabezeile.

                                                                                                    ## Pakete installieren
                                                                                                    ```bash
                                                                                                    pip install requests psycopg[binary]
                                                                                                    pip freeze > requirements.txt     # Abhängigkeiten festhalten
                                                                                                    pip install -r requirements.txt   # auf anderem Rechner wiederherstellen
                                                                                                    deactivate                        # Umgebung verlassen
                                                                                                    ```

                                                                                                    ## Häufige Fehler
                                                                                                    - **„externally-managed-environment"** (neuere Linux-Distributionen): Pakete nicht systemweit mit pip installieren, sondern im venv.
                                                                                                    - **PowerShell: „Ausführung von Skripts ist deaktiviert"**:
                                                                                                      `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`
                                                                                                    - `.venv` gehört in die `.gitignore`.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (44, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (44, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (44, 'linux');

-- Docker installieren und die wichtigsten Befehle
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (45, 'docker-installieren', 'Docker installieren und die wichtigsten Befehle', 'Docker auf Windows, Mac und Linux installieren und Container mit docker compose betreiben.', 10, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Installation
                                                                                                    - **Windows / macOS:** **Docker Desktop** von docker.com installieren. Unter Windows wird WSL 2 als Unterbau genutzt.
                                                                                                    - **Linux (Ubuntu/Debian):** Offizielles Repository nach Anleitung auf docs.docker.com einbinden, dann:
                                                                                                      ```bash
                                                                                                      sudo apt install docker-ce docker-ce-cli containerd.io docker-compose-plugin
                                                                                                      sudo usermod -aG docker $USER     # danach neu anmelden
                                                                                                      ```

                                                                                                    ## Testen
                                                                                                    ```bash
                                                                                                    docker run hello-world
                                                                                                    ```

                                                                                                    ## Wichtige Befehle
                                                                                                    | Befehl | Zweck |
                                                                                                    |---|---|
                                                                                                    | `docker ps` / `docker ps -a` | laufende / alle Container |
                                                                                                    | `docker images` | lokale Images |
                                                                                                    | `docker run -d -p 8080:80 nginx` | Container im Hintergrund starten |
                                                                                                    | `docker logs -f <name>` | Logs live |
                                                                                                    | `docker exec -it <name> sh` | Shell im Container |
                                                                                                    | `docker stop <name>` / `docker rm <name>` | stoppen / löschen |
                                                                                                    | `docker system prune` | Aufräumen (ungenutzte Daten) |

                                                                                                    ## docker compose
                                                                                                    Datei `compose.yaml`:
                                                                                                    ```yaml
                                                                                                    services:
                                                                                                      db:
                                                                                                        image: postgres:17
                                                                                                        environment:
                                                                                                          POSTGRES_PASSWORD: geheim
                                                                                                        ports:
                                                                                                          - "5432:5432"
                                                                                                        volumes:
                                                                                                          - pgdata:/var/lib/postgresql/data
                                                                                                    volumes:
                                                                                                      pgdata:
                                                                                                    ```
                                                                                                    ```bash
                                                                                                    docker compose up -d
                                                                                                    docker compose logs -f
                                                                                                    docker compose down          # Daten im Volume bleiben erhalten
                                                                                                    ```

                                                                                                    ## Hinweis
                                                                                                    Daten in Containern gehen beim Löschen verloren – alles Wichtige in **Volumes** speichern.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (45, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (45, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (45, 'linux');

-- Node.js installieren (mit Versionsverwaltung)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (46, 'nodejs-installieren', 'Node.js installieren (mit Versionsverwaltung)', 'Node.js und npm installieren – am besten über eine Versionsverwaltung wie nvm oder fnm.', 10, 'einsteiger',
                                                                                                    '
                                                                                                    ## Empfehlung: Versionsverwaltung
                                                                                                    So kannst du pro Projekt eine andere Node-Version nutzen.

                                                                                                    **Linux/macOS – nvm:**
                                                                                                    Installationsbefehl aus dem README auf github.com/nvm-sh/nvm ausführen, Terminal neu öffnen, dann:
                                                                                                    ```bash
                                                                                                    nvm install --lts
                                                                                                    nvm use --lts
                                                                                                    node -v && npm -v
                                                                                                    ```

                                                                                                    **Windows – fnm oder nvm-windows:**
                                                                                                    ```powershell
                                                                                                    winget install -e --id Schniz.fnm
                                                                                                    fnm install --lts
                                                                                                    fnm use lts-latest
                                                                                                    ```
                                                                                                    (Für fnm die Shell-Einrichtung laut README in dein PowerShell-Profil eintragen.)

                                                                                                    ## Alternativ: direkt
                                                                                                    Installer von **nodejs.org** – immer die **LTS-Version** nehmen.

                                                                                                    ## Erstes Projekt
                                                                                                    ```bash
                                                                                                    mkdir mein-projekt && cd mein-projekt
                                                                                                    npm init -y
                                                                                                    npm install express
                                                                                                    ```
                                                                                                    - `package.json` beschreibt das Projekt, `package-lock.json` fixiert die Versionen (beides committen).
                                                                                                    - `node_modules/` gehört in die `.gitignore`. Auf einem anderen Rechner: `npm install` bzw. `npm ci`.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (46, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (46, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (46, 'linux');

-- WSL: Linux unter Windows nutzen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (47, 'wsl-installieren', 'WSL: Linux unter Windows nutzen', 'Mit dem Windows-Subsystem für Linux ein echtes Linux (z. B. Ubuntu) direkt in Windows betreiben.', 10, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Installation
                                                                                                    PowerShell **als Administrator**:
                                                                                                    ```powershell
                                                                                                    wsl --install
                                                                                                    ```
                                                                                                    Installiert WSL 2 und Ubuntu. Nach dem Neustart Benutzername und Passwort für Linux festlegen.

                                                                                                    ## Andere Distribution
                                                                                                    ```powershell
                                                                                                    wsl --list --online
                                                                                                    wsl --install -d Debian
                                                                                                    ```

                                                                                                    ## Wichtige Befehle (PowerShell)
                                                                                                    | Befehl | Zweck |
                                                                                                    |---|---|
                                                                                                    | `wsl` | Standard-Distribution starten |
                                                                                                    | `wsl -l -v` | installierte Distributionen + Version |
                                                                                                    | `wsl --shutdown` | alle WSL-Instanzen beenden |
                                                                                                    | `wsl --update` | WSL aktualisieren |

                                                                                                    ## Dateien austauschen
                                                                                                    - Linux-Dateien im Explorer: `\\wsl$\Ubuntu\home\<name>`
                                                                                                    - Windows-Laufwerke in Linux: `/mnt/c/Users/...`
                                                                                                    - Aus Linux den Explorer öffnen: `explorer.exe .`

                                                                                                    ## Tipp
                                                                                                    Projekte **im Linux-Dateisystem** (`~/projekte`) ablegen statt unter `/mnt/c` – das ist deutlich schneller. VS Code verbindet sich mit `code .` aus WSL heraus.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (47, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (47, 'linux');

-- Visual Studio Code einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (48, 'vscode-einrichten', 'Visual Studio Code einrichten', 'VS Code installieren, sinnvolle Erweiterungen und Einstellungen für den Start.', 10, 'einsteiger',
                                                                                                    '
                                                                                                    ## Installation
                                                                                                    - Windows: `winget install -e --id Microsoft.VisualStudioCode` (Option „Mit Code öffnen" im Kontextmenü anhaken)
                                                                                                    - macOS: `brew install --cask visual-studio-code`
                                                                                                    - Linux: `.deb`/`.rpm` von code.visualstudio.com oder Snap

                                                                                                    ## Nützliche Erweiterungen
                                                                                                    | Erweiterung | Wofür |
                                                                                                    |---|---|
                                                                                                    | German Language Pack | deutsche Oberfläche |
                                                                                                    | Python / Pylance | Python-Entwicklung |
                                                                                                    | ESLint, Prettier | JavaScript/TypeScript |
                                                                                                    | GitLens | Git-Historie im Editor |
                                                                                                    | Docker | Container verwalten |
                                                                                                    | WSL / Remote - SSH | auf WSL bzw. Servern arbeiten |
                                                                                                    | PostgreSQL (z. B. von Microsoft) | Datenbank direkt im Editor abfragen |

                                                                                                    ## Wichtige Tastenkürzel
                                                                                                    | Kürzel | Funktion |
                                                                                                    |---|---|
                                                                                                    | Strg + Umschalt + P | Befehlspalette (alles finden) |
                                                                                                    | Strg + P | Datei öffnen |
                                                                                                    | Strg + ö / Strg + ` | Terminal |
                                                                                                    | Strg + D | nächstes gleiches Wort mit markieren |
                                                                                                    | Alt + Klick | mehrere Cursor |
                                                                                                    | F2 | Symbol umbenennen |

                                                                                                    ## Einstellungen synchronisieren
                                                                                                    Unten links Zahnrad → **Einstellungssynchronisierung aktivieren** (mit GitHub- oder Microsoft-Konto).
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (48, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (48, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (48, 'linux');

-- E-Mail-Konto einrichten (IMAP/SMTP) in Outlook und Thunderbird
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (49, 'email-konto-einrichten-imap', 'E-Mail-Konto einrichten (IMAP/SMTP) in Outlook und Thunderbird', 'E-Mail-Postfach in einem Mailprogramm einrichten – mit den richtigen Server-Einstellungen.', 11, 'einsteiger',
                                                                                                    '
                                                                                                    ## IMAP oder POP3?
                                                                                                    - **IMAP** (empfohlen): Mails bleiben auf dem Server, alle Geräte sehen denselben Stand.
                                                                                                    - **POP3**: Mails werden heruntergeladen und meist vom Server gelöscht – nur für Sonderfälle.

                                                                                                    ## Typische Server-Einstellungen
                                                                                                    | | Server | Port | Verschlüsselung |
                                                                                                    |---|---|---|---|
                                                                                                    | Posteingang (IMAP) | `imap.anbieter.de` | **993** | SSL/TLS |
                                                                                                    | Postausgang (SMTP) | `smtp.anbieter.de` | **587** | STARTTLS |
                                                                                                    | (alternativ SMTP) | | 465 | SSL/TLS |

                                                                                                    Die genauen Servernamen stehen in der Hilfe deines Anbieters. Benutzername ist meist die vollständige E-Mail-Adresse.

                                                                                                    ## Outlook (klassisch)
                                                                                                    1. **Datei → Konto hinzufügen**.
                                                                                                    2. E-Mail-Adresse eingeben → **Erweiterte Optionen → Ich möchte mein Konto manuell einrichten**.
                                                                                                    3. **IMAP** wählen, Server und Ports eintragen, Passwort eingeben.

                                                                                                    ## Neues Outlook / Windows-Mail
                                                                                                    **Einstellungen → Konten → E-Mail-Konten → Konto hinzufügen**; bei bekannten Anbietern genügt Adresse + Passwort.

                                                                                                    ## Thunderbird
                                                                                                    **Konten-Einstellungen → Konto-Aktionen → E-Mail-Konto hinzufügen.** Thunderbird findet die Einstellungen meist automatisch.

                                                                                                    ## Anmeldung schlägt fehl?
                                                                                                    - Bei Gmail, Outlook.com und anderen großen Anbietern ist oft eine **Anmeldung über den Browser (OAuth)** oder ein **App-Passwort** nötig, wenn 2FA aktiv ist.
                                                                                                    - Manche Anbieter (z. B. GMX, WEB.DE) erfordern, dass der **IMAP-Zugriff** erst im Webmail freigeschaltet wird.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (49, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (49, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (49, 'linux');

-- PDFs erstellen, zusammenfügen und bearbeiten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (50, 'pdf-erstellen-bearbeiten', 'PDFs erstellen, zusammenfügen und bearbeiten', 'Dokumente als PDF speichern und PDFs zusammenfügen oder aufteilen – mit Bordmitteln und kostenlosen Tools.', 11, 'einsteiger',
                                                                                                    '
                                                                                                    ## PDF erstellen
                                                                                                    - **Aus jedem Programm (Windows):** Drucken → Drucker **„Microsoft Print to PDF"**.
                                                                                                    - **Office/LibreOffice:** Datei → **Speichern unter / Exportieren → PDF**.
                                                                                                    - **macOS:** Drucken → unten links **PDF → Als PDF sichern**.

                                                                                                    ## PDFs zusammenfügen / Seiten neu anordnen
                                                                                                    - **macOS – Vorschau:** PDF öffnen, Seitenleiste einblenden, weitere PDFs in die Seitenleiste ziehen, Seiten verschieben, sichern.
                                                                                                    - **Windows – PDF24 Creator** (kostenlos, arbeitet lokal): Dateien zusammenfügen, teilen, komprimieren, schwärzen.
                                                                                                    - **Linux / Kommandozeile:**
                                                                                                      ```bash
                                                                                                      pdfunite teil1.pdf teil2.pdf gesamt.pdf          # aus poppler-utils
                                                                                                      qpdf eingabe.pdf --pages . 1-3 -- auszug.pdf      # Seiten 1–3 extrahieren
                                                                                                      ```

                                                                                                    ## Formulare ausfüllen und unterschreiben
                                                                                                    Edge, Firefox und Acrobat Reader können PDF-Formulare ausfüllen und eine gezeichnete Unterschrift einfügen. Am Mac: Vorschau → Markierungswerkzeuge → **Signieren**.

                                                                                                    ## Datenschutz
                                                                                                    Vertrauliche Dokumente (Verträge, Ausweise, Gehaltsabrechnungen) **nicht** in Online-PDF-Tools hochladen – lokale Programme verwenden.

                                                                                                    ## Schwärzen
                                                                                                    Ein schwarzer Balken darüber **entfernt den Text nicht**! Echte Schwärzungsfunktion nutzen (Acrobat Pro, PDF24 „Schwärzen") und Ergebnis prüfen, indem man den Text zu kopieren versucht.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (50, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (50, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (50, 'linux');

-- Der PC startet nicht – systematische Fehlersuche
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (51, 'pc-startet-nicht', 'Der PC startet nicht – systematische Fehlersuche', 'Vom toten PC bis zum hängenden Windows-Logo: Schritt für Schritt die Ursache finden.', 12, 'fortgeschritten',
                                                                                                    '
                                                                                                    ## Fall 1: Gar keine Reaktion (keine Lüfter, keine LEDs)
                                                                                                    - Steckdose, Steckerleiste, Netzteilschalter (Rückseite) prüfen.
                                                                                                    - Laptop: Netzteil-LED leuchtet? Akku ganz leer – 30 Minuten laden lassen.
                                                                                                    - Laptop ohne Netzteil: Power-Taste **30 Sekunden** gedrückt halten (Reststrom entladen), dann mit Netzteil starten.

                                                                                                    ## Fall 2: Lüfter laufen, aber kein Bild
                                                                                                    - Monitor an, richtiger **Eingang** (HDMI/DP) gewählt?
                                                                                                    - Monitorkabel bei Desktop-PCs an der **Grafikkarte** einstecken, nicht am Mainboard.
                                                                                                    - Pieptöne/Diagnose-LEDs am Mainboard → im Handbuch nachschlagen (oft RAM-Problem).
                                                                                                    - Arbeitsspeicher aus- und wieder einbauen (Rechner vom Strom trennen!).

                                                                                                    ## Fall 3: Herstellerlogo erscheint, Windows startet nicht
                                                                                                    - Externe Geräte (USB-Sticks, Festplatten) abziehen.
                                                                                                    - Windows startet nach 2–3 Fehlversuchen die **Automatische Reparatur**. Dort: **Erweiterte Optionen →**
                                                                                                      - *Starthilfe*
                                                                                                      - *Deinstallieren von Updates* (wenn es nach einem Update anfing)
                                                                                                      - *Systemwiederherstellung*
                                                                                                      - *Starteinstellungen → Abgesicherter Modus*
                                                                                                    - „Kein bootfähiges Gerät": Wird die SSD im **BIOS/UEFI** erkannt? Startreihenfolge prüfen.

                                                                                                    ## Fall 4: Startet und geht sofort wieder aus
                                                                                                    Oft **Überhitzung** (verstaubter Lüfter) oder ein defektes Netzteil.

                                                                                                    ## Daten retten
                                                                                                    Startet das System gar nicht mehr: Festplatte ausbauen und per USB-Adapter an einem anderen PC auslesen, oder von einem Linux-Live-USB-Stick starten.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (51, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (51, 'linux');

-- Der Computer ist langsam – die häufigsten Ursachen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (52, 'pc-langsam', 'Der Computer ist langsam – die häufigsten Ursachen', 'Einen langsamen PC oder Mac wieder schneller machen – ohne zweifelhafte „Tuning-Tools".', 12, 'einsteiger',
                                                                                                    '
                                                                                                    ## 1. Was bremst gerade?
                                                                                                    - **Windows:** Task-Manager (Strg + Umschalt + Esc) → nach **CPU**, **Arbeitsspeicher** und **Datenträger** sortieren.
                                                                                                    - **macOS:** Programme → Dienstprogramme → **Aktivitätsanzeige**.

                                                                                                    ## 2. Häufige Ursachen und Lösungen
                                                                                                    | Ursache | Lösung |
                                                                                                    |---|---|
                                                                                                    | Zu viele Autostart-Programme | Autostart aufräumen |
                                                                                                    | Festplatte (C:) fast voll | Mind. 15–20 % frei lassen: Speicheroptimierung, Downloads aufräumen |
                                                                                                    | Viele Browser-Tabs/Erweiterungen | Tabs schließen, unnötige Erweiterungen entfernen |
                                                                                                    | Laufende Updates im Hintergrund | warten bzw. Updates abschließen und neu starten |
                                                                                                    | Zu wenig Arbeitsspeicher (≤ 8 GB) | RAM aufrüsten, wenn möglich |
                                                                                                    | Alte **HDD** statt SSD | Umstieg auf SSD – der größte Geschwindigkeitsgewinn für alte Rechner |
                                                                                                    | Überhitzung (Lüfter laut, drosselt) | Lüfter und Lüftungsschlitze entstauben |
                                                                                                    | Schadsoftware | Vollständiger Scan mit Microsoft Defender |

                                                                                                    ## 3. Windows: Speicher freigeben
                                                                                                    **Einstellungen → System → Speicher → Bereinigungsempfehlungen / Speicheroptimierung**.

                                                                                                    ## 4. Neustart statt Ruhezustand
                                                                                                    Viele PCs laufen wochenlang ohne echten Neustart. Ein **Neustart** (nicht Herunterfahren mit Schnellstart) räumt den Speicher auf.

                                                                                                    ## Finger weg
                                                                                                    „PC-Cleaner", „Registry-Optimierer" und ähnliche Tools bringen praktisch nichts und richten teils Schaden an.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (52, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (52, 'macos');

-- Bluetooth-Geräte koppeln (Kopfhörer, Maus, Lautsprecher)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (53, 'bluetooth-geraet-koppeln', 'Bluetooth-Geräte koppeln (Kopfhörer, Maus, Lautsprecher)', 'Bluetooth-Geräte mit PC, Mac oder Smartphone verbinden und Verbindungsprobleme lösen.', 12, 'einsteiger',
                                                                                                    '
                                                                                                    ## Gerät in den Kopplungsmodus bringen
                                                                                                    Meist Bluetooth- oder Power-Taste **einige Sekunden gedrückt halten**, bis eine LED blinkt (Anleitung des Geräts beachten).

                                                                                                    ## Koppeln
                                                                                                    - **Windows 11:** Einstellungen → **Bluetooth & Geräte → Gerät hinzufügen → Bluetooth**.
                                                                                                    - **macOS:** Systemeinstellungen → **Bluetooth** → beim Gerät auf **Verbinden**.
                                                                                                    - **Linux (GNOME/KDE):** Einstellungen → Bluetooth; oder im Terminal:
                                                                                                      ```bash
                                                                                                      bluetoothctl
                                                                                                      power on
                                                                                                      scan on
                                                                                                      pair AA:BB:CC:DD:EE:FF
                                                                                                      connect AA:BB:CC:DD:EE:FF
                                                                                                      trust AA:BB:CC:DD:EE:FF
                                                                                                      ```
                                                                                                    - **Android/iPhone:** Einstellungen → Bluetooth → Gerät antippen.

                                                                                                    ## Probleme
                                                                                                    - **Wird nicht gefunden:** Gerät ist vielleicht noch mit dem Handy verbunden – dort Bluetooth kurz ausschalten.
                                                                                                    - **Verbunden, aber kein Ton (Windows):** Rechts unten Lautsprechersymbol → richtiges **Ausgabegerät** wählen.
                                                                                                    - **Ständige Abbrüche:** Abstand verringern, USB-3-Geräte und WLAN-Router (2,4 GHz) können stören.
                                                                                                    - **Hilft nichts:** Gerät in der Liste **entfernen** und neu koppeln; Bluetooth-Treiber aktualisieren.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (53, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (53, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (53, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (53, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (53, 'ios');

-- Zweiten Monitor anschließen und einrichten
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (54, 'zweiten-monitor-anschliessen', 'Zweiten Monitor anschließen und einrichten', 'Einen zusätzlichen Bildschirm anschließen, Anordnung festlegen und typische Probleme lösen.', 12, 'einsteiger',
                                                                                                    '
                                                                                                    ## Anschlüsse
                                                                                                    | Anschluss | Hinweis |
                                                                                                    |---|---|
                                                                                                    | HDMI | weit verbreitet; für 4K mit 60 Hz HDMI 2.0 nötig |
                                                                                                    | DisplayPort | ideal für PC-Monitore, hohe Bildraten |
                                                                                                    | USB-C / Thunderbolt | nur wenn der Port **DisplayPort-Alt-Mode** unterstützt (Symbol D oder Blitz) |
                                                                                                    | Docking-Station | ein Kabel für Monitor, Strom, USB, LAN |

                                                                                                    ## Windows
                                                                                                    - **Win + P**: *Duplizieren*, *Erweitern* (zwei getrennte Bildschirme) oder *Nur zweiter Bildschirm*.
                                                                                                    - **Einstellungen → System → Anzeige**: Bildschirme per Drag & Drop so anordnen, wie sie auf dem Tisch stehen; **Hauptanzeige** festlegen; Auflösung und Skalierung je Monitor.
                                                                                                    - **Erweiterte Anzeige → Bildwiederholfrequenz** auf den Maximalwert des Monitors stellen.

                                                                                                    ## macOS
                                                                                                    **Systemeinstellungen → Displays → Anordnen**. Die weiße Menüleiste kennzeichnet den Hauptbildschirm. Hinweis: MacBooks mit Basis-Apple-Chip (M1/M2) unterstützen nur **einen** externen Monitor (bei geöffnetem Deckel).

                                                                                                    ## Linux
                                                                                                    Einstellungen → **Bildschirme**, oder `xrandr` (X11).

                                                                                                    ## Kein Bild?
                                                                                                    - Eingang am Monitor (Source/Input) prüfen.
                                                                                                    - Anderes Kabel testen – billige USB-C-Kabel übertragen oft kein Bild.
                                                                                                    - Windows: **Anzeige → Mehrere Bildschirme → Erkennen**.
                                                                                                    - Grafiktreiber aktualisieren.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (54, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (54, 'macos');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (54, 'linux');

-- Zustand von Festplatte und SSD prüfen (SMART)
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (55, 'festplatte-zustand-pruefen', 'Zustand von Festplatte und SSD prüfen (SMART)', 'Frühzeitig erkennen, ob eine Festplatte oder SSD bald ausfällt.', 12, 'fortgeschritten',
                                                                                                    '
                                                                                                    Festplatten und SSDs speichern Diagnosewerte (**S.M.A.R.T.**). Auffällige Werte sind ein Warnsignal – **sofort Backup machen**.

                                                                                                    ## Windows
                                                                                                    - **CrystalDiskInfo** (kostenlos): zeigt Status *Gut / Vorsicht / Schlecht* und Temperatur.
                                                                                                    - **Einstellungen → System → Speicher → Erweiterte Speichereinstellungen → Datenträger & Volumes → Eigenschaften** zeigt bei NVMe-SSDs die geschätzte Restlebensdauer.
                                                                                                    - PowerShell:
                                                                                                      ```powershell
                                                                                                      Get-PhysicalDisk | Get-StorageReliabilityCounter | Select-Object DeviceId, Temperature, Wear, ReadErrorsTotal
                                                                                                      ```

                                                                                                    ## Linux
                                                                                                    ```bash
                                                                                                    sudo apt install smartmontools
                                                                                                    sudo smartctl -a /dev/sda        # SATA
                                                                                                    sudo smartctl -a /dev/nvme0      # NVMe
                                                                                                    sudo smartctl -t short /dev/sda  # Kurztest starten
                                                                                                    ```

                                                                                                    ## macOS
                                                                                                    Festplattendienstprogramm → Laufwerk → **Erste Hilfe**; detailliert mit `smartmontools` über Homebrew.

                                                                                                    ## Warnzeichen
                                                                                                    | Wert | Bedeutung |
                                                                                                    |---|---|
                                                                                                    | Reallocated / Pending Sectors > 0 (HDD) | Oberfläche beschädigt – Austausch planen |
                                                                                                    | Percentage Used / Wear nahe 100 % (SSD) | Schreibzyklen aufgebraucht |
                                                                                                    | Media and Data Integrity Errors > 0 (NVMe) | ernstes Warnzeichen |
                                                                                                    | Klackern, sehr langsamer Zugriff | sofort sichern und ersetzen |
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (55, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (55, 'linux');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (55, 'macos');

-- Fotos und Dateien vom Smartphone auf den PC übertragen
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (56, 'smartphone-dateien-auf-pc', 'Fotos und Dateien vom Smartphone auf den PC übertragen', 'Bilder und Dateien von Android oder iPhone per Kabel oder drahtlos auf den Computer bringen.', 13, 'einsteiger',
                                                                                                    '
                                                                                                    ## Android → Windows/Linux (USB)
                                                                                                    1. Handy per USB-Kabel anschließen und entsperren.
                                                                                                    2. In der Benachrichtigung **„USB für Dateiübertragung"** wählen (Standard ist oft „Nur laden").
                                                                                                    3. Im Explorer erscheint das Handy; Fotos liegen in `Interner Speicher\DCIM\Camera`.

                                                                                                    ## Android → Mac
                                                                                                    Mac sieht Android nicht direkt: **OpenMTP** oder Android File Transfer verwenden, oder drahtlos (siehe unten).

                                                                                                    ## iPhone → Windows
                                                                                                    1. iPhone anschließen, entsperren, **„Diesem Computer vertrauen"** bestätigen.
                                                                                                    2. **Fotos-App** von Windows → **Importieren → Von einem verbundenen Gerät**.
                                                                                                    3. Tipp: Auf dem iPhone unter *Einstellungen → Fotos → Auf Mac oder PC übertragen* „**Automatisch**" wählen – dann werden HEIC-Bilder in JPG umgewandelt.

                                                                                                    ## iPhone → Mac
                                                                                                    **AirDrop**, oder iPhone anschließen und die App **Fotos** bzw. **Digitale Bilder** öffnen.

                                                                                                    ## Drahtlos
                                                                                                    - **Nearby Share/Quick Share** (Android ↔ Windows mit Quick-Share-App)
                                                                                                    - **Smartphone-Link** (Windows) für Android und iPhone
                                                                                                    - Cloud: Google Fotos, iCloud, OneDrive
                                                                                                    - **LocalSend** (kostenlos, alle Systeme, ohne Cloud im lokalen WLAN)
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (56, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (56, 'ios');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (56, 'windows');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (56, 'macos');

-- Smartphone sichern: Backup für Android und iPhone
INSERT INTO artikel (id, slug, titel, zusammenfassung, kategorie_id, schwierigkeit, inhalt) VALUES (57, 'smartphone-backup', 'Smartphone sichern: Backup für Android und iPhone', 'Fotos, Chats und Einstellungen sichern, damit beim Verlust oder Handywechsel nichts verloren geht.', 13, 'einsteiger',
                                                                                                    '
                                                                                                    ## iPhone
                                                                                                    **iCloud-Backup:** Einstellungen → [dein Name] → **iCloud → iCloud-Backup** → aktivieren. Läuft automatisch, wenn das iPhone im WLAN lädt. Kostenlose 5 GB reichen meist nicht – ggf. Speicher erweitern.

                                                                                                    **Lokal am Computer:**
                                                                                                    - Mac: iPhone anschließen → im **Finder** auswählen → *Backup jetzt erstellen*.
                                                                                                    - Windows: Apple-Geräte-App (bzw. iTunes) → *Jetzt sichern*.
                                                                                                    - Option **„Lokales Backup verschlüsseln"** aktivieren – nur dann werden auch Passwörter und Gesundheitsdaten gesichert.

                                                                                                    ## Android
                                                                                                    **Einstellungen → System → Sicherung** (Bezeichnung je nach Hersteller, z. B. „Google → Sicherung"). Sichert Apps, Einstellungen, SMS, Anrufliste.
                                                                                                    - Fotos: **Google Fotos** mit aktivierter Sicherung, oder regelmäßig per USB auf den PC kopieren.
                                                                                                    - Samsung zusätzlich: **Smart Switch** (am PC oder beim Gerätewechsel).

                                                                                                    ## Messenger extra sichern
                                                                                                    - **WhatsApp:** Einstellungen → Chats → **Chat-Backup** (Android: Google Drive, iPhone: iCloud).
                                                                                                    - **Signal:** eigene verschlüsselte Sicherung in den Signal-Einstellungen aktivieren und Passphrase notieren.

                                                                                                    ## Prüfen
                                                                                                    Ab und zu nachsehen, **wann das letzte Backup** gelaufen ist – stille Fehler (voller Speicher) sind häufig.
                                                                                                    ');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (57, 'android');
INSERT INTO artikel_betriebssysteme (artikel_id, betriebssystem) VALUES (57, 'ios');

-- Tags je Artikel
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (1, 1);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (1, 2);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (1, 3);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (1, 4);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (2, 1);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (2, 2);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (2, 6);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (3, 1);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (3, 9);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (3, 10);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (3, 11);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (4, 1);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (4, 13);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (4, 14);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (5, 1);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (5, 2);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (5, 16);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (5, 18);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (6, 11);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (6, 19);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (6, 20);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (7, 18);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (7, 20);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (7, 22);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (7, 24);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (8, 11);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (8, 20);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (8, 27);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (8, 28);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (8, 29);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (9, 2);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (9, 32);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (9, 33);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (9, 34);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (10, 32);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (10, 36);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (10, 37);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (10, 38);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (10, 39);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (11, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (11, 41);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (11, 42);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (11, 43);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (11, 44);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (12, 18);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (12, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (12, 46);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (13, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (13, 49);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (13, 50);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (14, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (14, 52);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (14, 53);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (15, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (15, 55);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (15, 56);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (15, 57);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (16, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (16, 53);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (16, 60);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 62);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 63);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 64);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 65);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (17, 66);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (18, 39);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (18, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (18, 67);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (18, 68);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (19, 39);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (19, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (19, 72);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (19, 73);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (19, 74);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (20, 11);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (20, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (20, 77);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (20, 78);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (20, 79);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (21, 11);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (21, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (21, 82);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (21, 83);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (22, 39);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (22, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (22, 86);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (22, 87);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (23, 66);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (23, 89);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (23, 91);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (23, 92);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (24, 53);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (24, 89);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (24, 95);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (25, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (25, 66);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (25, 92);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (25, 98);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (26, 66);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (26, 101);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (26, 102);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (27, 4);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (27, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (27, 105);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (27, 106);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (28, 92);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (28, 107);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (28, 108);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (28, 110);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (29, 55);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (29, 77);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (29, 107);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (29, 112);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (29, 115);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (30, 107);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (30, 117);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (30, 118);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (30, 119);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (31, 20);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (31, 68);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (31, 107);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (31, 122);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (31, 123);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (32, 92);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (32, 108);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (32, 125);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (32, 126);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (33, 108);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (33, 112);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (33, 131);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (33, 132);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (34, 50);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (34, 107);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (34, 112);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (34, 135);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (34, 136);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (35, 68);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (35, 138);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (35, 139);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (36, 68);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (36, 141);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (36, 142);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (36, 144);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (37, 68);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (37, 145);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (37, 146);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (37, 147);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (38, 149);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (38, 150);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (38, 151);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (38, 152);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (38, 153);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (39, 117);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (39, 155);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (39, 156);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (39, 157);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (40, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (40, 117);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (40, 160);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (40, 161);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (41, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (41, 117);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (41, 163);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (41, 165);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (42, 166);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (42, 167);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (42, 168);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (42, 169);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (43, 170);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (43, 171);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (43, 172);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (43, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (44, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (44, 174);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (44, 175);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (44, 176);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (45, 110);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (45, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (45, 179);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (45, 180);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (46, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (46, 182);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (46, 183);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (46, 184);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (47, 40);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (47, 61);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (47, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (47, 186);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (48, 173);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (48, 190);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (48, 191);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (49, 146);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (49, 194);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (49, 195);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (49, 196);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (49, 197);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (50, 198);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (50, 199);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (50, 200);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (51, 18);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (51, 201);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (51, 203);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (51, 204);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (52, 49);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (52, 50);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (52, 206);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (52, 208);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (52, 209);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (53, 210);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (53, 211);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (53, 212);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (53, 213);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (54, 214);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (54, 215);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (54, 216);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (54, 217);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (54, 218);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (55, 29);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (55, 83);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (55, 201);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (55, 208);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (55, 221);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (56, 3);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (56, 224);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (56, 225);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (56, 227);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (56, 228);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 117);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 224);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 227);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 228);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 231);
INSERT INTO artikel_tags (artikel_id, tag_id) VALUES (57, 232);

-- Siehe-auch-Verknüpfungen
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (1, 5);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (1, 6);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (2, 5);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (3, 4);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (4, 3);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (4, 5);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (5, 1);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (5, 2);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (5, 4);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (6, 1);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (6, 8);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (7, 8);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (8, 6);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (8, 7);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (8, 9);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (9, 8);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (10, 31);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (11, 12);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (11, 51);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (12, 11);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (13, 52);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (14, 16);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (15, 35);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (16, 14);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (17, 26);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (18, 20);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (18, 31);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (18, 43);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (19, 22);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (20, 18);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (22, 19);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (22, 30);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (23, 24);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (24, 23);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (25, 26);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (26, 17);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (26, 25);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (27, 53);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (27, 54);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (28, 29);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (28, 45);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (29, 28);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (29, 33);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (30, 22);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (30, 39);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (31, 10);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (31, 18);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (32, 33);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (33, 29);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (33, 32);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (33, 34);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (34, 33);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (35, 15);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (35, 36);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (35, 37);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (35, 38);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (36, 35);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (36, 49);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (37, 35);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (38, 35);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (39, 30);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (39, 40);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (39, 41);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (39, 55);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (40, 39);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (40, 42);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (41, 39);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (42, 40);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (42, 51);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (43, 18);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (43, 46);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (43, 48);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (44, 48);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (45, 28);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (45, 47);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (46, 43);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (47, 45);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (48, 43);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (48, 44);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (49, 36);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (51, 11);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (51, 42);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (52, 13);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (52, 55);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (53, 27);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (54, 27);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (55, 39);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (55, 52);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (56, 57);
INSERT INTO verwandte_artikel (artikel_id, verwandt_id) VALUES (57, 56);