#!/usr/bin/env python3
"""Validates community JSON web-shell submissions for nexora-miniapps."""
import ipaddress
import json
import os
import re
import sys
from urllib.parse import urlparse

ID_RE = re.compile(r'^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$')
SEMVER_RE = re.compile(r'^\d+\.\d+\.\d+$')
BAD_WILDCARD_RE = re.compile(r'^(\*|\*\.\*|\*\.[a-z0-9-]+)$')
V2_PERMS = {
    'internet', 'camera', 'microphone', 'location',
    'files.pick', 'files.save', 'clipboard', 'notifications', 'share',
}
DANGEROUS_PERMS = {'camera', 'microphone', 'location'}
SHORTENERS = {
    'bit.ly', 'tinyurl.com', 't.co', 'goo.gl', 'ow.ly',
    'is.gd', 'rb.gy', 'shorturl.at', 'cutt.ly', 'buff.ly', 'tiny.cc',
}
BRAND_DOMAINS = {
    'instagram': 'instagram.com',
    'facebook': 'facebook.com',
    'whatsapp': 'whatsapp.com',
    'telegram': 'telegram.org',
    'reddit': 'reddit.com',
    'tiktok': 'tiktok.com',
    'linkedin': 'linkedin.com',
    'bluesky': 'bsky.app',
}


def is_ip_or_local(host: str) -> bool:
    h = host.strip().lower().lstrip('*.')
    if not h or h == 'localhost' or h.endswith('.localhost') or h.endswith('.local'):
        return True
    try:
        ipaddress.ip_address(h)
        return True
    except ValueError:
        return False


def host_allowed(host: str, patterns: list[str]) -> bool:
    h = host.lower()
    for pat in patterns:
        p = pat.strip().lower()
        if p.startswith('*.'):
            base = p[2:]
            if h == base or h.endswith('.' + base):
                return True
        elif h == p:
            return True
    return False


def validate_manifest(m: dict, existing_ids: set[str] | None = None) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []
    existing_ids = existing_ids or set()

    app_id = str(m.get('id', '')).strip()
    if not ID_RE.match(app_id):
        errors.append(f'Invalid reverse-DNS id: "{app_id}"')
    if app_id in existing_ids:
        errors.append(f'Duplicate id: "{app_id}" already exists in registry')

    name = str(m.get('name', '')).strip()
    if not name or len(name) > 80:
        errors.append('name must be 1..80 characters')

    version = str(m.get('version', '')).strip()
    if not SEMVER_RE.match(version):
        errors.append(f'Invalid semver version: "{version}"')

    if m.get('bridge') is True or m.get('exposeBridge') is True:
        errors.append('bridge and exposeBridge must be false for web-shell apps')

    start_url = str(m.get('startUrl', '')).strip()
    parsed = urlparse(start_url)
    if parsed.scheme != 'https' or not parsed.hostname:
        errors.append('startUrl must use https:// with a valid host')
    else:
        host = parsed.hostname.lower()
        if is_ip_or_local(host):
            errors.append(f'startUrl host "{host}" must not be an IP address or localhost')
        if host in SHORTENERS:
            errors.append(f'startUrl host "{host}" is a blocked URL shortener')

        hosts = m.get('allowedHosts')
        if not isinstance(hosts, list) or not hosts:
            errors.append('allowedHosts must be a non-empty list')
        else:
            for h in hosts:
                hs = str(h).strip().lower()
                if BAD_WILDCARD_RE.match(hs):
                    errors.append(f'Forbidden wildcard in allowedHosts: "{hs}"')
                if is_ip_or_local(hs):
                    errors.append(f'IP/localhost forbidden in allowedHosts: "{hs}"')
                if hs.lstrip('*.') in SHORTENERS:
                    errors.append(f'URL shortener forbidden in allowedHosts: "{hs}"')
            if not host_allowed(host, [str(x) for x in hosts]):
                errors.append(f'startUrl host "{host}" must be matched by allowedHosts')

        # Brand impersonation check
        low_name = name.lower()
        low_id = app_id.lower()
        homepage = str(m.get('homepage', start_url)).lower()
        for brand, domain in BRAND_DOMAINS.items():
            if brand in low_name or f'.{brand}' in low_id:
                if domain not in host and domain not in homepage:
                    errors.append(
                        f'Potential brand impersonation: "{name}" references {brand} but host does not match {domain}'
                    )

    perms = m.get('permissions', [])
    if not isinstance(perms, list):
        errors.append('permissions must be a list')
    else:
        for p in perms:
            if p == 'payments':
                errors.append('Permission "payments" is reserved and rejected in v0.1.1')
            elif p not in V2_PERMS:
                errors.append(f'Unknown or disallowed v2 permission: "{p}"')
            elif p in DANGEROUS_PERMS:
                warnings.append(f'dangerous-permission:{p}')

    return errors, warnings


if __name__ == '__main__':
    raw = os.environ.get('SUBMISSION_JSON', '')
    if not raw and len(sys.argv) > 1:
        with open(sys.argv[1], 'r', encoding='utf-8') as f:
            raw = f.read()
    try:
        manifest = json.loads(raw)
    except Exception as exc:
        print(json.dumps({'valid': False, 'errors': [f'Invalid JSON: {exc}'], 'warnings': []}))
        sys.exit(1)

    existing = set()
    reg_path = os.path.join(os.path.dirname(__file__), '..', 'registry', 'apps.json')
    if os.path.exists(reg_path):
        with open(reg_path, 'r', encoding='utf-8') as f:
            for item in json.load(f).get('apps', []):
                existing.add(item.get('id', ''))

    errs, warns = validate_manifest(manifest, existing)
    print(json.dumps({'valid': len(errs) == 0, 'errors': errs, 'warnings': warns}))
    sys.exit(0 if not errs else 1)
