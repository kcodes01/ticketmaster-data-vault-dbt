import json

from src.utils.db import get_connection


UPSERT_SQL = """
INSERT INTO raw_events (
    id,
    raw_json
)
VALUES (
    %s,
    %s::jsonb
)

ON CONFLICT (id)
DO UPDATE SET
    raw_json = EXCLUDED.raw_json,
    ingested_at = NOW();
"""


def upsert_events(events):

    conn = get_connection()
    cur = conn.cursor()

    for event in events:

        cur.execute(
            UPSERT_SQL,
            (
                event["id"],
                json.dumps(event)
            )
        )

    conn.commit()

    cur.close()
    conn.close()
