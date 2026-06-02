import os
import requests

from src.ingestion.postgres_loader import upsert_events

print("🔥 SCRIPT STARTED")

API_KEY = os.getenv("TICKETMASTER_API_KEY")
URL = "https://app.ticketmaster.com/discovery/v2/events.json"


def fetch_events(page, size=50):
    params = {
        "apikey": API_KEY,
        "page": page,
        "size": size,
    }

    r = requests.get(URL, params=params, timeout=20)

    if r.status_code == 400:
        print(f"Stopping: invalid page {page}")
        return None

    r.raise_for_status()
    return r.json()


def main():
    print("Ingestion started")

    page = 0
    total_loaded = 0

    while True:
        print(f"\n--- Fetching page {page} ---")

        data = fetch_events(page)

        if data is None:
            break

        embedded = data.get("_embedded") or {}
        events = embedded.get("events") or []

        print(f"Events found: {len(events)}")

        if not events:
            print("No events → stopping")
            break

        # Load into Postgres
        upsert_events(events)

        total_loaded += len(events)

        print(f"Loaded {len(events)} events into Postgres")

        page_info = data.get("page") or {}
        number = page_info.get("number")
        total_pages = page_info.get("totalPages")

        print(f"Page {number}/{total_pages}")

        if (
            number is not None
            and total_pages is not None
            and number >= total_pages - 1
        ):
            print("Reached last page")
            break

        page += 1

    print(f"\nIngestion finished")
    print(f"Total events processed: {total_loaded}")


if __name__ == "__main__":
    main()