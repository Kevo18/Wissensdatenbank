CREATE TABLE article (
                         id         BIGSERIAL PRIMARY KEY,
                         title      VARCHAR(255) NOT NULL,
                         content    TEXT,
                         created_at TIMESTAMP NOT NULL DEFAULT now()
);