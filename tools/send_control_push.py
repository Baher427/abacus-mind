#!/usr/bin/env python3
"""Send silent data-only FCM HTTP v1 remote control updates to `app_control`."""

import argparse
import json
import os
import sys
import time

import jwt
import requests

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(SCRIPT_DIR)
DEFAULT_KEY_PATH = os.path.join(SCRIPT_DIR, "secrets", "firebase-service-account.json")
DEFAULT_CONFIG_PATH = os.path.join(REPO_ROOT, "docs", "config.json")
TOPIC = "app_control"
SCOPE = "https://www.googleapis.com/auth/firebase.messaging"


def get_access_token(sa: dict) -> str:
    now = int(time.time())
    payload = {
        "iss": sa["client_email"],
        "scope": SCOPE,
        "aud": sa["token_uri"],
        "iat": now,
        "exp": now + 3600,
    }
    assertion = jwt.encode(payload, sa["private_key"], algorithm="RS256")
    resp = requests.post(
        sa["token_uri"],
        data={
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": assertion,
        },
        timeout=20,
    )
    resp.raise_for_status()
    return resp.json()["access_token"]


def parse_bool(val: str) -> bool:
    low = val.strip().lower()
    if low in ("true", "1", "yes", "on"):
        return True
    if low in ("false", "0", "no", "off"):
        return False
    raise argparse.ArgumentTypeError(f"Invalid boolean: {val}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Push Abacus Mind remote config via FCM HTTP v1 to topic app_control."
    )
    parser.add_argument("--key", default=DEFAULT_KEY_PATH, help="Service account JSON path")
    parser.add_argument("--config", default=DEFAULT_CONFIG_PATH, help="Base config.json path")
    parser.add_argument("--enabled", type=parse_bool, default=None, help="Override app_enabled")
    parser.add_argument("--maintenance-msg", default=None, help="Override maintenance_message")
    parser.add_argument("--min-version", type=int, default=None, help="Override min_version_code")
    parser.add_argument("--latest-version", type=int, default=None, help="Override latest_version_code")
    parser.add_argument("--update-url", default=None, help="Override update_url (HTTPS only)")
    parser.add_argument("--force-msg", default=None, help="Override force_update_message")
    parser.add_argument("--optional-msg", default=None, help="Override optional_update_message")
    parser.add_argument("--offline-days", type=int, default=None, help="Override offline_grace_days")
    parser.add_argument("--config-version", type=int, default=None, help="Override config_version")
    parser.add_argument("--dry-run", action="store_true", help="Print payload without sending")
    args = parser.parse_args()

    with open(args.config, "r", encoding="utf-8") as f:
        cfg = json.load(f)

    if args.enabled is not None:
        cfg["app_enabled"] = args.enabled
    if args.maintenance_msg is not None:
        cfg["maintenance_message"] = args.maintenance_msg
    if args.min_version is not None:
        cfg["min_version_code"] = args.min_version
    if args.latest_version is not None:
        cfg["latest_version_code"] = args.latest_version
    if args.update_url is not None:
        if not args.update_url.startswith("https://"):
            print("Error: update_url must start with https://", file=sys.stderr)
            return 2
        cfg["update_url"] = args.update_url
    if args.force_msg is not None:
        cfg["force_update_message"] = args.force_msg
    if args.optional_msg is not None:
        cfg["optional_update_message"] = args.optional_msg
    if args.offline_days is not None:
        cfg["offline_grace_days"] = args.offline_days
    if args.config_version is not None:
        cfg["config_version"] = args.config_version

    # FCM data payloads require string values.
    data_payload = {
        k: ("true" if v is True else ("false" if v is False else str(v)))
        for k, v in cfg.items()
    }
    body = {
        "message": {
            "topic": TOPIC,
            "android": {"priority": "high"},
            "data": data_payload,
        }
    }

    if args.dry_run:
        print(json.dumps(body, ensure_ascii=False, indent=2))
        return 0

    if not os.path.exists(args.key):
        print(f"Error: service account file not found: {args.key}", file=sys.stderr)
        return 2

    with open(args.key, "r", encoding="utf-8") as f:
        sa = json.load(f)

    token = get_access_token(sa)
    project_id = sa["project_id"]
    url = f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send"
    resp = requests.post(
        url,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
        json=body,
        timeout=20,
    )
    print(f"HTTP {resp.status_code}")
    print(resp.text)
    return 0 if resp.ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
