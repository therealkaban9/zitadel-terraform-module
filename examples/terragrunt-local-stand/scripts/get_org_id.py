#!/usr/bin/env python3
"""
Получает org_id из Zitadel local stand используя JWT Profile (terraform-sa.json).
Использует: cryptography (pip3 install cryptography)
"""
import json, time, base64, sys, urllib.request, urllib.parse
from pathlib import Path

KEY_FILE = Path(__file__).parent.parent / "terraform-sa.json"
ZITADEL_URL = "http://localhost:8081"

try:
    from cryptography.hazmat.primitives import serialization, hashes
    from cryptography.hazmat.primitives.asymmetric import padding as asym_padding
except ImportError:
    print("ERROR: pip3 install cryptography", file=sys.stderr)
    sys.exit(1)

if not KEY_FILE.exists():
    print(f"ERROR: {KEY_FILE} not found. Copy from Downloads: cp ~/Downloads/<key-id>.json terraform-sa.json", file=sys.stderr)
    sys.exit(1)

key_data = json.loads(KEY_FILE.read_text())

def b64url(data):
    if isinstance(data, dict):
        data = json.dumps(data, separators=(",", ":")).encode()
    return base64.urlsafe_b64encode(data if isinstance(data, bytes) else data.encode()).rstrip(b"=").decode()

now = int(time.time())
header  = {"alg": "RS256", "kid": key_data["keyId"]}
payload = {"iss": key_data["userId"], "sub": key_data["userId"],
           "iat": now, "exp": now + 60, "aud": ZITADEL_URL}

signing_input = f"{b64url(header)}.{b64url(payload)}".encode()
private_key   = serialization.load_pem_private_key(key_data["key"].encode(), password=None)
sig           = private_key.sign(signing_input, asym_padding.PKCS1v15(), hashes.SHA256())
assertion     = f"{b64url(header)}.{b64url(payload)}.{b64url(sig)}"

token_data = urllib.parse.urlencode({
    "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
    "assertion":  assertion,
    "scope":      "openid urn:zitadel:iam:org:project:id:zitadel:aud",
}).encode()

try:
    resp  = json.loads(urllib.request.urlopen(
        urllib.request.Request(f"{ZITADEL_URL}/oauth/v2/token", data=token_data)
    ).read())
    token = resp["access_token"]
except Exception as e:
    print(f"ERROR getting token: {e}", file=sys.stderr)
    sys.exit(1)

try:
    org_resp = json.loads(urllib.request.urlopen(
        urllib.request.Request(f"{ZITADEL_URL}/management/v1/orgs/me",
                               headers={"Authorization": f"Bearer {token}"})
    ).read())
    print(org_resp["org"]["id"])
except Exception as e:
    print(f"ERROR getting org: {e}", file=sys.stderr)
    sys.exit(1)
