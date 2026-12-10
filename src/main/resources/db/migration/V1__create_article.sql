CREATE TABLE article (
                         id         INTEGER PRIMARY KEY AUTOINCREMENT,
                         title      VARCHAR(255) NOT NULL,
                         content    TEXT,
                         created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);