#!/usr/bin/env python3
"""
CYBERELLE Phase 5 — Official Source Draft Collector & Manifest Validator.

Design principles:
- NEVER auto-publishes fetched entries. All collected records are emitted with
  `publicationStatus: "draft"` for human editorial review.
- Fetches ONLY allowlisted HTTPS official sources (CISA KEV JSON, FTC Consumer
  Advice RSS, NCSC UK News RSS) with strict timeouts and bounded reads.
- Gracefully handles partial source failure without failing editorial review.
- `--validate-only` validates the bundled manifest schema, SHA-256 integrity,
  allowed source URLs, and bilingual fields offline.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import pathlib
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from typing import Any

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "mobile" / "assets" / "data" / "threat_intel_manifest.json"

MAX_RESPONSE_BYTES = 2 * 1024 * 1024
REQUEST_TIMEOUT_SEC = 15

ALLOWED_SOURCE_HOSTS = {
    "cisa.gov",
    "www.cisa.gov",
    "consumer.ftc.gov",
    "www.ftc.gov",
    "ncsc.gov.uk",
    "www.ncsc.gov.uk",
    "kb.cert.org",
    "www.cert.org",
    "source.android.com",
    "support.apple.com",
    "support.google.com",
    "safety.google",
    "msrc.microsoft.com",
    "support.microsoft.com",
    "help.instagram.com",
    "faq.whatsapp.com",
    "www.facebook.com",
    "facebook.com",
    "telegram.org",
    "support.tiktok.com",
    "help.snapchat.com",
    "help.x.com",
    "support.discord.com",
    "about.meta.com",
    "transparency.meta.com",
    "stopncii.org",
    "takeitdown.ncmec.org",
}

CONSUMER_KEV_KEYWORDS = (
    "apple",
    "ios",
    "iphone",
    "ipad",
    "macos",
    "safari",
    "android",
    "chrome",
    "firefox",
    "whatsapp",
    "telegram",
    "microsoft edge",
    "windows",
)

FEEDS = [
    {
        "id": "cisa_kev",
        "name": "CISA KEV Catalog",
        "url": "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json",
        "format": "kev_json",
    },
    {
        "id": "ftc_consumer",
        "name": "FTC Consumer Advice",
        "url": "https://consumer.ftc.gov/blog/gd-rss.xml",
        "format": "rss",
    },
    {
        "id": "ncsc_uk",
        "name": "NCSC UK",
        "url": "https://www.ncsc.gov.uk/api/1/services/v1/news-rss-feed.xml",
        "format": "rss",
    },
]


def is_allowed_https_url(raw_url: str) -> bool:
    try:
        parsed = urllib.parse.urlparse(raw_url.strip())
    except Exception:
        return False
    if parsed.scheme.lower() != "https" or not parsed.netloc or "@" in parsed.netloc:
        return False
    host = (parsed.hostname or "").lower()
    if host in ALLOWED_SOURCE_HOSTS:
        return True
    return any(host.endswith("." + allowed) for allowed in ALLOWED_SOURCE_HOSTS)


def strip_html(raw: str) -> str:
    text = re.sub(r"<[^>]+>", " ", raw or "")
    text = re.sub(r"\s+", " ", text).strip()
    return text


def canonical_alerts_sha256(alerts: list[dict[str, Any]]) -> str:
    canonical = json.dumps(alerts, sort_keys=True, separators=(",", ":"), ensure_ascii=False)
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest().lower()


def validate_manifest(path: pathlib.Path) -> tuple[dict[str, Any], list[str]]:
    errors: list[str] = []
    data = json.loads(path.read_text(encoding="utf-8"))
    if data.get("schemaVersion") != 1:
        errors.append(f"Unsupported schemaVersion: {data.get('schemaVersion')}")
    if not isinstance(data.get("manifestVersion"), int) or data["manifestVersion"] < 1:
        errors.append("Invalid manifestVersion")
    alerts = data.get("alerts")
    if not isinstance(alerts, list) or not alerts:
        errors.append("alerts must be a non-empty list")
        return data, errors

    actual_hash = canonical_alerts_sha256(alerts)
    expected_hash = str(data.get("contentSha256", "")).strip().lower()
    if expected_hash != actual_hash:
        errors.append(f"contentSha256 mismatch: expected={expected_hash} actual={actual_hash}")

    seen_ids: set[str] = set()
    for idx, alert in enumerate(alerts):
        aid = str(alert.get("id", f"index_{idx}")).strip()
        if not aid or aid in seen_ids:
            errors.append(f"Duplicate or empty alert id: {aid}")
        seen_ids.add(aid)
        if alert.get("publicationStatus") == "draft":
            errors.append(f"Draft item must not appear in published manifest: {aid}")
        for field in ("titleAr", "titleEn", "summaryAr", "summaryEn", "sourceOrg", "sourceUrl"):
            if not str(alert.get(field, "")).strip():
                errors.append(f"Missing required field '{field}' on {aid}")
        if not is_allowed_https_url(str(alert.get("sourceUrl", ""))):
            errors.append(f"Untrusted sourceUrl on {aid}: {alert.get('sourceUrl')}")

    return data, errors


def fetch_url(url: str) -> bytes:
    if not is_allowed_https_url(url):
        raise ValueError(f"Blocked untrusted feed URL: {url}")
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "CYBERELLE-Editorial-Draft-Collector/1.0"},
    )
    with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT_SEC) as resp:
        final_url = resp.geturl()
        if not is_allowed_https_url(final_url):
            raise ValueError(f"Blocked untrusted redirect destination: {final_url}")
        data = resp.read(MAX_RESPONSE_BYTES + 1)
        if len(data) > MAX_RESPONSE_BYTES:
            raise ValueError(f"Response exceeded {MAX_RESPONSE_BYTES} bytes")
        return data


def parse_kev(raw: bytes, existing_ids: set[str]) -> list[dict[str, Any]]:
    payload = json.loads(raw.decode("utf-8", errors="replace"))
    vulns = payload.get("vulnerabilities", [])
    drafts: list[dict[str, Any]] = []
    # Keep newest 50 items scanned for consumer relevance
    for v in vulns[-50:]:
        cve = str(v.get("cveID", "")).strip()
        vendor = str(v.get("vendorProject", "")).strip()
        product = str(v.get("product", "")).strip()
        hay = f"{vendor} {product} {v.get('vulnerabilityName', '')}".lower()
        if not any(kw in hay for kw in CONSUMER_KEV_KEYWORDS):
            continue
        draft_id = f"draft_kev_{cve.lower().replace('-', '_')}"
        if draft_id in existing_ids:
            continue
        drafts.append(
            {
                "id": draft_id,
                "sourceId": "cisa_kev",
                "sourceOrg": "CISA KEV Catalog",
                "sourceUrl": "https://www.cisa.gov/known-exploited-vulnerabilities-catalog",
                "contentType": "vulnerability_notice",
                "publicationStatus": "draft",
                "titleEn": strip_html(f"{cve}: {vendor} {product}"),
                "titleAr": "[يتطلب ترجمة ومراجعة تحريرية]",
                "summaryEn": strip_html(str(v.get("shortDescription", ""))),
                "summaryAr": "[يتطلب ترجمة ومراجعة تحريرية]",
                "publishedAt": str(v.get("dateAdded", "")),
                "cveId": cve,
                "notes": "Consumer-relevance keyword match — requires editorial verification before publication.",
            }
        )
    return drafts[:15]


def parse_rss(raw: bytes, source_id: str, source_org: str, existing_urls: set[str]) -> list[dict[str, Any]]:
    root = ET.fromstring(raw)
    drafts: list[dict[str, Any]] = []
    for item in root.findall(".//item")[:10]:
        title = strip_html(item.findtext("title") or "")
        link = (item.findtext("link") or "").strip()
        desc = strip_html(item.findtext("description") or "")
        pub_date = (item.findtext("pubDate") or "").strip()
        if not title or not is_allowed_https_url(link) or link in existing_urls:
            continue
        slug = hashlib.sha256(link.encode("utf-8")).hexdigest()[:10]
        drafts.append(
            {
                "id": f"draft_{source_id}_{slug}",
                "sourceId": source_id,
                "sourceOrg": source_org,
                "sourceUrl": link,
                "contentType": "awareness_guidance",
                "publicationStatus": "draft",
                "titleEn": title,
                "titleAr": "[يتطلب ترجمة ومراجعة تحريرية]",
                "summaryEn": desc[:400],
                "summaryAr": "[يتطلب ترجمة ومراجعة تحريرية]",
                "publishedAt": pub_date,
                "notes": "Collected automatically as a draft; NOT published.",
            }
        )
    return drafts


def main() -> int:
    parser = argparse.ArgumentParser(description="CYBERELLE Phase 5 editorial draft collector")
    parser.add_argument("--validate-only", action="store_true", help="Validate bundled manifest offline only")
    parser.add_argument("--output-dir", default="draft-output", help="Directory for drafts.json and report")
    args = parser.parse_args()

    manifest, errors = validate_manifest(MANIFEST_PATH)
    if errors:
        print("MANIFEST_VALIDATION_FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"MANIFEST_OK: version={manifest['manifestVersion']} "
        f"alerts={len(manifest['alerts'])} sha256={manifest['contentSha256']}"
    )
    if args.validate_only:
        return 0

    existing_ids = {str(a.get("id", "")) for a in manifest.get("alerts", [])}
    existing_urls = {str(a.get("sourceUrl", "")).strip() for a in manifest.get("alerts", [])}

    all_drafts: list[dict[str, Any]] = []
    source_status: list[str] = []

    for feed in FEEDS:
        try:
            raw = fetch_url(feed["url"])
            if feed["format"] == "kev_json":
                items = parse_kev(raw, existing_ids)
            else:
                items = parse_rss(raw, feed["id"], feed["name"], existing_urls)
            all_drafts.extend(items)
            source_status.append(f"- **{feed['name']}**: OK ({len(items)} draft items)")
        except (urllib.error.URLError, TimeoutError, ValueError, ET.ParseError, json.JSONDecodeError) as exc:
            source_status.append(f"- **{feed['name']}**: FAILED ({exc})")

    out_dir = pathlib.Path(args.output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    generated_at = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    draft_payload = {
        "schemaVersion": 1,
        "generatedAt": generated_at,
        "publicationStatus": "draft_only_never_auto_published",
        "count": len(all_drafts),
        "drafts": all_drafts,
    }
    (out_dir / "drafts.json").write_text(
        json.dumps(draft_payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )

    report = [
        "# CYBERELLE Phase 5 — Editorial Review Report",
        "",
        f"- Generated at (UTC): `{generated_at}`",
        f"- Published manifest verified: `v{manifest['manifestVersion']}` ({len(manifest['alerts'])} alerts)",
        f"- Draft items collected for review: **{len(all_drafts)}**",
        "- Auto-published items: **0** (human editorial approval required)",
        "",
        "## Source Fetch Status",
        *source_status,
        "",
    ]
    (out_dir / "editorial_review_report.md").write_text("\n".join(report), encoding="utf-8")
    print(f"DRAFT_COLLECTION_DONE: {len(all_drafts)} drafts -> {out_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
