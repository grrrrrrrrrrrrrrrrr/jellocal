-- A user's Home selection survives sign-out and is independent of global settings.
CREATE TABLE home_libraries (
    server_id TEXT NOT NULL REFERENCES servers (id) ON DELETE CASCADE,
    user_id TEXT NOT NULL,
    selection TEXT NOT NULL,
    PRIMARY KEY (server_id, user_id)
) STRICT;
